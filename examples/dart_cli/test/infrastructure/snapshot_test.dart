import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../../tool/devnet/devnet_config.dart';
import '../../tool/devnet/snapshot_manager.dart';

void main() {
  late Snapshot copy;
  late Json meta;
  void save() => File(copy.manifest).writeAsStringSync(jsonEncode(meta));

  setUp(() {
    final dir = Directory.systemTemp.createTempSync('snapshot-test-');
    addTearDown(() => dir.deleteSync(recursive: true));
    copy = Snapshot(dir.path);
    final original = Snapshot(snapshot);
    File(original.state).copySync(copy.state);
    File(original.manifest).copySync(copy.manifest);
    meta = readJson(copy.manifest);
  });

  Matcher failure(String text) => throwsA(
    isA<StateError>().having((e) => e.message, 'reason', contains(text)),
  );

  test('restore the pinned four-contract manifest and auxiliary Sierra', () {
    expect(
      (copy.verify()['contracts'] as Json).keys,
      unorderedEquals(['counter', 'hello', 'myToken', 'l2Receiver']),
    );
    expect(verifiedSierra(), endsWith('cairo_1_test.sierra'));
  });

  test('detect byte corruption', () {
    File(copy.state).writeAsStringSync(' ', mode: FileMode.append);
    expect(copy.verify, failure('checksum mismatch'));
  });

  test('require full history even with a valid checksum', () {
    final dump = readJson(copy.state);
    dump['config']['state_archive'] = 'none';
    File(copy.state).writeAsStringSync(jsonEncode(dump));
    meta['stateSha256'] = digest(copy.state);
    save();
    expect(copy.verify, failure('full-history'));
  });

  test('reject incompatible Devnet versions', () {
    meta['devnetVersion'] = 'unknown';
    save();
    expect(copy.verify, failure('Expected Devnet'));
  });

  test('reject the wrong Counter address', () {
    meta['contracts']['counter']['address'] = '0x0';
    save();
    expect(copy.verify, failure('mismatch for counter'));
  });
}
