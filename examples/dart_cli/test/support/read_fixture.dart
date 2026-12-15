import '../../tool/devnet/devnet_config.dart';
import '../../tool/devnet/devnet_rpc.dart';

Future<Json> prepareReads(DevnetRpc rpc, Json signed) async {
  final baseline = await rpc.call('starknet_blockHashAndNumber');
  final invoke = signed['invoke'];
  final submitted = await rpc.call('starknet_addInvokeTransaction', {
    'invoke_transaction': invoke['valid'],
  });
  require(
    hex(submitted['transaction_hash']) == invoke['hash'],
    'Counter transaction hash mismatch',
  );
  final increment = await rpc.mined(invoke['hash']);
  final mintEvent = await rpc.mint(signed['owner'], BigInt.from(500000));
  return {
    ...signed,
    'baseline': baseline['block_hash'],
    'increment': increment,
    'mintEvent': mintEvent,
    'head': await rpc.call('starknet_blockHashAndNumber'),
  };
}
