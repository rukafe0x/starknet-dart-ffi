@Tags(['integration'])
library;

import 'dart:io';

import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

import '../../tool/devnet/devnet_manager.dart';
import '../../tool/devnet/fixture_account.dart' show localSigner;

void main() {
  late DevnetManager node;
  late RpcProvider provider;
  late Account owner;
  late Account submitter;
  late Contract counter;
  late ERC20 token;

  setUp(() async {
    node = await DevnetManager.start();
    addTearDown(node.close);
    provider = await RpcProvider.open(
      RpcProviderOptions(
        url: node.rpc.endpoint,
        allowLocalHttp: true,
        verifyRpcVersion: true,
      ),
    );
    addTearDown(provider.dispose);
    final engine = TransactionEngine(provider: provider);
    addTearDown(engine.dispose);
    final chain = await provider.chainId();
    final accounts = await node.rpc.accounts();
    Future<Account> connect(Map<String, dynamic> fixture) async {
      final signer = await localSigner(fixture);
      addTearDown(signer.dispose);
      final account = await Account.connect(
        engine: engine,
        address: ContractAddress.fromHex(fixture['address'] as String),
        chainId: chain,
        signer: signer,
        profile: const OpenZeppelinAccountProfile(),
      );
      addTearDown(account.dispose);
      return account;
    }

    owner = await connect(accounts.first);
    submitter = await connect(accounts.last);
    final fixtures = node.contracts['contracts'] as Map<String, dynamic>;
    ContractAddress addr(String name) => ContractAddress.fromHex(
      (fixtures[name] as Map<String, dynamic>)['address'] as String,
    );
    counter = await Contract.fromAddress(
      address: addr('counter'),
      provider: provider,
    );
    token = await ERC20.fromAddress(
      address: addr('myToken'),
      provider: provider,
      account: owner,
    );
  });

  test(
    'ABI reads, account multicall, ERC20 transfer and event decoding',
    () async {
      final before = (await counter.call('get_current_count')).single as BigInt;
      final balance = await token.balanceOf(submitter.address);
      final amount = Uint256.fromBigInt(BigInt.from(7));
      final tx = await owner.execute([
        await counter.prepareCall('increment'),
        await token.prepareTransfer(submitter.address, amount),
      ]);
      final receipt = await tx.waitForReceipt();
      expect(
        (await counter.call('get_current_count')).single,
        before + BigInt.one,
      );
      expect(
        (await token.balanceOf(submitter.address)).toBigInt(),
        balance.toBigInt() + BigInt.from(7),
      );
      expect(await token.symbol(), isNotEmpty);
      final event = (await token.contract.decodeEvents(
        (receipt.receipt as TransactionReceiptInvoke).value.events,
      )).single;
      expect(event.name, endsWith('::Transfer'));
      expect(event.fields.values, contains(amount));
      final filter = EventFilter(addresses: [token.contract.address]);
      final first = await provider.getEvents(filter: filter, chunkSize: 1);
      expect(first.continuationToken, isNotNull);
      final page = await provider.getEvents(
        filter: filter,
        chunkSize: 1,
        continuationToken: first.continuationToken,
      );
      final rpcEvent = await token.contract.decodeEvent(page.events.single);
      expect(rpcEvent.fields, event.fields);
      expect(
        (rpcEvent.source as EmittedEvent).transactionHash,
        tx.transactionHash,
      );
    },
  );

  test('SNIP-12 signing and SNIP-9 v2 execution by a second account', () async {
    final request = OutsideExecution(
      caller: submitter.address,
      nonce: Felt.fromInt(60),
      executeAfter: BigInt.zero,
      executeBefore: BigInt.from(4102444800),
      calls: [await counter.prepareCall('increment')],
    );
    final data = await request.typedData(owner.chainId);
    final signed = await owner.signOutsideExecution(request);
    expect(
      await owner.verifyTypedData(data, signed.signature, onChain: false),
      isTrue,
    );
    expect(await owner.verifyTypedData(data, signed.signature), isTrue);
    expect(await owner.isOutsideExecutionNonceValid(request.nonce), isTrue);
    final call = await signed.prepareCall();
    final before = (await counter.call('get_current_count')).single as BigInt;
    final tx = await submitter.execute([call]);
    await tx.waitForReceipt();
    expect(
      (await counter.call('get_current_count')).single,
      before + BigInt.one,
    );
    expect(await owner.isOutsideExecutionNonceValid(request.nonce), isFalse);
    await expectLater(
      submitter.execute([call]),
      throwsA(isA<StarknetException>()),
    );
    expect(
      (await counter.call('get_current_count')).single,
      before + BigInt.one,
    );
  });

  test('declares and deploys an ERC721 and transfers its token', () async {
    final fixtures = Directory('../../validation/fixtures/cairo-2.6.2/phase6');
    final sierra = await File.fromUri(
      fixtures.uri.resolve('Phase6Nft.contract_class.json'),
    ).readAsString();
    final casm = await File.fromUri(
      fixtures.uri.resolve('Phase6Nft.compiled_contract_class.json'),
    ).readAsString();
    final artifact = await ContractArtifact.fromJson(
      sierra: sierra,
      casm: casm,
      algorithm: CompiledClassHashAlgorithm.blake2s,
    );
    final declare = await owner.declare(
      contractClass: artifact.contractClass,
      compiledClassHash: artifact.compiledClassHash,
    );
    await declare.waitForReceipt();
    final deployment = await owner.deployContract(
      artifact: artifact,
      constructorArgs: [owner.address],
      salt: Felt.fromInt(606),
    );
    final nft = ERC721(await deployment.waitForContract());
    final id = Uint256.fromBigInt(BigInt.one);
    expect(await nft.name(), 'Phase Six NFT');
    expect(await nft.ownerOf(id), owner.address);
    final tx = await nft.transferFrom(owner.address, submitter.address, id);
    await tx.waitForReceipt();
    expect(await nft.ownerOf(id), submitter.address);
  });
}
