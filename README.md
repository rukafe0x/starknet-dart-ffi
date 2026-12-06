# Starknet SDK for Dart and Flutter

The Phase 1 workspace provides three Starknet RPC reads and a persistent new-heads subscription. A Dart CLI and a Flutter app share the public `starknet` package. Rust owns TLS, JSON-RPC, WebSocket multiplexing, subscription limits and shutdown. Each client reuses one HTTP provider and opens its WebSocket on first subscription.

## Run locally

Install Flutter 3.50.2 (Dart 3.14.2), Rust 1.100.1 and a native C/C++ toolchain. Android uses JDK 21 and NDK 28.2.13676358. The Dart-only consumer requires Dart, Rust and the native toolchain. Apple device and simulator builds require Xcode.

```sh
flutter pub get --enforce-lockfile
cargo +1.100.1 test --locked --workspace --manifest-path packages/starknet_native/rust/Cargo.toml
(cd packages/starknet && dart test)
bash validation/devnet.sh 0.12.0 bash tool/standalone.sh
```

The last command starts the pinned local Devnet image, verifies the upstream provider, exercises the standalone Dart consumer in JIT and relocated AOT, and times synchronous bridge calls and local HTTP reads. It requires Docker on Linux amd64. For an existing local Devnet, pass its RPC URL directly to `bash tool/standalone.sh`.

```dart
import 'package:starknet/starknet.dart';

Future<void> readNode(Uri http, Uri ws) async {
  final client = await StarknetClient.open(ProviderOptions(
    httpUrl: http,
    webSocketUrl: ws,
    allowLocalDevnet: true,
  ));
  try {
    print(await client.specVersion());
    print(await client.chainId());
    print(await client.blockNumber());
    final next = await client.newHeads().first;
    print(next.hash);
  } finally {
    await client.close();
  }
}
```

The default transport policy requires HTTPS and WSS. Local Devnet mode additionally accepts plaintext on loopback and the Android emulator host address. The stream starts on listen. Cancelling a subscription releases it on the server while sibling streams continue. `disconnectWebSocket()` leaves HTTP reads available. Call `close()` when the session ends.

## Examples

```sh
dart run examples/dart_cli/bin/main.dart http://127.0.0.1:5050/rpc ws://127.0.0.1:5050/ws
(cd examples/flutter_app && flutter run --release)
```

The CLI waits up to 30 seconds for a header. Use a block-producing Devnet or create a block while it is listening. The Flutter example defaults to the Android emulator's host address and allows both endpoints to be edited. On resume, it refreshes the node state and restores a subscription that was active before suspension.

For the Android release integration on a connected development device, run `bash validation/devnet.sh 0.12.0 bash tool/android_devnet.sh DEVICE_SERIAL` on the Linux Docker host with ADB and Flutter installed. It builds and launches the sample test APK and checks its completion message.

## Workspace

- `packages/starknet` contains the public Dart API and exceptions.
- `packages/starknet_native` owns native asset loading, generated FRB bindings and the Rust workspace. Its root Rust crate implements the bridge. The independent `crates/sn-engine` package contains the HTTP and WS transports.
- `validation` contains the original compatibility fixtures and their measured results.
- `tool`, `benchmarks`, and `.github/workflows` contain SDK integration checks, timing and CI.

Regenerate bindings from `packages/starknet_native` with `flutter_rust_bridge_codegen generate --no-auto-upgrade-dependency`, FRB 2.13.0 and cargo-expand 1.0.129.

[Architecture](docs/architecture.md) · [Acceptance plan](docs/phase-1-plan.md) · [Validation evidence](validation/README.md)
