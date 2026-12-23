# Getting Started

Use Flutter 3.50.2 with Dart 3.14.2 and Rust 1.100.1 for a source build. For a first local run, use Linux x64 or WSL x64 with the tools listed in the [contributor guide](how-to-contribute.md).

```bash
git clone https://github.com/rukafe0x/starknet-dart-ffi.git
cd starknet-dart-ffi
flutter pub get --enforce-lockfile
dart run melos run starknet:setup
dart run melos run test:all
```

The full suite checks formatting, static analysis, Rust and Dart tests, and Devnet integration. The integration tests start isolated Devnet 0.12.0 instances and load the checked-in fixtures.

## Read from a running Devnet

If Devnet is not already running, start it from the repository root and leave this terminal open.

```bash
dart run melos run devnet:start
```

Use the RPC URL printed by Devnet. The example below uses the default local endpoint. Enable plaintext HTTP only for local Devnet.

```dart
import 'package:starknet/starknet.dart';

Future<void> main() async {
  final provider = await RpcProvider.open(
    RpcProviderOptions(
      url: Uri.parse('http://127.0.0.1:5050/rpc'),
      allowLocalHttp: true,
      verifyRpcVersion: true,
    ),
  );

  try {
    final version = await provider.specVersion();
    print('RPC version: ${version.text}');
    print('Chain ID: ${await provider.chainId()}');
    print('Block number: ${await provider.blockNumber()}');
  } finally {
    await provider.dispose();
  }
}
```

See the [HTTP provider guide](http-provider.md) for configuration, errors, and connection lifecycle. The [Dart API](api-reference.md) lists the SDK's public libraries.

