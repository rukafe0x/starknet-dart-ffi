# Starknet SDK for Dart and Flutter

> [!WARNING]
> **Experimental SDK. For development and testing only.**
>
> This project has functional tests. It has yet to undergo dedicated security testing or an independent security audit, and it is uncertified for production use. **Use it at your own risk.**
>
> Use disposable test keys and test funds on local Devnet. Keep production private keys, real funds, and production workloads out of this SDK. The native signer is intended for development only. See the [security design and known limitations](docs/security-design.md).

[Transaction engine and Phase 5A gates](docs/pre-phase-5.md) · [SDK validation](validation/pre-phase-5.md)

The Starknet SDK provides typed JSON-RPC over HTTP and HTTPS through Rust. The SDK can also prepare, sign and track v3 transactions with caller-supplied account encoding. The native signer is for development only. The Dart CLI and Flutter app use the same `RpcProvider` API for reads and can submit externally prepared v3 invoke, declare, and deploy-account transactions. [HTTP provider reference](docs/http-provider.md) · [RPC coverage and validation](docs/http-rpc-compatibility.md)

🧑‍💻 [How to contribute](docs/how-to-contribute.mdx)

📚 [Documentation site](https://rukafe0x.github.io/starknet-dart-ffi/) · [Preview and publish the site](docs/publish-documentation.md)

## License

The SDK is released under the [MIT License](LICENSE). Third-party fixtures retain their respective license notices.

## Run locally

Install Flutter 3.50.2 (Dart 3.14.2), Rust 1.100.1 and a native C/C++ toolchain. Android uses JDK 21 and NDK 28.2.13676358. The Dart-only consumer requires Dart, Rust and the native toolchain. Apple device and simulator builds require Xcode.

```sh
flutter pub get --enforce-lockfile
cargo +1.100.1 test --locked --workspace --manifest-path packages/starknet_native/rust/Cargo.toml
(cd packages/starknet && dart test)
bash validation/devnet.sh 0.12.0 bash tool/standalone.sh
```

The last command starts the pinned local Devnet image, verifies the upstream provider, exercises the standalone Dart consumer in JIT and relocated AOT, and times synchronous bridge calls and local HTTP reads. It requires Docker on Linux amd64. For an existing local Devnet, pass its RPC URL directly to `bash tool/standalone.sh`.

With [the test prerequisites](validation/devnet-contracts.md#set-up-and-run), run the HTTP RPC tests from the repo root. Setup installs Devnet and Scarb via asdf on Linux x64 or WSL x64. On other platforms it checks for a compatible Devnet binary or Docker.

```bash
dart run melos run starknet:setup
dart run melos run test
```

`test` runs `test:unit`, `test:read`, and `test:write`. Each live suite starts and cleans up its own local Devnet. You can also [run one test directly in your IDE](docs/how-to-contribute.mdx#run-one-test-in-your-ide). Run `dart run melos run test:infrastructure` separately for snapshot and lifecycle checks. `test:unit` uses mock HTTP peers and runs independently without Devnet. [HTTP test commands and coverage](validation/devnet-contracts.md#run-the-http-json-rpc-tests)

```dart
import 'package:starknet/starknet.dart';

Future<void> readNode(Uri http) async {
  final client = await RpcProvider.open(RpcProviderOptions(
    url: http,
    allowLocalHttp: true,
  ));
  try {
    print(await client.specVersion());
    print(await client.chainId());
    print(await client.blockNumber());
    final block = await client.blockHashAndNumber();
    print(block.blockHash);
  } finally {
    await client.dispose();
  }
}
```

The HTTP provider defaults to HTTPS. Local Devnet mode also accepts plaintext on loopback and the Android emulator host address. The Phase 1 client and its WebSocket lifecycle remain available through the existing `StarknetClient` API.

## Examples

```sh
dart run examples/dart_cli/bin/main.dart http://127.0.0.1:5050/rpc
(cd examples/flutter_app && flutter run --release)
```

The CLI reads the latest block, looks up its first transaction when available, and requests an event page. To demonstrate storage and read-only calls, append a contract address, storage key, entry-point selector, and optionally comma-separated calldata. The Flutter example defaults to the Android emulator's host address and offers typed block, transaction, and contract reads. The Phase 1 Flutter example is available with `flutter run --release --target lib/phase1_main.dart`.

To submit a prepared signed transaction to local Devnet, pass its v3 transaction object as a JSON file.

```bash
cd examples/dart_cli
dart run bin/main.dart --submit prepared.json http://127.0.0.1:5050/rpc
dart run bin/main.dart --inspect TRANSACTION_HASH http://127.0.0.1:5050/rpc
```

To try the Flutter invoke flow, run from `examples/flutter_app` with `flutter run --dart-define=STARKNET_LOCAL_WRITES=true`. Connect to local Devnet, paste an externally prepared invoke object, and explicitly submit it. Both examples distinguish an unknown outcome from a rejection. [Write API and outcomes](docs/http-provider.md#prepared-transaction-submission)

On Linux x64 or WSL x64, run `bash validation/write_devnet.sh prebuilt` to test independently signed v3 fixtures through a relocated prebuilt Dart consumer. The harness starts Devnet 0.12.0 using `STARKNET_DEVNET_BIN` when set, the project-local binary from `starknet:setup` when installed, or the digest-pinned Docker image.

For manual examples, `dart run melos run devnet:start` loads Counter, hello, MyToken and the L2 receiver from the same dump as the live suites. See the [contract addresses and selectors](validation/fixtures/devnet-0.12.0/contracts.json) and [setup and regeneration guide](validation/devnet-contracts.md).

For the Android release integration on a connected development device, run `bash validation/devnet.sh 0.12.0 bash tool/android_devnet.sh DEVICE_SERIAL` on the Linux Docker host with ADB and Flutter installed. It builds and launches the sample test APK and checks its completion message.

## Workspace

- `packages/starknet` contains the public Dart API and exceptions.
- `packages/starknet_native` owns native asset loading, generated FRB bindings and the Rust workspace. Its root Rust crate implements the bridge. The independent `crates/sn-engine` package contains the HTTP and WS transports.
- `validation` contains the original compatibility fixtures and their measured results.
- `tool` and `.github/workflows` contain SDK integration checks and CI.

Regenerate bindings with `bash tool/generate_bindings.sh`, FRB 2.13.0 and cargo-expand 1.0.129. The script formats generated Rust with the pinned workspace formatter to make the result comparable with CI.

[Architecture](docs/architecture.md) · [Acceptance plan](docs/phase-1-plan.md) · [Validation evidence](validation/README.md)

For shared development across coding agents, start with [AGENTS.md](AGENTS.md) and the [latest handoff](docs/HANDOFF.md).
