import 'dart:convert';
import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_rust_bridge_hooks/flutter_rust_bridge_hooks.dart';

Future<void> main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets) return;
  final manifest = File.fromUri(
    input.packageRoot.resolve('prebuilt/manifest.json'),
  );
  if (await manifest.exists()) {
    await _addPrebuilt(input, output, manifest);
    return;
  }
  await const FlutterRustBridgeNativeAssetsBuilder(
    extraCargoBuildArgs: ['--locked'],
  ).run(input: input, output: output);
});

Future<void> _addPrebuilt(
  BuildInput input,
  BuildOutputBuilder output,
  File manifest,
) async {
  final target = input.config.code;
  final os = target.targetOS;
  final suffix = os == OS.iOS ? '-${target.iOS.targetSdk.type}' : '';
  final key = '${os.name}-${target.targetArchitecture.name}$suffix';
  final fileName = switch (os) {
    OS.windows => 'starknet_native.dll',
    OS.linux || OS.android => 'libstarknet_native.so',
    OS.macOS || OS.iOS => 'libstarknet_native.dylib',
    _ => throw UnsupportedError('Unsupported Starknet native target $key'),
  };
  if (target.sanitizer != null ||
      target.linkModePreference == LinkModePreference.static) {
    throw UnsupportedError(
      'Starknet prebuilt assets require dynamic linking without a sanitizer',
    );
  }
  final hashMap = jsonDecode(await manifest.readAsString());
  final digest = hashMap is Map<String, dynamic> ? hashMap[key] : null;
  if (digest is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(digest)) {
    throw StateError(
      'Starknet prebuilt package has no valid checksum for $key',
    );
  }
  final file = File.fromUri(
    input.packageRoot.resolve('prebuilt/$key/$fileName'),
  );
  final actual = await sha256.bind(file.openRead()).first;
  if (actual.toString() != digest) {
    throw StateError('Starknet native asset checksum mismatch for $key');
  }
  output.dependencies.addAll([manifest.uri, file.uri]);
  output.assets.code.add(
    CodeAsset(
      package: input.packageName,
      name: 'src/rust/frb_generated.io.dart',
      linkMode: DynamicLoadingBundled(),
      file: file.uri,
    ),
  );
}
