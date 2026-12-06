import 'package:flutter_rust_bridge_hooks/flutter_rust_bridge_hooks.dart';

Future<void> main(List<String> args) => build(args, (input, output) async {
  await const FlutterRustBridgeNativeAssetsBuilder(
    extraCargoBuildArgs: ['--locked'],
  ).run(input: input, output: output);
});
