import 'package:starknet/starknet.dart';

import 'local_devnet.dart';

Future<void> main() => withDevnet((demo) async {
  final signer = await StarkSigner.generate();
  demo.own(signer.dispose);
  final chain = await demo.provider.chainId();
  const profile = OpenZeppelinAccountProfile();
  final pending = await Account.undeployed(
    engine: demo.engine,
    chainId: chain,
    profile: profile,
    signer: signer,
    salt: Felt.fromInt(123),
  );
  demo.own(pending.dispose);
  print('Derived address: ${pending.address}');
  check(!await pending.isDeployed(), 'Account starts undeployed');
  await demo.node.rpc.mint(
    pending.address.toCanonicalHex(),
    BigInt.from(10).pow(20),
  );
  print(
    'Prepared deploy: ${(await pending.prepareDeployment()).request.digest}',
  );
  await showReceipt(await pending.deploy());
  check(await pending.isDeployed(), 'Account deployed');
  final account = await Account.connect(
    engine: demo.engine,
    address: pending.address,
    chainId: chain,
    signer: signer,
    profile: profile,
  );
  demo.own(account.dispose);
  await account.verifySigner();
  print('Account key bytes: ${(await account.getPublicKey()).bytes.length}');
  final hash = Felt.fromInt(42);
  check(
    await account.isValidSignature(
      hash: hash,
      signature: await signer.signDigest(hash),
    ),
    'SRC-6 signature valid',
  );
  final counter = await Contract.fromAddress(
    address: demo.address('counter'),
    provider: demo.provider,
  );
  final call = await counter.prepareCall('increment');
  print(
    'Prepared invoke: ${(await account.prepareInvoke([call])).request.digest}',
  );
  await showReceipt(await account.execute([call]));
  await showReceipt(await demo.declareAuxiliary(account));
});
