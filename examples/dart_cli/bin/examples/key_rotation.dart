import 'package:starknet/starknet.dart';

import 'local_devnet.dart';

Future<void> main() => withDevnet((demo) async {
  final account = await demo.account(0);
  final newSigner = await StarkSigner.generate();
  demo.own(newSigner.dispose);
  final rotation = await account.rotateKey(newSigner: newSigner);
  print('Rotation hash: ${rotation.transactionHash}');
  try {
    await rotation.waitForReceipt(
      cancellation: TransactionCancellation()..cancel(),
    );
    throw StateError('Expected the wait to be cancelled');
  } on TransactionCancelled {
    print('Local wait cancelled. Recovering using the known hash.');
  }
  final recovered = await account.reconcileKeyRotation(
    transactionHash: rotation.transactionHash,
    newSigner: newSigner,
  );
  await recovered!.waitForReceipt();
  await account.verifySigner();
  check(
    identical(account.signer, newSigner),
    'New signer verified after recovery',
  );
});
