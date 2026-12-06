# CI/CD design

[Design review](phase-1-design.md) · [Compatibility](compatibility-matrix.md) · [Testing](testing-strategy.md)

Build a new GitHub Actions workflow. The prior starknet.dart workflow was reviewed for the high-level split between lint, unit and container integration jobs. Use native Dart workspaces, readiness polling and loopback-only test network by default. [Reference workflow](https://raw.githubusercontent.com/focustree/starknet.dart/main/.github/workflows/ci.yaml)

## Required pull request workflow

| Job | Runner | Needs | Checks |
| --- | --- | --- | --- |
| `pins` | Ubuntu 24.04 | — | Validate pinned SDK manifests, root pub lock, publishable Cargo lock, Devnet image reference format, toolchain and action pin declarations. |
| `rust` | Ubuntu 24.04 | `pins` | Rustfmt, locked Clippy, locked workspace units, engine-only tests, mocked integration, feature graph and absence of FRB from engine/Devnet from SDK. |
| `dart` | Ubuntu 24.04 | `pins` | Flutter-supported workspace resolution using the committed lock, Dart formatting and analysis, Dart and Flutter unit tests, public export checks, Flutter-free standalone consumer resolution. |
| `bindings` | Ubuntu 24.04 | `pins` | Install exact generator tooling, regenerate Dart and Rust bindings, compare tracked sources. Check FRB, codegen and hooks version agreement. |
| `dependency-audit` | Ubuntu 24.04 | `pins` | Pin cargo-audit or cargo-deny tooling, audit the Cargo lock and source/licensing policy, review Dart dependency changes and published advisories, and record the advisory DB revision. |
| `linux-native` | Ubuntu 24.04 | `rust`, `dart`, `bindings` | Release bridge build, native assets, pure Dart JIT/AOT out-of-workspace smoke and cleanup. Run deterministic Devnet HTTP and WS integration, synchronous/asynchronous FRB smoke, opaque handle/error/concurrency/cancellation tests, and CLI example. |
| `android-build` | Ubuntu 24.04 | `dart`, `bindings` | Build ARM64 release APK against the Flutter example, inspect loaded native assets, ABI, ELF load alignment and APK alignment. Standard x86_64 emulator testing, when used, has separate evidence from ARM64. |
| `required` | Ubuntu 24.04 | All required jobs | Evaluate all required job results with stable job names. Run aggregation even when a dependency fails, so a skipped job cannot appear green by accident. |

## Extended workflow and Phase 1 exit

| Lane | Trigger | Runner / target | Evidence |
| --- | --- | --- | --- |
| Android ARM64 release runtime | Main branch, scheduled and milestone gate | Managed ARM64 device, an ARM64 emulator with available acceleration, or isolated device runner | Install the actual release build, call the public SDK against local Devnet, observe header/cancel/shutdown and lifecycle. Verify a 16 KiB image/device where available. Connect through controlled lab networking or `adb reverse`. |
| iOS device and simulator | Main branch, scheduled and milestone gate. Run early during task 1. | macOS 26 ARM64, Xcode 26.5 and pinned runtime | `flutter build ios --release --no-codesign` and `flutter build ios --simulator`, plus native asset inspection and simulator load smoke when available. A no-sign device build validates device linking without needing distribution credentials. |
| Desktop | Main branch or scheduled | `windows-2022` MSVC x64 and `macos-26` ARM64 | Locked Rust target builds plus Dart release/native load. Optional Flutter desktop smoke artifacts can exercise the same package where supported. |
| Extra targets | Scheduled or on demand | macOS Intel and Ubuntu 24.04 ARM64 where available | Compile, package and run a smoke test where execution is supported. Report unsupported runner/SDK combinations with a specific reason. |
| Devnet compatibility / external RPC | On demand or scheduled | Ubuntu 24.04 | Compare 0.12.0 with 0.11.0 during initial qualification and test future versions before switching baseline. External HTTPS/WSS uses separately configured endpoints and logs sanitized evidence. External availability is independent of PR checks. |
| Benchmark / release | On demand and release gate | Reference Linux and mobile hardware | Publish benchmark artifacts, source archive dry-runs, SBOM/attestation and approval-protected delivery. Validate Android and iOS build evidence and Linux/desktop jobs at the Phase 1 milestone. |

For setup, install Rust 1.100.1 with the pinned targets and components, Flutter 3.50.2 from checked and platform-specific archives, Dart 3.14.2 standalone for the consumer job, and exact FRB codegen. Verify archive versions and hashes, pin host-only adjuncts (for example libclang/ffigen and any required cargo-expand), install explicit Android SDK packages and Gradle wrapper distribution with checksum, and select Xcode via `DEVELOPER_DIR`. Log tool versions while avoiding environment dumps. JDK 21 uses an exact tested release in the toolchain manifest. Use Flutter for workspace resolution and the standalone Dart SDK for the isolated consumer fixture. Use `--locked` for Cargo and `--enforce-lockfile` for committed Dart/Flutter workspace resolution. An independent package consumer may resolve once and record its own lock for subsequent validation.

Cache downloaded Cargo registry/git artifacts, pub packages, tool archives and optionally Cargo build outputs. Include runner OS/architecture, target triple, toolchain version, generator version, lockfile and critical build flags in the keys. Check credentials are absent from cache paths. Save shared caches from trusted branches, avoid reusing untrusted compiled outputs in release and use a cold build periodically. Pin actions to reviewed full commit SHAs with a human-readable version comment. Start with `contents: read`, keep checkout credentials off for tests and use a separate gated release workflow for any publish/OIDC permissions. Use `pull_request`, avoid executing contributor code with secrets or write tokens, and keep device runs for trusted revisions where the runner may have network or hardware access. [GitHub secure use](https://docs.github.com/en/actions/reference/security/secure-use) · [Runner images](https://github.com/actions/runner-images)

## Devnet job contract

1. Use `docker.io/starknetfoundation/starknet-devnet-rs:0.12.0@sha256:<resolved-linux-amd64-digest>` with the real digest recorded before job activation. Inspect the OCI manifest and pin the appropriate platform. The registry tag and source commit are insufficient as image identity.
2. Bind the published host port to loopback, use an ephemeral port, fixed seed, fixed local chain and starting time, and demand block generation. Disable forking, external services and state dumps unless a dedicated fixture requires them. Keep `--host 0.0.0.0` scoped inside the container. Record the precise validated flags against the selected release's CLI.
3. Poll the local JSON-RPC endpoint with `starknet_specVersion`, validate status, JSON-RPC result and exact `0.10.2`. Use bounded retries with per-probe and overall deadlines. A well-formed incompatible version fails fast. Verify chain ID and initial block number before the FFI suite. Devnet documents WS at `/ws`. Supply HTTP and WS URLs to the tests as per-run values and keep the local-test cleartext exception out of production mobile settings. [Devnet CLI](https://starknet-io.github.io/starknet-devnet/docs/running/cli) · [WS endpoint](https://starknet-io.github.io/starknet-devnet/docs/api)
4. Run the deterministic block creation, header delivery, unsubscribe and close scenarios. Collect version, image digest, safe method outcomes and bounded Devnet log tails on failure. Always tear down the named container, mapped port and test files via traps and an `always()` cleanup step. Avoid leaking credential-bearing endpoints, Devnet account output or authentication headers in uploaded diagnostics.
