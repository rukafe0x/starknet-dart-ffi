# starknet_native

This companion package builds the Rust engine and FRB adapter through a Dart code asset. The public SDK consumes the generated handles and converts wire types into Dart models. The native build requires Rust 1.100.1 and the platform linker.

Run `cargo +1.100.1 test --manifest-path rust/Cargo.toml --locked --workspace` to exercise the Rust components. Regenerate bindings in this directory using `flutter_rust_bridge_codegen generate --no-auto-upgrade-dependency` at version 2.13.0.

[Workspace guide](../../README.md) · [Packaging decisions](../../docs/adr/0005-native-packaging.md)
