import 'dart:io';

import 'package:starknet/starknet.dart';

/// Explicit opt-in, read-only smoke check. Never prints the endpoint.
Future<void> main() async {
  final endpoint = Platform.environment['STARKNET_SEPOLIA_RPC'];
  if (endpoint == null || Uri.tryParse(endpoint)?.scheme != 'https') {
    throw StateError('Set STARKNET_SEPOLIA_RPC to an HTTPS endpoint');
  }
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: Uri.parse(endpoint), verifyRpcVersion: true),
  );
  try {
    if (await provider.chainId() != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Unexpected chain');
    }
    final head = await provider.blockHashAndNumber();
    await provider.getBlockTransactionCount(
      blockId: BlockId.hash(head.blockHash),
    );
    await provider.syncing();
    stdout.writeln('Sepolia network and block checks passed');
  } finally {
    await provider.dispose();
  }
}
