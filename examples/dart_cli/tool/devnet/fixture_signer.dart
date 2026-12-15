import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'devnet_config.dart';
import 'devnet_rpc.dart';
import 'snapshot_manager.dart';

class FixtureSigner {
  FixtureSigner._(this.directory);
  final String directory;

  // Only dependencies and public scripts are cached. Publish a complete
  // installation by rename so two IDE test processes can race safely.
  static Future<FixtureSigner> prepare() async {
    final node = await runTool('node', ['--version']);
    require(
      int.parse(node.substring(1).split('.').first) >= 22,
      'Node.js 22 or newer is required',
    );
    final js = p.join(root, 'validation', 'write-fixtures');
    final files = [
      for (final name in [
        'package.json',
        'package-lock.json',
        'sign.mjs',
        'signer.mjs',
      ])
        File(p.join(js, name)),
      File(p.join(fixtures, 'contract_fixture.mjs')),
      File(p.join(fixtures, 'write', 'manifest.json')),
    ];
    final key = sha256.convert(
      utf8.encode(
        [
          node,
          Platform.operatingSystem,
          ...files.map((f) => digest(f.path)),
        ].join(':'),
      ),
    );
    final parent = Directory(p.join(root, '.dart_tool', 'devnet', 'js'))
      ..createSync(recursive: true);
    final cache = Directory(p.join(parent.path, key.toString()));
    bool ready() =>
        File(p.join(cache.path, 'node_modules', 'starknet', 'package.json'))
            .existsSync();
    if (!ready()) {
      final stage = parent.createTempSync('install-');
      try {
        for (final file in files) {
          file.copySync(p.join(stage.path, p.basename(file.path)));
        }
        const args = [
          'ci',
          '--prefer-offline',
          '--ignore-scripts',
          '--no-audit',
          '--no-fund',
        ];
        if (Platform.isWindows) {
          final exe = await runTool('node', ['-p', 'process.execPath']);
          final cli = p.join(
            p.dirname(exe),
            'node_modules',
            'npm',
            'bin',
            'npm-cli.js',
          );
          await runTool(
            'node',
            [cli, ...args],
            cwd: stage.path,
            label: 'npm ci',
          );
        } else {
          await runTool('npm', args, cwd: stage.path, label: 'npm ci');
        }
        try {
          stage.renameSync(cache.path);
        } on FileSystemException {
          if (!ready()) rethrow;
        }
      } finally {
        if (stage.existsSync()) stage.deleteSync(recursive: true);
      }
    }
    return FixtureSigner._(cache.path);
  }

  Future<Json> sign(DevnetRpc rpc, Json manifest, {bool writes = false}) async {
    final accounts = await rpc.accounts();
    final owner = hex(accounts.first['address']);
    require(owner == manifest['owner'], 'Fixture owner mismatch');
    final chainId = hex(await rpc.call('starknet_chainId'));
    Future<String> nonce(Json a) async => hex(
      await rpc.call('starknet_getNonce', {
        'block_id': 'latest',
        'contract_address': a['address'],
      }),
    );
    final initialNonce = await nonce(accounts.first);
    final counter = manifest['contracts']['counter'] as Json;
    final input = {
      'sender': accounts.first,
      'chainId': chainId,
      'counter': counter['address'],
      'nonce': initialNonce,
      if (writes) ...{
        'artifact': readJson(verifiedSierra()),
        'declarer': accounts.last,
        'declareNonce': await nonce(accounts.last),
        'accountClass': hex(
          await rpc.call('starknet_getClassHashAt', {
            'block_id': 'latest',
            'contract_address': owner,
          }),
        ),
      },
    };
    final output = await runTool(
      'node',
      ['sign.mjs'],
      cwd: directory,
      input: jsonEncode(input),
      label: 'Starknet.js signer',
    );
    final signed = jsonDecode(output) as Json;
    return {
      ...signed,
      'chainId': chainId,
      'owner': owner,
      'initialNonce': initialNonce,
      'counter': {...counter, 'storageKey': signed['storageKey']},
    };
  }

  Future<void> deploy(DevnetRpc rpc, Snapshot target) async {
    await runTool(
      'node',
      [
        'contract_fixture.mjs',
        'seed',
        rpc.endpoint.toString(),
        artifacts,
        target.manifest,
      ],
      cwd: directory,
      label: 'Starknet.js fixture deployment',
      timeout: const Duration(minutes: 5),
    );
  }
}
