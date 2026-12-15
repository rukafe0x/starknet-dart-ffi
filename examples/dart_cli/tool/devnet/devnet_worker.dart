// Own the node in a separate VM so an IDE stop (parent pipe EOF) also cleans up.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'devnet_config.dart';

Future<void> main(List<String> args) async {
  final [backend, port, state] = args;
  final done = Completer<void>();
  void stop([Object? _]) {
    if (!done.isCompleted) done.complete();
  }

  final input = stdin.listen((_) {}, onDone: stop, onError: stop);
  final signals = [
    ProcessSignal.sigint.watch().listen(stop),
    if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(stop),
  ];
  final launch = state.isEmpty
      ? [
          '--seed',
          '42',
          '--accounts',
          '2',
          '--block-generation-on',
          'transaction',
          '--state-archive-capacity',
          'full',
        ]
      : ['--load-path', backend == 'docker' ? '/fixture-state.json' : state];
  try {
    if (backend == 'docker') {
      final name =
          'starknet-test-$pid-${DateTime.now().microsecondsSinceEpoch}';
      try {
        await runTool('docker', [
          'run',
          '--rm',
          '--detach',
          '--name',
          name,
          '--platform',
          'linux/amd64',
          '--publish',
          '127.0.0.1:${port == "0" ? "" : port}:5050',
          if (state.isNotEmpty) ...[
            '--mount',
            'type=bind,source=$state,target=/fixture-state.json,readonly',
          ],
          image,
          '--host',
          '0.0.0.0',
          '--port',
          '5050',
          ...launch,
        ]);
        final address = await runTool('docker', ['port', name, '5050/tcp']);
        require(address.startsWith('127.0.0.1:'), 'Invalid Docker binding');
        stdout.writeln(int.parse(address.split(':').last));
        await done.future;
      } finally {
        await runTool('docker', [
          'rm',
          '--force',
          name,
        ], timeout: const Duration(seconds: 10));
      }
    } else {
      // A developer's shell may set dump/fork defaults. Never inherit them.
      final environment = {
        for (final k in [
          'PATH',
          'HOME',
          'SYSTEMROOT',
          'TEMP',
          'TMP',
          'TMPDIR',
          'USERPROFILE',
          'LD_LIBRARY_PATH',
          'DYLD_LIBRARY_PATH',
        ])
          if (Platform.environment[k] != null) k: Platform.environment[k]!,
        'RUST_LOG': 'info',
      };
      final node = await Process.start(
        backend,
        ['--host', '127.0.0.1', '--port', port, ...launch],
        includeParentEnvironment: false,
        environment: environment,
      );
      final listening = RegExp(
        r'Starknet Devnet listening on 127\.0\.0\.1:(\d+)',
      );
      void drain(Stream<List<int>> stream) {
        stream
            .transform(const Utf8Decoder(allowMalformed: true))
            .transform(const LineSplitter())
            .listen((line) {
              final match = listening.firstMatch(
                line.replaceAll(RegExp(r'\x1B\[[0-9;]*m'), ''),
              );
              if (match != null) stdout.writeln(match[1]);
            });
      }

      drain(node.stdout);
      drain(node.stderr);
      final exited = await Future.any([
        node.exitCode,
        done.future.then<int?>((_) => null),
      ]);
      if (exited == null) {
        node.kill();
        await node.exitCode.timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            node.kill(ProcessSignal.sigkill);
            return node.exitCode;
          },
        );
      } else {
        exitCode = 1;
      }
    }
  } finally {
    await input.cancel();
    for (final signal in signals) {
      await signal.cancel();
    }
  }
}
