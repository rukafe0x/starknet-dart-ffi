import 'dart:io';

import 'package:starknet/starknet.dart';

String distribution(List<double> samples) {
  samples.sort();
  double percentile(double p) => samples[((samples.length - 1) * p).round()];
  return 'median ${percentile(.5).toStringAsFixed(2)} µs, p95 ${percentile(.95).toStringAsFixed(2)} µs';
}

Future<void> main(List<String> args) async {
  final http = Uri.parse(args.single);
  final client = await StarknetClient.open(
    ProviderOptions(
      httpUrl: http,
      webSocketUrl: http.replace(scheme: 'ws', path: '/ws'),
      allowLocalDevnet: true,
    ),
  );
  try {
    await client.blockNumber();
    final sync = <double>[], httpReads = <double>[];
    for (var batch = 0; batch < 30; batch++) {
      final watch = Stopwatch()..start();
      for (var i = 0; i < 1000; i++) {
        StarknetSdk.bridgeVersion();
      }
      sync.add(watch.elapsedTicks * 1000 / watch.frequency);
      watch.reset();
      await client.blockNumber();
      httpReads.add(watch.elapsedTicks * 1000000 / watch.frequency);
    }
    stdout.writeln(
      '${Platform.operatingSystem} ${Platform.version.split(" ").first} | sync bridge (30 × 1000): ${distribution(sync)} | loopback HTTP (30): ${distribution(httpReads)}',
    );
  } finally {
    await client.close();
  }
}
