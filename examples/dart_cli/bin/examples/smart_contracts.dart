import 'dart:io';

import 'package:starknet/starknet.dart';

import 'local_devnet.dart';
import '../../tool/devnet/devnet_config.dart';

Future<void> main() => withDevnet((demo) async {
  final owner = await demo.account(0);
  final address = demo.address('counter');
  final abi = await ContractAbi.fromArtifact(
    File('$cairo/artifacts/contract2_Counter.contract_class.json')
        .readAsStringSync(),
  );
  final counter = Contract(
    address: address,
    abi: abi,
    provider: demo.provider,
    account: owner,
  );
  final deployed = await Contract.fromAddress(
    address: address,
    provider: demo.provider,
  );
  print('Counter before: ${(await deployed.call('get_current_count')).single}');
  final call = await counter.prepareCall('get_current_count');
  final raw = await demo.provider.call(request: call, blockId: BlockId.latest);
  print('Decoded return: ${await abi.decodeResult('get_current_count', raw)}');
  await showReceipt(await counter.invoke('increment'));
  final increment = await counter.prepareCall('increment');
  await showReceipt(await owner.execute([increment, increment]));
  print('Counter after: ${(await counter.call('get_current_count')).single}');

  final artifact = await demo.nftArtifact();
  print(
    'Constructor: ${(await artifact.abi.encodeConstructor([owner.address])).values}',
  );
  await showReceipt(
    await owner.declare(
      contractClass: artifact.contractClass,
      compiledClassHash: artifact.compiledClassHash,
    ),
  );
  final deployment = await owner.deployContract(
    artifact: artifact,
    constructorArgs: [owner.address],
    salt: Felt.fromInt(606),
  );
  final contract = await deployment.waitForContract();
  print('Deployed contract: ${contract.address}');
  final receipt = await deployment.transaction.waitForReceipt();
  final events = (receipt.receipt as TransactionReceiptInvoke).value.events;
  final decoded = await contract.decodeEvents(events);
  if (decoded.isNotEmpty) {
    final event = await contract.decodeEvent(decoded.first.source!);
    print('Constructor event: ${event.name}');
  }
});
