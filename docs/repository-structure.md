# Repository structure and native distribution

[Design review](phase-1-design.md) · [Packaging ADR](adr/0005-native-packaging.md)

Phase 1 layout. Keep the Dart workspace at the repository root and the Cargo workspace inside `starknet_native`. A pub package archive cannot include sibling repositories or crates through a parent path. Keeping both Rust crates and the lockfile under the native package gives the checkout and published package one source of truth. Use a root-level developer command or `--manifest-path packages/starknet_native/rust/Cargo.toml` for Rust operations.

```text
.
├── .github/workflows/ci.yaml
├── .gitignore
├── pubspec.yaml / pubspec.lock
├── README.md
├── tool/
│   ├── toolchains.json
│   └── ci/                         # version checks and deterministic Devnet orchestration
├── packages/
│   ├── starknet/
│   │   ├── pubspec.yaml / README.md
│   │   ├── lib/starknet.dart       # public exports
│   │   ├── lib/src/               # DTOs, public exceptions and client implementation
│   │   └── test/
│   └── starknet_native/
│       ├── pubspec.yaml / README.md
│       ├── flutter_rust_bridge.yaml
│       ├── hook/build.dart        # code asset build entry point
│       ├── lib/starknet_native.dart
│       ├── lib/src/rust/          # generated Dart FRB wire code
│       └── rust/
│           ├── Cargo.toml / Cargo.lock / rust-toolchain.toml
│           ├── crates/sn-engine/
│           │   ├── Cargo.toml
│           │   ├── src/           # lib, session, http, ws, types and errors
│           │   └── tests/
│           └── src/               # bridge API, loader symbol and generated Rust bindings
├── examples/
│   ├── dart_cli/
│   └── flutter_app/
├── validation/                    # isolated fixtures and digest-pinned Devnet harness
├── benchmarks/
└── docs/
    ├── phase-1-design.md
    ├── architecture.md
    ├── compatibility-matrix.md
    ├── repository-structure.md
    ├── phase-1-plan.md
    ├── testing-strategy.md
    ├── ci-cd-design.md
    ├── security-design.md
    └── adr/
```

Commit both workspace lockfiles, exact FRB version declarations and generated Rust/Dart binding sources. Regenerate with a pinned codegen CLI and reject drift in CI. Keep generator configuration, Dart adapter, Rust engine and bridge API, hook wrapper, test fixtures and build settings under manual review. Ignore `target`, `.dart_tool`, generated native binaries, local SDK caches, app build products, local Env files and Devnet state. Record deterministic Devnet invocation in `tool/ci` or a one-service `compose.yaml` if both CI and developers benefit. Link the upstream tagged OpenRPC schemas and commit only minimal source-attributed fixtures for tested shapes with recorded hashes. Make the project license decision before publishing.

Use four pub workspace members during development and `resolution: workspace`. Use version constraints for cross-package dependencies so workspace resolution uses local packages and independent consumers use the registry. Both SDK packages omit `sdk: flutter`. Put Flutter-specific platform manifests, lifecycle glue and dependencies in the Flutter example. The pure Dart CLI depends only on `starknet`. A root workspace containing a Flutter example may need `flutter pub get`, which is why the standalone consumer check runs from a separate directory with the actual package shape. Four members, one lockfile and a few test commands are sufficient for native pub workspaces. Consider Melos only if release orchestration or larger package graphs justify it. [Pub workspaces](https://dart.dev/tools/pub/workspaces)

`starknet_native` is internal in API intent, but distributes as a separately versioned companion package. A public pub.dev release needs an independently resolvable native package. In Phase 1 both may stay local/workspace-only. The existing Dart SDK already occupies `starknet` on pub.dev. Verify publisher rights if that name is required, or choose a distinct package name before public release. Check both names, dual package publishing order, `dart pub publish --dry-run`, content of the archive and an out-of-workspace consumer. Make package-level README/license/version files publishable and keep CI-only files and diagnostic fixtures out of archives when possible. [Existing pub.dev listing](https://pub.dev/packages/starknet)

## Packaging choice

| Option | Advantages | Cost and decision |
| --- | --- | --- |
| FRB Native Assets backend | Uses the standard Dart/Flutter build hook, FRB hook helpers and Cargo. One package-owned build definition for both consumers. | Preferred initial scaffolding in an isolated fixture. FRB 2.13.0's generated example wire receives a `DynamicLibrary` and resolves symbols by name. Its default loader probes conventional paths and process/framework libraries. Test that hook output and loader are compatible in pure Dart, from a clean unrelated working directory. [Backend guide](https://cjycode.com/flutter_rust_bridge/manual/integrate/native-assets) · [Pinned loader](https://github.com/fzyzcjy/flutter_rust_bridge/blob/v2.13.0/frb_dart/lib/src/loader/_io.dart) · [Pinned generated wire](https://github.com/fzyzcjy/flutter_rust_bridge/blob/v2.13.0/frb_example/flutter_package_native_assets/lib/src/rust/frb_generated.io.dart) |
| Dart build hook with package-owned loading | Explicit `CodeAsset` ID and build mode. Can build source or later supply audited prebuilt assets through the same package boundary. | Preferred fallback if FRB's default loader cannot consume the emitted asset. Qualify an SDK-supported code-asset-aware binding for the native symbols or a thin controlled adapter to FRB's documented external-library injection. Verify JIT, AOT, dynamic and Apple linkage plus release packaging. Keep any generator integration deterministic and checked. [Dart code assets](https://dart.dev/tools/hooks#native-code-and-data-assets) |
| Cargokit | Established integration with Flutter Gradle, Xcode and CMake projects. | Evaluate for Flutter-specific fallback only. A standalone Dart consumer would need a second build and distribution path, weakening parity and maintenance. [Cargokit](https://github.com/irondash/cargokit) |
| Manually staged shared libraries or signed prebuilt assets | Useful for diagnosis or a future smaller consumer toolchain footprint. Explicit load path is readily testable with `ExternalLibrary`. | Manual loading is a diagnostic fallback. Production prebuilt distribution needs per-target checksums, provenance, matching symbols, ABI and signing, plus a source-build story. Avoid temporary-cache probing, current-directory DLL loading and env overrides in the normal consumer path. |

The FRB 2.13.0 helper accepts a package-relative `cratePath`, `assetName` relative to `lib/` and `extraCargoBuildArgs`, and forwards them to `RustBuilder`. The implemented bridge crate and Cargo workspace share the `rust/` manifest, with the pinned toolchain in that directory. The hook uses the generated binding URI and `--locked`. Build against the enclosing workspace lock and matching target linker. Verify that toolchain selection and the declared hook inputs cover sibling crate sources, Cargo locks and toolchain configuration so the cached asset rebuilds when any changes. Support both static and dynamic Rust library artifacts as required by the backend, with Apple linkage and iOS framework embedding verified on the resulting application. Preserve native symbols used by FRB during stripping. Source builds require the pinned Rust toolchain and the target linker at consumer build time. Provision toolchains before the hook runs. Validate the archive layout after packing and test first use from a clean Dart-only consumer. [Tagged builder source](https://github.com/fzyzcjy/flutter_rust_bridge/blob/v2.13.0/frb_hooks/lib/src/native_assets_builder.dart)

In the pure Dart fixture, invoke `dart run bin/demo.dart` for JIT and `dart build cli --target=bin/demo.dart` for the AOT distribution bundle. Move the AOT bundle outside the build tree before executing it. Dart's `compile exe` command skips build hooks. [Dart CLI build](https://dart.dev/tools/dart-build) · [Dart compile restrictions](https://dart.dev/tools/dart-compile)
