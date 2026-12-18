# Project context

This project is a greenfield Rust-powered Starknet SDK for Dart and Flutter. Phase 1 establishes typed JSON-RPC and persistent new-block notifications across Dart and Rust. Phases 2 through 3B extend the workspace with [typed HTTP RPC reads and submission](http-provider.md). The [transaction engine](pre-phase-5.md) prepares and signs v3 transactions and supports external signers. Generic accounts and post-quantum integration remain future work. The project is independent of the existing Starknet Dart SDK.

## Code map

- [Public Dart API](../packages/starknet/lib/starknet.dart) defines the public client, data models, exceptions, futures, and streams. [Client methods](../packages/starknet/lib/src/client.dart) translate native results into those types.
- [Native loader](../packages/starknet_native/lib/starknet_native.dart) resolves the Dart code asset and initializes FRB. The [Rust bridge](../packages/starknet_native/rust/src/api.rs) maps engine results to wire types. The generated Dart and Rust bindings ship with the native package.
- [Dart RPC provider](../packages/starknet/lib/src/rpc/provider.dart) exposes reads, submissions and disposal. Its [Rust bridge entry point](../packages/starknet_native/rust/src/http_api.rs) forwards them to the [reusable HTTP provider](../packages/starknet_native/rust/crates/sn-engine/src/provider.rs) and its [submission operations](../packages/starknet_native/rust/crates/sn-engine/src/submissions.rs).
- [Rust engine](../packages/starknet_native/rust/crates/sn-engine/src/lib.rs) owns the reusable HTTP provider, socket lifecycle, network policy, and cancellation. The independent crate lives inside the native package's Cargo workspace so the source asset can build from a standalone package.
- [CLI](../examples/dart_cli/bin/main.dart) and [Flutter app](../examples/flutter_app/lib/main.dart) consume the same public SDK. [Validation notes](../validation/README.md) distinguish isolated fixture runs from production SDK runs.

A typical call follows `StarknetClient.specVersion()` through the Dart session handle and generated FFI to `NativeSession::spec_version()` in the bridge, then to the reusable Rust HTTP provider. The [architecture specification](architecture.md) details ownership and lifecycle.

## Versions and workflow

The CLI example owns [Devnet tooling](../examples/dart_cli/tool/devnet.dart) and [integration fixtures](../examples/dart_cli/test/support). Live tests start isolated nodes from Dart. See [contributor commands](how-to-contribute.mdx) and the [shared dump decision](adr/0011-devnet-dump.md).

The qualified baseline is Flutter 3.50.2 with Dart 3.14.2, Rust 1.100.1 with edition 2024, FRB 2.13.0, Software Mansion client crates 0.20.1, and Devnet 0.12.0 with JSON-RPC 0.10.2. Use [toolchains.json](../tool/toolchains.json), the [Cargo workspace](../packages/starknet_native/rust/Cargo.toml), and the committed Cargo and pub lockfiles when resolving exact versions. [The workspace guide](../README.md) lists build and test commands. [Compatibility details](compatibility-matrix.md) describe platform assumptions.

For releases, keep network and native resource ownership in Rust, preserve portable native asset loading, and keep the engine's normal/build dependency graph free of FRB and node dependencies. Release checks and current blockers are tracked in [tasks](TASKS.md).

Devnet fixtures use SDK declarations and UDC invokes. Read, write, contract and packaging suites consume fixed signature fixtures. See the [reference vector maintenance guide](how-to-contribute.mdx#maintain-transaction-reference-vectors).
