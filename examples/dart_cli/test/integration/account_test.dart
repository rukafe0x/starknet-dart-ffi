@Tags(['integration'])
library;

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
    await expectLater(pending.execute([increment]), throwsStateError);
    await node.rpc.mint(
      pending.address.toCanonicalHex(),
      BigInt.from(10).pow(20),
    );
    final prepared = await pending.prepareDeployment();
    expect(prepared.request.transaction.common.nonce.toBigInt(), BigInt.zero);
    await success(await pending.deploy());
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
}
