@Tags(['integration'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:starknet/accounts.dart';
import 'package:test/test.dart';

import '../../tool/devnet/devnet_config.dart';
import '../../tool/devnet/devnet_manager.dart';
import '../../tool/devnet/fixture_account.dart' show localSigner;
import '../../tool/devnet/snapshot_manager.dart';

/// Reports the owner key but signs with a different deterministic Devnet key.
final class _WrongSigner implements Signer {
  final Signer owner, other;
  int attempts = 0;
  _WrongSigner(this.owner, this.other);
  @override
  SignerCapabilities get capabilities => other.capabilities;
  @override
  Future<PublicKey> publicKey() => owner.publicKey();
  @override
  Future<Signature> sign(SigningRequest request) {
    attempts++;
    return other.sign(request);
  }

  @override
  Future<void> dispose() async {}
}

final class _BadAcceptance extends _WrongSigner
    implements OwnershipAcceptanceSigner {
  _BadAcceptance(super.owner, super.other);
  @override
  Future<Signature> signOwnershipAcceptance(
    OwnershipAcceptanceRequest request,
  ) async {
    final current = await const OpenZeppelinAccountProfile()
        .constructorCalldata(request.currentPublicKey);
    expect(
      request.digest,
      await poseidonHashMany([
        Felt.fromHex('0x537461726b4e6574204d657373616765'),
        Felt.fromHex('0x6163636570745f6f776e657273686970'),
        request.accountAddress,
        current.values.single,
      ]),
    );
    return (other as StarkSigner).signDigest(request.digest);
  }
}

void main() {
  const profile = OpenZeppelinAccountProfile();
  late DevnetManager node;
  late RpcProvider provider;
  late TransactionEngine engine;
  late ChainId chain;
  late ContractAddress owner, recipient, token, counter;
  late StarkSigner signer, other;
  late FunctionCall transfer, increment;

  setUp(() async {
    node = await DevnetManager.start();
    addTearDown(node.close);
    final accounts = await node.rpc.accounts();
    owner = ContractAddress.fromHex(accounts.first['address']);
    recipient = ContractAddress.fromHex(accounts.last['address']);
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
    final contracts = node.contracts['contracts'];
    token = ContractAddress.fromHex(contracts['myToken']['address']);
    counter = ContractAddress.fromHex(contracts['counter']['address']);
    increment = FunctionCall(
      contractAddress: counter,
      entryPointSelector: await selectorFromName('increment'),
    );
    transfer = FunctionCall(
      contractAddress: token,
      entryPointSelector: await selectorFromName('transfer'),
      calldata: [recipient, ...Uint256.fromBigInt(BigInt.from(7)).toCalldata()],
    );
  });

  Future<Account> connect({ContractAddress? address, Signer? key}) =>
      Account.connect(
        engine: engine,
        address: address ?? owner,
        chainId: chain,
        signer: key ?? signer,
        profile: profile,
      );

  Future<Nonce> nonce() =>
      provider.getNonce(blockId: BlockId.latest, contractAddress: owner);
  Future<BigInt> balance(ContractAddress address) async {
    final words = await provider.call(
      request: FunctionCall(
        contractAddress: token,
        entryPointSelector: await selectorFromName('balance_of'),
        calldata: [address],
      ),
      blockId: BlockId.latest,
    );
    return Uint256.fromLimbs(
      low: words.first.toBigInt(),
      high: words.last.toBigInt(),
    ).toBigInt();
  }

  Future<BigInt> count() async => (await provider.call(
    request: FunctionCall(
      contractAddress: counter,
      entryPointSelector: await selectorFromName('get_current_count'),
    ),
    blockId: BlockId.latest,
  )).single.toBigInt();

  Future<void> success(SubmittedTransaction submitted) async {
    final result = await submitted.waitForReceipt();
    expect(await submitted.status(), isA<TransactionStatusAcceptedOnL2>());
    final execution = switch (result.receipt) {
      TransactionReceiptInvoke(:final value) => value.executionResult,
      TransactionReceiptDeclare(:final value) => value.executionResult,
      TransactionReceiptDeployAccount(:final value) => value.executionResult,
      _ => fail('Unexpected receipt type'),
    };
    expect(execution, isA<ExecutionResultSucceeded>());
  }

  test(
    'connect, check deployed key and compare local and SRC-6 validation',
    () async {
      final account = await connect();
      final key = await account.getPublicKey();
      expect(key.bytes, (await signer.publicKey()).bytes);
      await expectLater(
        connect(key: other),
        throwsA(
          isA<StarknetException>().having(
            (e) => e.operation,
            'operation',
            'accountSigner',
          ),
        ),
      );
      final digest = Felt.fromInt(42);
      for (final signingKey in [signer, other]) {
        final signature = await signingKey.signDigest(digest);
        expect(
          await verifyStarkSignature(key, digest, signature),
          signingKey == signer,
        );
        expect(
          await account.isValidSignature(hash: digest, signature: signature),
          signingKey == signer,
        );
      }
    },
  );

  test('derive, explicitly fund, deploy and reconnect', () async {
    final pending = await Account.undeployed(
      engine: engine,
      chainId: chain,
      profile: profile,
      signer: signer,
      salt: Felt.fromInt(0x123),
    );
    final reference = readJson(
      '$fixtures/write/transaction_vectors.json',
    )['deploy'];
    expect(pending.address, ContractAddress.fromHex(reference['address']));
    expect(await pending.isDeployed(), isFalse);
    await expectLater(pending.execute([increment]), throwsStateError);
    await node.rpc.mint(
      pending.address.toCanonicalHex(),
      BigInt.from(10).pow(20),
    );
    final prepared = await pending.prepareDeployment();
    expect(prepared.request.transaction.common.nonce.toBigInt(), BigInt.zero);
    await success(await pending.deploy());
    expect(await pending.isDeployed(), isTrue);
    final deployed = await connect(address: pending.address);
    expect(
      (await deployed.getPublicKey()).bytes,
      (await signer.publicKey()).bytes,
    );
    await expectLater(deployed.deploy(), throwsStateError);
  });

  test('transfer MyToken and verify both balances', () async {
    final account = await connect();
    final before = await balance(owner);
    final received = await balance(recipient);
    await success(await account.execute([transfer]));
    expect(await balance(owner), before - BigInt.from(7));
    expect(await balance(recipient), received + BigInt.from(7));
  });

  test('multicall transfers and increments under one nonce', () async {
    final account = await connect();
    final before = await nonce();
    final received = await balance(recipient);
    final initial = await count();
    await success(await account.execute([transfer, increment]));
    expect((await nonce()).toBigInt(), before.toBigInt() + BigInt.one);
    expect(await count(), initial + BigInt.one);
    expect(await balance(recipient), received + BigInt.from(7));
  });

  test('account declares the auxiliary Sierra class', () async {
    final account = await connect(address: recipient, key: other);
    final artifact = File(verifiedSierra()).readAsStringSync();
    final hash = await sierraClassHash(artifact);
    final manifest = readJson('$fixtures/write/manifest.json');
    await success(
      await account.declare(
        contractClass: await SierraClassForSubmission.fromArtifact(artifact),
        compiledClassHash: ClassHash.fromHex(manifest['compiledClassHash']),
      ),
    );
    expect(
      await provider.getClass(blockId: BlockId.latest, classHash: hash),
      isA<ContractClassSierra>(),
    );
  });

  test('wrong signature is rejected without nonce or state changes', () async {
    final wrong = _WrongSigner(signer, other);
    final account = await connect(key: wrong);
    final before = await nonce();
    final initial = await count();
    await expectLater(
      account.execute([increment]),
      throwsA(
        isA<StarknetException>()
            .having(
              (e) => e.submissionOutcome,
              'outcome',
              SubmissionOutcome.rejected,
            )
            .having((e) => e.rpcCode, 'code', 55),
      ),
    );
    expect(wrong.attempts, 1);
    expect(await nonce(), before);
    expect(await count(), initial);
  });

  test('recover a lost rotation response and retry failed verification without rebroadcast', () async {
    final proxy = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => proxy.close(force: true));
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    var writes = 0;
    var hidden = true;
    var failKeyRead = false;
    proxy.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final rpc = jsonDecode(body);
      final method = rpc['method'];
      final response = request.response;
      response.headers.contentType = ContentType.json;
      if (hidden && method == 'starknet_getTransactionStatus') {
        response.write(
          jsonEncode({
            'jsonrpc': '2.0',
            'id': rpc['id'],
            'error': {'code': 29, 'message': 'missing'},
          }),
        );
      } else if (failKeyRead && method == 'starknet_call') {
        response.statusCode = 503;
      } else {
        final forward = await client.postUrl(node.rpc.endpoint);
        forward.headers.contentType = ContentType.json;
        forward.write(body);
        final reply = await forward.close();
        if (method == 'starknet_addInvokeTransaction') {
          writes++;
          await reply.drain<void>();
          response.statusCode = 503;
        } else {
          await response.addStream(reply);
        }
      }
      await response.close();
    });
    final relay = await RpcProvider.open(
      RpcProviderOptions(
        url: Uri.parse('http://127.0.0.1:${proxy.port}'),
        allowLocalHttp: true,
      ),
    );
    addTearDown(relay.dispose);
    final shared = TransactionEngine(provider: relay);
    addTearDown(shared.dispose);
    final account = await Account.connect(
      engine: shared,
      address: owner,
      chainId: chain,
      signer: signer,
      profile: profile,
    );
    late TransactionHash hash;
    try {
      await account.rotateKey(newSigner: other);
      fail('Submission response should be lost');
    } on UncertainSubmission catch (e) {
      hash = e.transactionHash;
    }
    Future<KeyRotation?> recover() =>
        account.reconcileKeyRotation(transactionHash: hash, newSigner: other);
    expect(await recover(), isNull);
    hidden = false;
    final rotation = (await recover())!;
    await expectLater(
      rotation.waitForReceipt(
        options: const TransactionWaitOptions(
          finality: TransactionFinalityStatus.acceptedOnL1,
          timeout: Duration(milliseconds: 80),
        ),
      ),
      throwsA(isA<TimeoutException>()),
    );
    failKeyRead = true;
    await expectLater(
      rotation.waitForReceipt(),
      throwsA(isA<StarknetException>()),
    );
    expect(account.signer, same(signer));
    await expectLater(
      account.execute([increment]),
      throwsA(isA<KeyRotationPending>()),
    );
    failKeyRead = false;
    await rotation.waitForReceipt();
    expect(account.signer, same(other));
    expect(writes, 1);
    await account.verifySigner();
  });

  test('rotate, recover confirmation and reject the previous owner', () async {
    final account = await connect();
    final sibling = await connect();
    final before = await nonce();
    final initial = await balance(owner);
    final oldKey = await signer.publicKey();
    final newKey = await other.publicKey();
    final rotation = await account.rotateKey(newSigner: other);
    expect(account.signer, same(signer));
    await expectLater(
      sibling.execute([increment]),
      throwsA(isA<KeyRotationPending>()),
    );
    await expectLater(
      rotation.waitForReceipt(
        cancellation: TransactionCancellation()..cancel(),
      ),
      throwsA(isA<TransactionCancelled>()),
    );
    expect(account.signer, same(signer));
    final recovered = await account.reconcileKeyRotation(
      transactionHash: rotation.transactionHash,
      newSigner: other,
    );
    final result = await recovered!.waitForReceipt();
    final receipt = (result.receipt as TransactionReceiptInvoke).value;
    expect(receipt.executionResult, isA<ExecutionResultSucceeded>());
    expect(account.address, owner);
    expect(account.signer, same(other));
    await account.verifySigner();
    expect((await account.getPublicKey()).bytes, newKey.bytes);
    expect(await balance(owner), initial);
    expect((await nonce()).toBigInt(), before.toBigInt() + BigInt.one);
    for (final (name, key) in [
      ('OwnerRemoved', oldKey),
      ('OwnerAdded', newKey),
    ]) {
      final selector = await selectorFromName(name);
      final event = receipt.events.singleWhere(
        (event) =>
            event.fromAddress == owner &&
            event.keys.first.toBigInt() == selector.toBigInt(),
      );
      expect(event.keys.last.bytes, key.bytes);
    }
    await expectLater(
      sibling.execute([increment]),
      throwsA(
        isA<StarknetException>().having(
          (e) => e.operation,
          'operation',
          'staleSigner',
        ),
      ),
    );
    await success(await account.execute([increment]));
    final after = await nonce();
    final wrong = await connect(key: _WrongSigner(other, signer));
    await expectLater(
      wrong.execute([increment]),
      throwsA(isA<StarknetException>().having((e) => e.rpcCode, 'code', 55)),
    );
    expect(await nonce(), after);
    expect(await count(), BigInt.two);
    await (await account.rotateKey(newSigner: signer)).waitForReceipt();
    await rotation.waitForReceipt();
    expect(account.signer, same(signer));
  });

  test('invalid ownership acceptance preserves the original signer and nonce', () async {
    final account = await connect();
    final before = await nonce();
    await expectLater(
      account.rotateKey(newSigner: signer),
      throwsArgumentError,
    );
    await expectLater(
      account.rotateKey(newSigner: _BadAcceptance(other, signer)),
      throwsA(
        isA<StarknetException>().having(
          (e) => e.operation,
          'operation',
          'ownershipAcceptance',
        ),
      ),
    );
    expect(account.signer, same(signer));
    expect(await nonce(), before);
    // Bypass the local acceptance check with a deliberately invalid self-call.
    // A mined revert consumes a nonce even though the owner is unchanged.
    final key = await profile.constructorCalldata(await other.publicKey());
    final invalid = FunctionCall(
      contractAddress: owner,
      entryPointSelector: await selectorFromName('set_public_key'),
      calldata: [
        key.values.single,
        Felt.fromInt(2),
        Felt.fromInt(1),
        Felt.fromInt(1),
      ],
    );
    final bound = ResourceBounds(
      maxAmount: BigInt.from(100000),
      maxPricePerUnit: BigInt.from(10).pow(12),
    );
    final submitted = await account.execute(
      [invalid],
      options: TransactionOptions(
        resourceBounds: ResourceBoundsMapping(
          l1Gas: bound,
          l1DataGas: bound,
          l2Gas: ResourceBounds(
            maxAmount: BigInt.from(50000000),
            maxPricePerUnit: bound.maxPricePerUnit,
          ),
        ),
      ),
    );
    final receipt =
        (await submitted.waitForReceipt()).receipt as TransactionReceiptInvoke;
    expect(receipt.value.executionResult, isA<ExecutionResultReverted>());
    expect((await nonce()).toBigInt(), before.toBigInt() + BigInt.one);
    await account.verifySigner();
    await success(await account.execute([increment]));
  });

  test(
    'shared account lanes serialize writes and survive independent disposal',
    () async {
      final first = await connect();
      final sibling = await connect();
      final independent = await connect(address: recipient, key: other);
      final start = (await nonce()).toBigInt();
      final results = await Future.wait([
        first.execute([increment]),
        sibling.execute([increment]),
        first.execute([increment]),
        independent.execute([increment]),
      ]);
      await first.dispose();
      await first.dispose();
      expect(first.isDisposed, isTrue);
      for (final job in [
        () => first.execute([increment]),
        () => first.getPublicKey(),
        () => first.isDeployed(),
        () => first.verifySigner(),
      ]) {
        await expectLater(
          job(),
          throwsA(
            isA<StarknetException>().having(
              (e) => e.kind,
              'kind',
              FailureKind.closed,
            ),
          ),
        );
      }
      expect(results.map((tx) => tx.transactionHash).toSet(), hasLength(4));
      await Future.wait(results.map(success));
      final nonces = <BigInt>[];
      for (final result in results.take(3)) {
        final tx = await provider.getTransactionByHash(
          transactionHash: result.transactionHash,
        ) as TransactionInvoke;
        nonces.add(
          (tx.value as InvokeTransactionV3Variant).value.nonce.toBigInt(),
        );
      }
      expect(
        nonces,
        unorderedEquals([start, start + BigInt.one, start + BigInt.two]),
      );
      expect(await count(), BigInt.from(5));
      await success(await sibling.execute([increment]));
      await independent.verifySigner();
    },
  );
}
