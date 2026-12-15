import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'devnet_config.dart';
import 'devnet_rpc.dart';
import 'snapshot_manager.dart';
import 'toolchain_manager.dart';

class DevnetManager {
  DevnetManager._(this._worker);
  final Process _worker;
  late final DevnetRpc rpc;
  late final Json contracts;
  Future<void>? _closing;
  Future<int> get exited => _worker.exitCode;

  static Future<DevnetManager> start({
    Snapshot? from,
    bool fresh = false,
    int port = 0,
  }) async {
    require(port >= 0 && port <= 65535, 'Invalid Devnet port');
    final dump = from ?? Snapshot(snapshot);
    final meta = fresh ? <String, dynamic>{} : dump.verify();
    final binary = await nativeBinary();
    if (binary == null) await verifyDocker();
    final worker = await Process.start(Platform.resolvedExecutable, [
      p.join(
        root,
        'examples',
        'dart_cli',
        'tool',
        'devnet',
        'devnet_worker.dart',
      ),
      binary ?? 'docker',
      '$port',
      fresh ? '' : dump.state,
    ], workingDirectory: root);
    final node = DevnetManager._(worker)..contracts = meta;
    unawaited(worker.stderr.drain<void>());
    try {
      final address = await worker.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .firstWhere(
            (_) => true,
            orElse: () => throw StateError(
              'Devnet exited during startup. Check the binary, Docker, dump and port $port.',
            ),
          )
          .timeout(
            Duration(seconds: binary == null ? 190 : 60),
            onTimeout: () => throw StateError('Devnet failed to bind in time.'),
          );
      final assigned = int.parse(address);
      require(port == 0 || assigned == port, 'Devnet bound the wrong port');
      node.rpc = DevnetRpc(assigned);
      await node._ready();
      return node;
    } catch (_) {
      await node.close();
      rethrow;
    }
  }

  Future<void> _ready() async {
    final clock = Stopwatch()..start();
    while (clock.elapsed < const Duration(seconds: 60)) {
      try {
        final actual = await rpc.call('starknet_specVersion');
        require(actual == rpcVersion, 'Expected Devnet RPC $rpcVersion');
        return;
      } on SocketException {
        await Future.any([
          Future<void>.delayed(const Duration(milliseconds: 200)),
          exited.then<void>(
            (_) => throw StateError('Devnet exited during startup'),
          ),
        ]);
      }
    }
    throw StateError('Devnet readiness timed out');
  }

  Future<void> close() => _closing ??= _stop();
  Future<void> _stop() async {
    try {
      await _worker.stdin.close();
    } on IOException {
      /* Already exited. */
    }
    await exited.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        _worker.kill();
        throw StateError('Devnet cleanup timed out');
      },
    );
  }
}
