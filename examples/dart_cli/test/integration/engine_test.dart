@Tags(['integration'])
library;

import 'dart:convert';
import 'dart:io';

import '../../tool/devnet/fixture_account.dart';

import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

import '../../tool/devnet/devnet_config.dart';
import '../../tool/devnet/devnet_manager.dart';
import '../../tool/devnet/snapshot_manager.dart';
import '../../tool/devnet/signed_vectors.dart';

BigInt number(String hex) => BigInt.parse(hex);

ResourceBoundsMapping limits(bool declare) {
  ResourceBounds limit(int amount) => ResourceBounds(
    maxAmount: BigInt.from(amount),
    maxPricePerUnit: BigInt.from(10).pow(12),
  );
  final l1 = limit(declare ? 1000000 : 10000);
  return ResourceBoundsMapping(
    l1Gas: l1,
    l1DataGas: l1,
    l2Gas: limit(declare ? 500000000 : 50000000),
  );
}

// Capture the actual Rust request and compare all RPC fields. ABI JSON is
// compared structurally because Starknet.js emits compact ABI text.
Future<void> comparePayload(SignedTransaction signed, Json expected) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  final provider = await RpcProvider.open(
    RpcProviderOptions(
      url: Uri.parse('http://127.0.0.1:${server.port}'),
      allowLocalHttp: true,
    ),
  );
  try {
    final response = server.first.then((request) async {
      final body = jsonDecode(await utf8.decoder.bind(request).join()) as Json;
      final result = <String, dynamic>{
        'transaction_hash': signed.transactionHash.toCanonicalHex(),
        if (expected.containsKey('classHash'))
          'class_hash': expected['classHash'],
        if (expected.containsKey('address'))
          'contract_address': expected['address'],
      };
      request.response.write(
        jsonEncode({'id': body['id'], 'jsonrpc': '2.0', 'result': result}),
      );
      await request.response.close();
      return (body['params'] as Json).values.single as Json;
    });
    switch (signed.transaction) {
      case BroadcastedInvokeTransactionV3 tx:
        await provider.addInvokeTransaction(tx);
      case BroadcastedDeclareTransactionV3 tx:
        await provider.addDeclareTransaction(tx);
      case BroadcastedDeployAccountTransactionV3 tx:
        await provider.addDeployAccountTransaction(tx);
    }
    final actual = await response;
    Object? canonical(Object? value) {
      if (value is String && value.startsWith('0x')) {
        return BigInt.parse(value).toRadixString(16);
      }
      if (value is List) return value.map(canonical).toList();
      if (value is Json) {
        return {
          for (final e in value.entries)
            e.key: e.key == 'abi' ? jsonDecode(e.value) : canonical(e.value),
        };
      }
      return value;
    }

    final reference = expected['valid'] as Json;
    expect(actual.keys.toSet(), reference.keys.toSet());
    for (final field in reference.keys) {
      expect(
        equals(canonical(reference[field]))
            .matches(canonical(actual[field]), {}),
        isTrue,
        reason: 'Serialized field $field',
      );
    }
  } finally {
    await provider.dispose();
    await server.close(force: true);
  }
}

void main() {
  late DevnetManager node;
  late RpcProvider provider;
  late TransactionEngine engine;
  late StarkSigner signer, other;
  late InvokeV3Builder increment;
  late ChainId chain;
  late Json counter;
  late List<Json> accounts;
  setUp(() async {
    node = await DevnetManager.start();
    addTearDown(node.close);
    accounts = await node.rpc.accounts();
    signer = await localSigner(accounts.first);
    addTearDown(signer.dispose);
    other = await localSigner(accounts.last);
    addTearDown(other.dispose);
    provider = await RpcProvider.open(
      RpcProviderOptions(
        url: node.rpc.endpoint,
        allowLocalHttp: true,
        verifyRpcVersion: true,
      ),
    );
    addTearDown(provider.dispose);
    engine = TransactionEngine(provider: provider);
    addTearDown(engine.dispose);
    chain = await provider.chainId();
    counter = node.contracts['contracts']['counter'];
    increment = InvokeV3Builder(
      senderAddress: ContractAddress.fromHex(accounts.first['address']),
      calldata: Calldata([
        Felt.fromInt(1),
        Felt.fromHex(counter['address']),
        await selectorFromName('increment'),
        Felt.fromInt(0),
      ]),
    );
  });

  test('Sierra and compiled hashes match the independent dump', () async {
    final base = '$cairo/artifacts/contract2_Counter';
    expect(
      await sierraClassHash(
        File('$base.contract_class.json').readAsStringSync(),
      ),
      ClassHash.fromHex(counter['classHash']),
    );
    expect(
      await compiledClassHash(
        File('$base.compiled_contract_class.json').readAsStringSync(),
        algorithm: CompiledClassHashAlgorithm.blake2s,
      ),
      ClassHash.fromHex(counter['compiledClassHash']),
    );
  });
  test('estimateMessageFee uses WEI for the L1 handler', () async {
    final message = MessageFromL1(
      fromAddress: BigInt.one,
      toAddress: ContractAddress.fromHex(
        node.contracts['contracts']['l2Receiver']['address'],
      ),
      selector: await selectorFromName('handle_message_from_l1'),
      payload: Calldata([Felt.fromInt(2)]),
    );
    final result = await provider.estimateMessageFee(
      message: message,
      blockId: BlockId.latest,
    );
    expect(result.unit, PriceUnit.wei);
    expect(result.overallFee, greaterThan(BigInt.zero));
  });
  test(
    'estimateFee and simulateTransactions with signed query version',
    () async {
      final nonce = await provider.getNonce(
        blockId: BlockId.latest,
        contractAddress: increment.senderAddress,
      );
      final query = await increment.prepareQuery(
        chainId: chain,
        nonce: nonce,
        resourceBounds: limits(false),
      );
      final tx = query.forEstimation(
        encode(query.request, await signer.sign(query.request)),
      );
      final fee = (await provider.estimateFee(
        transactions: [tx],
        blockId: BlockId.latest,
      )).single;
      expect(fee.unit, PriceUnit.fri);
      expect(fee.overallFee, greaterThan(BigInt.zero));
      final simulation = await provider.simulateTransactions(
        transactions: [tx],
        blockId: BlockId.latest,
      );
      expect(
        simulation.transactions.single.trace,
        isA<TransactionTraceInvoke>(),
      );
      expect(
        await provider.getNonce(
          blockId: BlockId.latest,
          contractAddress: increment.senderAddress,
        ),
        nonce,
      );
    },
  );
  test('lifecycle SDK v3 invoke, declare, deploy and independent broadcast/query hashes', () async {
    final reference = await loadSignedVectors(node);
    expect(node.contracts['stateSha256'], reference['stateSha256']);
    expect(chain, ChainId.fromHex(reference['chainId']));

    // Contributors and agents: these signatures bind the sender nonce. Restore
    // the pinned dump for this test and keep earlier writes off these accounts.
    // Verify intentional fixture updates with an independent implementation.
    for (final (name, account) in [
      ('invoke', accounts.first),
      ('declare', accounts.last),
    ]) {
      final payload = reference[name]['valid'] as Json;
      final sender = ContractAddress.fromHex(account['address']);
      expect(
        sender,
        ContractAddress.fromHex(payload['sender_address']),
        reason: '$name sender',
      );
      expect(
        await provider.getNonce(
          blockId: BlockId.latest,
          contractAddress: sender,
        ),
        Nonce.fromBigInt(number(payload['nonce'])),
        reason: '$name starting nonce in pinned dump',
      );
    }
    expect(
      number(reference['deploy']['valid']['nonce']),
      BigInt.zero,
      reason: 'deploy nonce',
    );
    final sierra = File(verifiedSierra()).readAsStringSync();
    expect(
      await sierraClassHash(sierra),
      ClassHash.fromHex(reference['declare']['classHash']),
    );
    final accountClass = await provider.getClassHashAt(
      blockId: BlockId.latest,
      contractAddress: increment.senderAddress,
    );
    final public = await signer.publicKey();
    final deploy = DeployAccountV3Builder(
      classHash: accountClass,
      salt: Felt.fromInt(0x123),
      constructorCalldata: Calldata([
        Felt.fromBigInt(
          public.bytes.fold(BigInt.zero, (n, b) => (n << 8) | BigInt.from(b)),
        ),
      ]),
    );
    final address = await deploy.address;
    expect(address, ContractAddress.fromHex(reference['deploy']['address']));
    await node.rpc.mint(address.toCanonicalHex(), BigInt.from(10).pow(20));
    final declare = DeclareV3Builder(
      senderAddress: ContractAddress.fromHex(accounts.last['address']),
      contractClass: await SierraClassForSubmission.fromArtifact(sierra),
      compiledClassHash: ClassHash.fromHex(
        readJson('$fixtures/write/manifest.json')['compiledClassHash'],
      ),
    );
    for (final (name, draft, key) in <(String, TransactionDraft, StarkSigner)>[
      ('invoke', increment, signer),
      ('declare', declare, other),
      ('deploy', deploy, signer),
    ]) {
      final expected = reference[name];
      final prepared = await engine.prepare(
        draft,
        options: TransactionOptions(resourceBounds: limits(name == 'declare')),
      );
      expect(
        prepared.transactionHash,
        TransactionHash.fromHex(expected['hash']),
        reason: name,
      );
      expect(
        await TransactionHasher.hash(
          prepared.request.transaction,
          chainId: chain,
          query: true,
        ),
        TransactionHash.fromHex(expected['queryHash']),
        reason: name,
      );
      final signed = await engine.sign(
        prepared,
        signer: key,
        signatureEncoder: encode,
      );
      expect(
        signed.transaction.common.signature.values.map(
          (felt) => felt.toBigInt(),
        ),
        (expected['valid']['signature'] as List).map((v) => number(v)),
        reason: '$name deterministic signature',
      );
      await comparePayload(signed, expected);
      final submitted = await engine.submit(signed);
      expect(await submitted.status(), isA<TransactionStatusAcceptedOnL2>());
      final receipt = await submitted.waitForReceipt();
      expect(receipt.block, isA<ReceiptBlockBlock>());
    }
  });
  test(
    'lifecycle automatic bounds and nonce coordination for concurrent calls',
    () async {
      Future<BigInt> count() async => (await provider.call(
        request: FunctionCall(
          contractAddress: ContractAddress.fromHex(counter['address']),
          entryPointSelector: await selectorFromName('get_current_count'),
        ),
        blockId: BlockId.latest,
      )).single.toBigInt();
      final start = await count();
      final results = await Future.wait([
        for (var i = 0; i < 2; i++)
          engine.execute(
            increment,
            signer: signer,
            signatureEncoder: encode,
            options: TransactionOptions(
              signQuery: true,
              queryBounds: limits(false),
              simulate: true,
            ),
          ),
      ]);
      expect(
        results.first.transactionHash,
        isNot(results.last.transactionHash),
      );
      for (final result in results) {
        await result.waitForReceipt();
      }
      expect(await count(), start + BigInt.two);
    },
  );
}
