import 'package:starknet/starknet.dart';

import 'local_devnet.dart';

Future<void> main() => withDevnet((demo) async {
  final owner = await demo.account(0);
  final target = await Contract.fromAddress(
    address: demo.address('counter'),
    provider: demo.provider,
  );
  final call = await target.prepareCall('increment');
  final profile = owner.profile;
  final draft = InvokeV3Builder(
    senderAddress: owner.address,
    calldata: await profile.encodeCalls([call]),
  );
  final rpc = demo.provider;
  final nonce = await rpc.getNonce(
    blockId: BlockId.latest,
    contractAddress: owner.address,
  );
  final finalized = await demo.engine.prepare(draft);
  final query = await draft.prepareQuery(
    chainId: owner.chainId,
    nonce: nonce,
    resourceBounds: finalized.request.transaction.common.resourceBounds,
  );
  final querySignature = profile.encodeSignature(
    query.request,
    await owner.signer.sign(query.request),
  );
  final estimate = query.forEstimation(querySignature);
  final fees = await rpc.estimateFee(
    transactions: [estimate],
    blockId: BlockId.latest,
  );
  print('Estimated fee: ${fees.single.overallFee} ${fees.single.unit.name}');
  final simulation = await rpc.simulateTransactions(
    transactions: [estimate],
    blockId: BlockId.latest,
  );
  print('Simulated transactions: ${simulation.transactions.length}');
  final messageFee = await rpc.estimateMessageFee(
    blockId: BlockId.latest,
    message: MessageFromL1(
      fromAddress: BigInt.one,
      toAddress: demo.address('l2Receiver'),
      selector: await selectorFromName('handle_message_from_l1'),
      payload: Calldata([Felt.fromInt(2)]),
    ),
  );
  print('L1 handler fee: ${messageFee.overallFee} ${messageFee.unit.name}');
  print('Finalized hash: ${finalized.request.digest}');
  print(
    'Independently calculated hash: ${await TransactionHasher.hash(finalized.request.transaction, chainId: owner.chainId)}',
  );
  final signed = await demo.engine.sign(
    finalized,
    signer: owner.signer,
    signatureEncoder: profile.encodeSignature,
  );
  final submitted = await demo.engine.submit(signed);
  print('Status: ${(await submitted.status()).runtimeType}');
  await showReceipt(submitted);
  final tracked = demo.engine.track(submitted.transactionHash);
  print('Tracked hash: ${tracked.transactionHash}');
  final recovered = await demo.engine.reconcile(tracked.transactionHash);
  print('Known submission found: ${recovered != null}');
  final coordinated = await demo.engine.execute(
    draft,
    signer: owner.signer,
    signatureEncoder: profile.encodeSignature,
  );
  await showReceipt(coordinated);
  print('Counter: ${(await target.call('get_current_count')).single}');

  final artifact = await demo.nftArtifact();
  final declare = DeclareV3Builder(
    senderAddress: owner.address,
    contractClass: artifact.contractClass,
    compiledClassHash: artifact.compiledClassHash,
  );
  print('Declare draft sender: ${await declare.address}');
  final salt = Felt.fromInt(123);
  final deploy = DeployAccountV3Builder(
    classHash: profile.classHash,
    salt: salt,
    constructorCalldata: await profile.constructorCalldata(
      await owner.signer.publicKey(),
    ),
  );
  print('Deploy-account draft address: ${await deploy.address}');
});
