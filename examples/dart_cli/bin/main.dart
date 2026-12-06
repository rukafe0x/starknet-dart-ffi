import 'dart:io';

import 'package:starknet/starknet.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln('Usage: dart run bin/main.dart <http-url> <ws-url>');
    exitCode = 64;
    return;
  }
  final client = await StarknetClient.open(
    ProviderOptions(
      httpUrl: Uri.parse(args[0]),
      webSocketUrl: Uri.parse(args[1]),
      allowLocalDevnet: true,
    ),
  );
  try {
    final (version, chain, height) = await (
      client.specVersion(),
      client.chainId(),
      client.blockNumber(),
    ).wait;
    stdout.writeln('RPC $version · chain $chain · block $height');
    final header = await client.newHeads().first.timeout(
      const Duration(seconds: 30),
    );
    stdout.writeln('Header ${header.number} · ${header.hash}');
  } finally {
    await client.close();
  }
}
