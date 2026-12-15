import '../../tool/devnet/devnet_config.dart';
import '../../tool/devnet/devnet_rpc.dart';

Future<Json> prepareWrites(DevnetRpc rpc, Json signed) async {
  await rpc.mint(signed['deploy']['address'], BigInt.from(10).pow(20));
  return signed;
}
