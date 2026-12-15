import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'devnet_config.dart';
import 'devnet_rpc.dart';

String digest(String file) =>
    sha256.convert(File(file).readAsBytesSync()).toString();

final artifacts = p.join(cairo, 'artifacts');
final artifactManifest = p.join(artifacts, 'manifest.json');

String verifiedSierra() {
  final dir = p.join(fixtures, 'write');
  final file = p.join(dir, 'cairo_1_test.sierra');
  require(
    digest(file) == readJson(p.join(dir, 'manifest.json'))['sha256'],
    'Sierra checksum mismatch',
  );
  return file;
}

class Snapshot {
  Snapshot(this.directory);
  final String directory;
  String get state => p.join(directory, 'state.json');
  String get manifest => p.join(directory, 'contracts.json');

  Json verify() {
    final meta = readJson(manifest);
    require(meta['stateSha256'] == digest(state), 'Snapshot checksum mismatch');
    final dump = readJson(state);
    require(
      dump['format'] == 'starknet-devnet-dump' &&
          dump['version'] == 1 &&
          dump['devnet_version'] == version &&
          meta['devnetVersion'] == version &&
          meta['rpcVersion'] == rpcVersion,
      'Expected Devnet $version and RPC $rpcVersion',
    );
    final config = dump['config'] as Json;
    require(
      config['seed'] == 42 &&
          config['total_accounts'] == 2 &&
          config['block_generation_on'] == 'transaction' &&
          config['state_archive'] == 'full' &&
          config['fork']['url'] == null,
      'Expected a local full-history Devnet fixture',
    );

    final pinned = readJson(artifactManifest);
    final contracts = meta['contracts'] as Json;
    final definitions = pinned['contracts'] as Json;
    require(
      meta['sourceCommit'] == pinned['sourceCommit'] &&
          meta['artifactsSha256'] == digest(artifactManifest) &&
          contracts.length == definitions.length &&
          contracts.keys.every(definitions.containsKey),
      'Snapshot does not match pinned artifacts',
    );

    final declared = <String, String>{};
    final deployed = <String, String>{};
    for (final entry in dump['transactions']) {
      final tx = entry['transaction'];
      require(
        tx['sender_address'] == meta['owner'],
        'Unexpected fixture sender',
      );
      if (tx['type'] == 'DECLARE') {
        declared[tx['class_hash']] = tx['compiled_class_hash'];
      }
      for (final item in entry['trace']['state_diff']['deployed_contracts']) {
        deployed[item['address']] = item['class_hash'];
      }
    }
    require(
      declared.length == contracts.length &&
          deployed.length == contracts.length,
      'Unexpected deployment count',
    );
    for (final name in contracts.keys) {
      final c = contracts[name];
      require(
        declared[c['classHash']] == c['compiledClassHash'] &&
            deployed[c['address']] == c['classHash'],
        'Snapshot contract mismatch for $name',
      );
      final def = definitions[name];
      for (final (suffix, field) in [
        ('contract_class', 'sierraSha256'),
        ('compiled_contract_class', 'casmSha256'),
      ]) {
        final file = p.join(artifacts, '${def["artifact"]}.$suffix.json');
        require(
          digest(file) == def[field],
          'Artifact checksum mismatch for $name',
        );
      }
    }
    return meta;
  }

  Future<void> capture(DevnetRpc rpc) async {
    final data = jsonEncode(await rpc.call('devnet_dump'));
    require(
      !RegExp(
        r'"(?:private_?key|secret|mnemonic|password|api_?key)":',
        caseSensitive: false,
      ).hasMatch(data),
      'Refusing to save credentials in the fixture',
    );
    for (final account in await rpc.accounts()) {
      final key = BigInt.parse(account['private_key']);
      require(
        !data.toLowerCase().contains(key.toRadixString(16)) &&
            !data.contains(key.toString()),
        'Refusing to save a fixture key',
      );
    }
    await File(state).writeAsString(data, flush: true);
    final meta = readJson(manifest)
      ..addAll({
        'devnetVersion': version,
        'stateSha256': digest(state),
        'artifactsSha256': digest(artifactManifest),
      });
    await File(manifest).writeAsString(
      '${const JsonEncoder.withIndent("  ").convert(meta)}\n',
      flush: true,
    );
    verify();
  }

  // Publish only after the candidate has been restored and smoke-tested.
  void publishTo(Snapshot target) {
    verify();
    final dir = Directory(target.directory)..createSync(recursive: true);
    final stage = dir.createTempSync('.publish-');
    try {
      final candidate = Snapshot(stage.path);
      File(state).copySync(candidate.state);
      File(manifest).copySync(candidate.manifest);
      candidate.verify();
      final old = File(target.state);
      final backup = old.existsSync()
          ? old.copySync(p.join(stage.path, 'old-state'))
          : null;
      File(candidate.state).renameSync(target.state);
      try {
        File(candidate.manifest).renameSync(target.manifest);
      } catch (_) {
        if (backup != null) {
          backup.renameSync(target.state);
        } else {
          old.deleteSync();
        }
        rethrow;
      }
    } finally {
      stage.deleteSync(recursive: true);
    }
  }
}
