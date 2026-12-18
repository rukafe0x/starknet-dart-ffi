import 'dart:async';
import 'dart:io';

import 'devnet/devnet_config.dart';
import 'devnet/devnet_manager.dart';
import 'devnet/toolchain_manager.dart';
import 'devnet/contract_deployer.dart';
import 'devnet/snapshot_manager.dart';
import 'devnet_contract_smoke.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1 && !(args.length == 2 && args.first == 'generate')) {
    throw ArgumentError(
      'Expected a Devnet command and an optional generate destination',
    );
  }
  switch (args.first) {
    case 'install':
      await installTools();
    case 'build':
      await buildContracts();
    case 'generate':
      await generate(args.length == 2 ? args[1] : snapshot);
    case 'check':
      final node = await DevnetManager.start();
      try {
        stdout.writeln(
          'Verified Devnet $version, RPC $rpcVersion and $snapshot/contracts.json',
        );
      } finally {
        await node.close();
      }
    case 'start':
      final port =
          int.tryParse(
            Platform.environment['STARKNET_DEVNET_PORT'] ?? '5050',
          ) ??
          0;
      require(
        port >= 1 && port <= 65535,
        'STARKNET_DEVNET_PORT must be between 1 and 65535',
      );
      final node = await DevnetManager.start(port: port);
      final stop = Completer<void>();
      void cancel(ProcessSignal _) {
        if (!stop.isCompleted) stop.complete();
      }
      final signals = [
        ProcessSignal.sigint.watch().listen(cancel),
        if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(cancel),
      ];
      try {
        stdout.writeln('Devnet RPC ${node.rpc.endpoint} (Ctrl+C to stop)');
        await Future.any([
          stop.future,
          node.exited.then<void>(
            (code) => require(code == 0, 'Devnet exited unexpectedly'),
          ),
        ]);
      } finally {
        for (final signal in signals) {
          await signal.cancel();
        }
        await node.close();
      }
    default:
      throw ArgumentError('Unknown Devnet command');
  }
}

Future<void> generate(String destination) async {
  final scratch = await Directory.systemTemp.createTemp('devnet-dump-');
  try {
    final candidate = Snapshot(scratch.path);
    final seed = await DevnetManager.start(fresh: true);
    try {
      await deployContracts(seed.rpc, candidate);
      await candidate.capture(seed.rpc);
    } finally {
      await seed.close();
    }
    final restored = await DevnetManager.start(from: candidate);
    try {
      await verifyContracts(restored.rpc.endpoint, restored.contracts);
    } finally {
      await restored.close();
    }
    await Directory(destination).create(recursive: true);
    candidate.publishTo(Snapshot(destination));
    stdout.writeln('Updated Devnet fixture in $destination');
  } finally {
    await scratch.delete(recursive: true);
  }
}
