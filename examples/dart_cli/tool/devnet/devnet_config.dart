import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

typedef Json = Map<String, dynamic>;

const version = '0.12.0';
const rpcVersion = '0.10.2';
const image =
    'docker.io/starknetfoundation/starknet-devnet-rs:0.12.0@sha256:13601e31f94b7e4d0e29007e341d90e5d32df992ae7ae4ad8835f116b55a74db';

String findRoot(Directory current) {
  var dir = current.absolute;
  while (true) {
    if (File(p.join(dir.path, 'tool', 'toolchains.json')).existsSync() &&
        File(p.join(dir.path, 'examples', 'dart_cli', 'pubspec.yaml'))
            .existsSync()) {
      return dir.path;
    }
    if (dir.parent.path == dir.path) {
      throw StateError('Run from the Starknet workspace');
    }
    dir = dir.parent;
  }
}

final root = findRoot(Directory.current);
final fixtures = p.join(root, 'validation', 'fixtures');
final cairo = p.join(fixtures, 'cairo-2.6.2');
final snapshot = p.join(fixtures, 'devnet-$version');
final tools = p.join(root, '.dart_tool', 'starknet-tools');
final asdfData = p.join(tools, 'asdf');

String pin(String directory, String tool) =>
    File(p.join(directory, '.tool-versions'))
        .readAsLinesSync()
        .map((line) => line.trim().split(RegExp(r'\s+')))
        .singleWhere((fields) => fields.first == tool)
        .last;

String installed(String tool) => p.join(
  asdfData,
  'installs',
  tool,
  pin(tool == 'scarb' ? cairo : root, tool),
  'bin',
  tool,
);

Json readJson(String path) => jsonDecode(File(path).readAsStringSync()) as Json;

void require(bool condition, String message) {
  if (!condition) throw StateError(message);
}

// Never forward raw child output. It can include signed payloads or account keys.
Future<String> runTool(
  String program,
  List<String> args, {
  String? cwd,
  Map<String, String>? environment,
  String? input,
  Duration timeout = const Duration(minutes: 3),
  String? label,
}) async {
  final name = label ?? p.basename(program);
  final Process child;
  try {
    child = await Process.start(
      program,
      args,
      workingDirectory: cwd ?? root,
      environment: environment,
    );
  } on ProcessException {
    throw StateError('Cannot launch $name. Check its installation and PATH.');
  }
  final output = child.stdout
      .transform(const Utf8Decoder(allowMalformed: true))
      .join();
  final errors = child.stderr.drain<void>();
  try {
    if (input != null) child.stdin.add(utf8.encode(input));
    await child.stdin.close();
    final status = await child.exitCode.timeout(timeout);
    require(status == 0, '$name failed with exit code $status');
    return (await output).trim();
  } on TimeoutException {
    throw StateError('$name timed out after ${timeout.inSeconds}s');
  } finally {
    await child.exitCode.timeout(
      const Duration(seconds: 1),
      onTimeout: () {
        child.kill(ProcessSignal.sigkill);
        return child.exitCode;
      },
    );
    await errors;
  }
}
