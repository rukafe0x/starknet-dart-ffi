import 'package:starknet/starknet.dart';

import 'local_devnet.dart';

Future<void> main() => withDevnet((demo) async {
  final author = await demo.account(0);
  final submitter = await demo.account(1);
  final counter = await Contract.fromAddress(
    address: demo.address('counter'),
    provider: demo.provider,
  );
  final request = OutsideExecution(
    caller: submitter.address,
    nonce: Felt.fromInt(60),
    executeAfter: BigInt.zero,
    executeBefore: BigInt.from(4102444800),
    calls: [await counter.prepareCall('increment')],
  );
  final data = await request.typedData(author.chainId);
  print('Outside execution hash: ${await data.messageHash(author.address)}');
  check(
    await author.isOutsideExecutionNonceValid(request.nonce),
    'Outside nonce is available',
  );
  final signed = await author.signOutsideExecution(request);
  final call = await signed.prepareCall();
  showCall('execute_from_outside_v2', call);
  await showReceipt(await submitter.execute([call]));
  print('Counter: ${(await counter.call('get_current_count')).single}');
  check(
    !await author.isOutsideExecutionNonceValid(request.nonce),
    'Outside nonce consumed',
  );
  try {
    await submitter.execute([call]);
    throw StateError('Replay unexpectedly succeeded');
  } on StarknetException catch (error) {
    print('Replay rejected: ${error.kind.name}');
  }
});
