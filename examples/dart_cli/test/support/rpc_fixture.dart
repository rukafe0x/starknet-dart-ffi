import 'package:starknet/starknet.dart';

import '../../tool/devnet/devnet_config.dart';
import '../../tool/devnet/devnet_manager.dart';
import '../../tool/devnet/devnet_rpc.dart';
import '../../tool/devnet/fixture_signer.dart';

export '../../tool/devnet/devnet_config.dart' show Json;

final class RpcFixture {
  final Json data;
  final DevnetManager _node;
  RpcFixture._(this.data, this._node);

  static Future<RpcFixture> start(
    Future<Json> Function(DevnetRpc, Json) prepare, {
    bool writes = false,
  }) async {
    final signer = await FixtureSigner.prepare();
    final node = await DevnetManager.start();
    try {
      final signed = await signer.sign(
        node.rpc,
        node.contracts,
        writes: writes,
      );
      return RpcFixture._(await prepare(node.rpc, signed), node);
    } catch (_) {
      await node.close();
      rethrow;
    }
  }

  Future<void> dispose() => _node.close();

  Future<RpcProvider> open() => RpcProvider.open(
    RpcProviderOptions(
      url: _node.rpc.endpoint,
      allowLocalHttp: true,
      verifyRpcVersion: true,
    ),
  );

  Json get counter => data['counter'] as Json;
  ContractAddress get counterAddress =>
      ContractAddress.fromHex(counter['address'] as String);
  EntryPointSelector selector(String name) => EntryPointSelector.fromHex(
    (counter['selectors'] as Json)[name] as String,
  );

  Future<BigInt> count(RpcProvider provider, BlockId block) async {
    final result = await provider.call(
      blockId: block,
      request: FunctionCall(
        contractAddress: counterAddress,
        entryPointSelector: selector('get_current_count'),
      ),
    );
    return result.single.toBigInt();
  }
}
