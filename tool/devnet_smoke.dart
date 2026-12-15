import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:starknet/starknet.dart';

Future<void> main(List<String> args) async {
  final http = Uri.parse(args.single);
  final options = ProviderOptions(
    httpUrl: http,
    webSocketUrl: http.replace(scheme: 'ws', path: '/ws'),
    allowLocalDevnet: true,
  );
  final c = await StarknetClient.open(options);
  final admin = HttpClient();
  final errors = <Object>[];
  final first = <BlockHeader>[], second = <BlockHeader>[];
  Future<void> mine() async {
    final request = await admin.postUrl(http);
    request.headers.contentType = ContentType.json;
    request.write(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'devnet_createBlock',
        'params': {},
      }),
    );
    final response = await request.close();
    final text = await response.transform(utf8.decoder).join();
    if ((jsonDecode(text) as Map)['result'] == null) {
      throw StateError('Devnet block creation failed');
    }
  }

  Future<void> until(bool Function() condition) async {
    for (var i = 0; i < 30; i++) {
      if (errors.isNotEmpty) throw errors.first;
      if (condition()) return;
      await mine();
      await Future<void>.delayed(const Duration(milliseconds: 140));
    }
    throw StateError('Header delivery timed out');
  }

  try {
    final (version, chain, height) = await (
      c.specVersion(),
      c.chainId(),
      c.blockNumber(),
    ).wait;
    if (version.text != '0.10.2' ||
        chain.bytes.length != 32 ||
        height < BigInt.zero) {
      throw StateError('Unexpected RPC result');
    }
    final a = c.newHeads().listen(first.add, onError: errors.add);
    final b = c.newHeads().listen(second.add, onError: errors.add);
    try {
      await until(
        () =>
            first.isNotEmpty &&
            second.isNotEmpty &&
            first.last.hash == second.last.hash,
      );
      await a.cancel().timeout(const Duration(seconds: 12));
      final stopped = first.length, previous = second.last.number;
      await until(() => second.last.number > previous);
      if (first.length != stopped) {
        throw StateError('Received a header after cancellation');
      }
    } finally {
      await a.cancel();
      await b.cancel();
    }
    await c.disconnectWebSocket();
    await c.blockNumber();
    stdout.writeln(
      'RPC $version, chain $chain, two native streams, acknowledged cancellation and HTTP reuse passed',
    );
  } finally {
    admin.close(force: true);
    await c.close();
    await c.close();
  }
}
