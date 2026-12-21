import 'local_devnet.dart';

Future<void> main() => withDevnet((demo) async {
  final version = await demo.provider.specVersion();
  print('RPC version: ${version.text}');
  print('Chain ID: ${await demo.provider.chainId()}');
  print('Block number: ${await demo.provider.blockNumber()}');
});
