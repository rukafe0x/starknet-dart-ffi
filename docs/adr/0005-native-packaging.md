# ADR 0005 · Dart code assets for native distribution

**Status** Implemented for desktop Dart and the Android release consumer. Apple linkage awaits an Xcode run.

The clean Linux JIT and relocated CLI AOT consumers passed using an asset-bound Dart lookup to resolve the module path for FRB. The pinned builder reads `rust-toolchain.toml` directly from its configured crate directory. Put this file alongside the bridge manifest, and pass the pinned toolchain explicitly when invoking Cargo from the workspace root. [Validation evidence](../../validation/README.md)

Use Dart build hooks and code assets, starting with FRB's Native Assets backend. Put the full Cargo workspace, both crates and the lockfile under the package exporting the asset. Verify packaged standalone Dart and Flutter consumers. FRB's pinned generated wire expects a dynamic-library lookup. A custom code-asset-aware load path may be required. Qualify a package-owned hook or loader before committing production scaffolding if the upstream template cannot load its own artifact from clean Dart JIT and AOT consumers.

Cargokit is a viable Flutter-native alternative with platform plumbing. Requiring it alone would leave a second distribution path for pure Dart. Manual binary loading provides a diagnostic control. Audited prebuilt code assets remain a later distribution option. [Packaging analysis](../repository-structure.md) · [FRB Native Assets](https://cjycode.com/flutter_rust_bridge/manual/integrate/native-assets)
