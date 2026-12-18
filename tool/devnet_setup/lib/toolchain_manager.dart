import 'dart:io';

import 'package:path/path.dart' as p;

import 'devnet_config.dart';

const _plugins = {
  'scarb': (
    'https://github.com/software-mansion/asdf-scarb.git',
    '8130c10ce4a0d79c55b74dfd3999e7b51e938e78',
  ),
  'starknet-devnet': (
    'https://github.com/ptisserand/asdf-starknet-devnet.git',
    '716357a8c438946d462c2fc05fd0538a572c5e1f',
  ),
};

Future<String?> nativeBinary() async {
  final override = Platform.environment['STARKNET_DEVNET_BIN'];
  final local = installed('starknet-devnet');
  final explicit = override != null && override.isNotEmpty;
  final binary = explicit
      ? override
      : File(local).existsSync()
      ? local
      : 'starknet-devnet';
  String result;
  try {
    result = await runTool(binary, [
      '--version',
    ], timeout: const Duration(seconds: 10));
  } on StateError {
    if (explicit || binary == local) rethrow;
    return null;
  }
  require(
    result == 'starknet-devnet $version',
    'Expected Starknet Devnet $version. Check STARKNET_DEVNET_BIN.',
  );
  return binary;
}

Future<void> verifyDocker() async {
  try {
    await runTool('docker', [
      'info',
      '--format',
      '{{.ServerVersion}}',
    ], timeout: const Duration(seconds: 15));
  } on StateError {
    throw StateError(
      'Run melos starknet:setup on Linux x64, set STARKNET_DEVNET_BIN to Devnet $version or start Docker.',
    );
  }
}

Future<void> installTools() async {
  if (!Platform.isLinux || (await runTool('uname', ['-m'])) != 'x86_64') {
    if (await nativeBinary() == null) await verifyDocker();
    stdout.writeln(
      'Devnet backend available. Install Scarb ${pin(cairo, "scarb")} separately to rebuild contracts.',
    );
    return;
  }
  await Directory(asdfData).create(recursive: true);
  Future<String> asdf(List<String> args) => runTool(
    'asdf',
    args,
    environment: {'ASDF_DATA_DIR': asdfData},
    timeout: const Duration(minutes: 10),
    label: 'asdf ${args.first}',
  );
  final match = RegExp(r'asdf version v?(\d+)\.(\d+)')
      .firstMatch(await asdf(['--version']));
  require(
    match != null && (int.parse(match[1]!) > 0 || int.parse(match[2]!) >= 16),
    'Install asdf 0.16 or newer.',
  );
  final lock = await File(p.join(tools, 'install.lock'))
      .open(mode: FileMode.append);
  try {
    await lock.lock(FileLock.blockingExclusive);
    for (final entry in _plugins.entries) {
      final name = entry.key;
      final (url, revision) = entry.value;
      final plugin = p.join(asdfData, 'plugins', name);
      if (!Directory(plugin).existsSync()) {
        await asdf(['plugin', 'add', name, url]);
      }
      Future<String> git(List<String> args) =>
          runTool('git', ['-C', plugin, ...args], label: 'git $name');
      if (await git(['rev-parse', 'HEAD']) != revision) {
        await git(['fetch', '--quiet', url, revision]);
        await git(['checkout', '--quiet', '--detach', revision]);
      }
      final v = pin(name == 'scarb' ? cairo : root, name);
      if (!File(installed(name)).existsSync()) {
        stdout.writeln('Installing $name $v');
        await asdf(['install', name, v]);
      }
      final actual = await runTool(installed(name), ['--version']);
      require(
        actual.split(' ').take(2).join(' ') == '$name $v',
        'Expected $name $v',
      );
      stdout.writeln(actual);
    }
  } finally {
    await lock.close();
  }
}

Future<void> buildContracts() async {
  final local = installed('scarb');
  final binary = File(local).existsSync() ? local : 'scarb';
  final v = pin(cairo, 'scarb');
  require(
    (await runTool(binary, ['--version'], cwd: cairo)).startsWith('scarb $v '),
    'Expected Scarb $v',
  );
  stdout.writeln(
    await runTool(
      binary,
      ['build'],
      cwd: cairo,
      timeout: const Duration(minutes: 10),
    ),
  );
}
