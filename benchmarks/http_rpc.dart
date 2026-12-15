import 'dart:convert';
import 'dart:io';

import 'package:starknet/starknet.dart';

double micros(Stopwatch watch) => watch.elapsedTicks * 1e6 / watch.frequency;

String timing(List<double> times) {
  times.sort();
  double at(double fraction) => times[((times.length - 1) * fraction).round()];
  return 'median ${at(.5).toStringAsFixed(1)} us, p95 ${at(.95).toStringAsFixed(1)} us';
}

Future<void> main(List<String> args) async {
  final node = Uri.parse(args.single);
  final address = ContractAddress.fromHex('0x1');
  final selector = EntryPointSelector.fromHex('0x1');
  final large = List.filled(
    45000,
    '0x${(Felt.modulus - BigInt.one).toRadixString(16)}',
  );
  final largeJson = jsonEncode({'jsonrpc': '2.0', 'id': 1, 'result': large});
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    await request.drain<void>();
    request.response.headers.contentType = ContentType.json;
    request.response.write(largeJson);
    await request.response.close();
  });
  final fixtureUrl = Uri.parse('http://127.0.0.1:${server.port}/rpc');
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: node, allowLocalHttp: true),
  );
  final fixture = await RpcProvider.open(
    RpcProviderOptions(url: fixtureUrl, allowLocalHttp: true),
  );
  try {
    await provider.blockNumber();
    final height = BlockId.hash(
      (await provider.blockHashAndNumber()).blockHash,
    );
    final call = FunctionCall(
      contractAddress: address,
      entryPointSelector: selector,
    );
    await fixture.call(request: call, blockId: BlockId.latest);
    final small = <double>[],
        block = <double>[],
        state = <double>[],
        paged = <double>[],
        bulk = <double>[];
    for (var i = 0; i < 20; i++) {
      final watch = Stopwatch()..start();
      await provider.blockNumber();
      small.add(micros(watch));
      watch.reset();
      await provider.getBlockWithTxs(blockId: height);
      block.add(micros(watch));
      watch.reset();
      await provider.getStateUpdate(blockId: height);
      state.add(micros(watch));
      watch.reset();
      final filter = EventFilter(fromBlock: height, toBlock: height);
      final page = await provider.getEvents(filter: filter, chunkSize: 1);
      if (page.continuationToken case final token?) {
        await provider.getEvents(
          filter: filter,
          chunkSize: 1,
          continuationToken: token,
        );
      }
      paged.add(micros(watch));
      watch.reset();
      final result = await fixture.call(request: call, blockId: BlockId.latest);
      if (result.length != large.length) {
        throw StateError('Invalid benchmark fixture length');
      }
      bulk.add(micros(watch));
    }
    final sync = Stopwatch()..start();
    for (var i = 0; i < 10000; i++) {
      StarknetSdk.bridgeVersion();
    }
    final syncCost = micros(sync) / 10000;
    final concurrent = Stopwatch()..start();
    for (var i = 0; i < 15; i++) {
      await Future.wait(List.generate(16, (_) => provider.blockNumber()));
    }
    stdout.writeln(
      '${Platform.operatingSystem} Dart ${Platform.version.split(' ').first}',
    );
    stdout.writeln('Dart HTTP block number (20): ${timing(small)}');
    stdout.writeln('Dart block with transactions (20): ${timing(block)}');
    stdout.writeln('Dart state update (20): ${timing(state)}');
    stdout.writeln(
      'Dart event pagination (20, up to two pages): ${timing(paged)}',
    );
    stdout.writeln(
      'Typed ${large.length} felt transfer (${largeJson.length} ASCII bytes, 20): ${timing(bulk)}',
    );
    stdout.writeln(
      'Synchronous metadata FFI (10000): ${syncCost.toStringAsFixed(2)} us/call',
    );
    stdout.writeln(
      'Concurrent block reads (16 in flight): ${(240 / concurrent.elapsedMicroseconds * 1e6).toStringAsFixed(1)} requests/s',
    );
    stdout.writeln('Process RSS after test: ${ProcessInfo.currentRss} bytes');
  } finally {
    await provider.dispose();
    await fixture.dispose();
    await server.close(force: true);
  }
}
