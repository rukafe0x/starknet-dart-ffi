# Quickstart

Use Flutter 3.50.2 with Dart 3.14.2 and Rust 1.100.1 for a source build. For a first local run, use Linux x64 or WSL x64 with the tools listed in the [contributor guide](how-to-contribute.md).

```bash
git clone https://github.com/rukafe0x/starknet-dart-ffi.git
cd starknet-dart-ffi
flutter pub get --enforce-lockfile
dart run melos run starknet:setup
dart run melos run test:all
```

The full suite checks formatting, static analysis, Rust and Dart tests, and Devnet integration. The integration tests start isolated Devnet 0.12.0 instances and load the checked-in fixtures. For a focused run of the contract, typed-data, and outside-execution tests, use `dart run melos run test:phase6`.

## Read from a running Devnet

Open a provider with the RPC URL of your local node. Enable plaintext HTTP only for local Devnet.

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
    print(await provider.chainId());
    print(await provider.blockNumber());
  } finally {
    await provider.dispose();
  }
}
```

See the [HTTP provider guide](http-provider.md) for configuration, errors, and connection lifecycle.

