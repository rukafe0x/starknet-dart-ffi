# SDK qualification

[Transaction engine and Phase 5A gates](../docs/pre-phase-5.md) · [SDK validation](pre-phase-5.md)

These fixtures exercise the packaging, runtime and provider decisions in the [approved plan](../docs/phase-1-plan.md). They can be built independently from this directory.

- [Phase 2 and 3 read provider](phase-2-3.md)
- [Phase 2B and 3B write submission](phase-2b-3b.md)
- [Shared Devnet dump and Melos commands](devnet-contracts.md) · [WSL validation](devnet-contracts.md#verification-on-14-december-2026)

## Phase 5 accounts

19 December 2026, Phase 5C over `3bee5e4` on WSL Linux x64. `dart run melos run test:all` passed lint, 18 Rust and 82 Dart tests, including 10 isolated Devnet account cases. The HTTP-only engine passed 14 tests. Locked Clippy, Rust formatting, `test:accounts`, `test:prebuilt` and repeat FRB generation passed. The first baseline build overlapped binding generation and reported a file change. Sequential checks passed.

Devnet 0.12.0 verified the ownership acceptance digest through the deployed OpenZeppelin account. Rotation preserved MyToken balance and address, emitted both ownership events and invalidated the old key. Invalid local acceptance preserved the nonce. A mined invalid self-call reverted and consumed one nonce. A loopback proxy discarded the submission response, delayed visibility and interrupted key verification. The SDK kept the original signer until recovery and sent one write. Concurrent calls used consecutive nonces, and account disposal preserved the shared engine and provider.

18 December 2026, WSL Linux x64 over `a5fc30a`. `dart run melos run test:all` passed lint, 17 Rust and 78 Dart tests, including 3 account unit tests and 6 Devnet cases. The HTTP-only engine passed 13 tests. Rust formatting, locked Clippy with warnings denied, repeat FRB generation, `test:accounts`, `bash validation/write_devnet.sh source` and Linux `test:prebuilt` passed. Prebuilt JIT and relocated AOT exercised the OpenZeppelin constructor through the native bridge.

The account tests restored Devnet 0.12.0 separately per case. They checked local and on-chain signatures, deterministic address derivation, explicit funding and deployment, MyToken transfer, atomic transfer and Counter increment with a single nonce, Sierra declaration, and RPC 55 rejection with preserved state. An earlier concurrent Dart invocation failed in native asset compilation. Sequential unit and full runs passed. [Test commands](../docs/how-to-contribute.mdx#test-accounts)

## Phase 6 contracts

On 19 December 2026, WSL Linux x64 over `main` at `5ec94be` passed `dart run melos run test:all` with 18 Rust and 87 Dart tests. Locked Clippy, Rust formatting, the 14 HTTP-only Rust tests and repeat FRB generation also passed. The standalone Linux x64 JIT and relocated AOT checks passed with the prebuilt native asset and without Rust tools on the consumer PATH.

The Phase 6 unit tests exercise Cairo ABI encoding and decoding over FRB. They cover nested values, signed integers, precision, malformed calldata and fixed SNIP-12 hashes. The two revision vectors originate in the pinned Rust reference tests and were independently checked against cached Starknet.js 10.8.0. The normal suite uses the checked-in JSON and the Dart SDK.

Devnet 0.12.0 integration covers Counter and ERC-20 multicall, event decoding from receipts and paginated RPC results, typed signature validation, SNIP-9 v2, replay rejection, and ERC-721 declaration, UDC deployment and transfer. The [NFT artifact pair](fixtures/cairo-2.6.2/phase6/README.md) comes from a one-time build with the pinned fixture toolchain.

Run `dart run melos run test:phase6` for the focused suites. `dart run melos run test:all` already includes them.

## Dart and Rust bridge

Use Dart 3.14.2, Rust 1.100.1 and FRB 2.13.0. The bridge fixture includes the generated bindings and both dependency locks. From `bridge/`, run:

```sh
dart pub get --enforce-lockfile
dart run bin/qualify.dart
dart build cli --target=bin/qualify.dart --output=build/cli
```

Execute `build/cli/bundle/bin/qualify` (on Windows, `qualify.exe`). To test an independent consumer, run `bash validation/standalone.sh` from the repository root on Linux. It copies the distributable package sources to a fresh directory, resolves them from a separate consumer, runs JIT and moves the AOT bundle before running it.

The hook registers the native asset under the generated binding URI. A single Dart `@Native` lookup resolves a small symbol in the Rust module. That symbol returns the loaded module path for FRB's library initialization. This allows Dart to find the exact built library when launched outside the package tree. The hook helper expects a toolchain file **in the crate directory passed to the builder**, including the target triple. A future workspace layout must place that file there or configure a different builder.

The probe tests a synchronous version read, 32 concurrent results, a native timer, an opaque session, a generated stream, explicit cancellation while idle, a typed exception, repeated close and disposal. Stream cancellation is tested independently of closing the session. Regenerate in `bridge/` with `flutter_rust_bridge_codegen generate --no-auto-upgrade-dependency`. Code generation needs `cargo-expand` and rustfmt.

## Provider and Devnet

From the repository root, run:

```sh
cargo +1.100.1 test --locked --manifest-path validation/provider/Cargo.toml
bash validation/devnet.sh 0.12.0
```

The container harness expects Docker and Linux amd64. It starts a fresh Devnet 0.12.0 on a dynamically assigned loopback port, verifies RPC 0.10.2 readiness, runs the fixture and removes the container. The provider rejects external endpoints. It reuses one HTTP provider for version, chain ID and height checks, multiplexes two new-head subscriptions on one upstream WebSocket, matches emitted headers against two created blocks, and awaits both unsubscribe acknowledgements and socket shutdown. A separate loopback test drives a paused reader to the bounded Tokio queue capacity and checks the rejected message, retained sequence and close frame. The latter demonstrates the alternative transport strategy independently of upstream's internal queues.

On 14 December 2026, WSL x64 passed the Melos HTTP tests, four-contract restore, signed-write prebuilt, Rust provider, and standalone and prebuilt consumer checks on native Devnet 0.12.0. Both harness version guards rejected 0.11.0 before startup. A stubbed Docker CLI verified the image pin, follow-on command and cleanup for the Docker wrapper. WSL had no Docker daemon, so the live container run remains a hosted validation check.

## Mobile

Pass a device serial as the third argument to the Android command to install the ARM64 release APK, launch the app and check its success message in logcat. The command records the supported ABIs, page size and Flutter log. Use a development device with the sample package name `com.example.mobile_probe` available.

Run `bash validation/mobile.sh android /path/to/empty/output` with Flutter 3.50.2 and Android NDK 28.2.13676358. The resulting ARM64-only release app displays and logs the probe result. Use `bash validation/mobile.sh ios /path/to/empty/output` on a macOS host with Xcode to produce unsigned device and simulator apps.

## Execution evidence, 6 December 2026

The SHA-256 digests of the downloaded Windows x64 archives used for these runs were:

- Dart SDK 3.14.2 `8b30218b7fa0c138c86b10b2d235cf10d1cfddd78470bc28e27cea3b793c9ad5`
- Flutter SDK 3.50.2 stable `66e36808bef44e7eea605e13cb18e809ff6529d4fbda8bb330a0a1e6603775e8`
- FRB code generator 2.13.0 `58b949ac436440015fbae0372f35564e88c4b5eef119ee7b69fe80245f74d495`

| Check | Observed result |
| --- | --- |
| Windows x64, pinned Dart and Rust | Dart analysis passed. Generated FRB sync, async, stream, typed error, opaque handle and cancellation checks passed under JIT and AOT. |
| Linux x64, standalone consumer | JIT passed. The AOT bundle passed after relocation. Execution used WSL Ubuntu 22.04. The specified Ubuntu 24.04 CI lane is separate. |
| Rust provider | Locked 0.20.1 core/provider/WS dependencies compiled on Windows and Linux. No Devnet, Blockifier or Cairo compiler appeared in the inspected Windows normal/build graph. |
| Linux Devnet images | During initial qualification, the 0.12.0 and 0.11.0 linux/amd64 image filesystems passed the three RPC reads, two-subscription delivery, hash matching, unsubscribe and close. The host used Crane and rootless udocker with the exported image filesystems. |
| Bounded queue | The Windows loopback test passed for 64 retained messages and one rejected message. |
| Binding generation | Two successive runs of the pinned generator produced identical binding files. |
| Dart pull fallback | Windows and Linux JIT and AOT passed a one-at-a-time native read through a paused Dart stream iterator. The request counter stayed fixed between calls to `moveNext` and cancellation completed within two seconds. |
| Android native library | The locked release crate cross-compiled for `aarch64-linux-android`. Each ELF LOAD segment had alignment `0x4000` (16 KiB). |
| Android release app | Flutter built an ARM64-only release APK. Android zipalign passed with `-P 16`. The app cold-launched and logged the bridge success message on an x86_64 Android emulator with ARM64 translation and 4 KiB pages. Native ARM64 and a 16 KiB runtime remain unverified. The APK SHA-256 was `221b3101ce5fc59be6309bf7cc853fbb1969dbca640449d71d1791da8215fb80`. |

The Android release load cleared the packaging gate. The production engine, public Dart packages, examples and CI workflow are in the [SDK workspace](../README.md).

## Production SDK results

- The Windows and Linux Rust workspace tests passed, including a scripted peer that sent 65 headers to a stalled subscriber. The engine reported overflow, unsubscribed that stream, delivered the sibling header and closed the socket after acknowledged cancellation.
- The production bindings generated identically on two consecutive runs. Dart analysis of the public and native packages, both examples, the integration driver and benchmark passed.
- The five Linux Rust tests passed, including cancellation of a waiting HTTP request, early rejection of a declared oversized response and redaction of an RPC error message. Rust formatting, Clippy with warnings denied and the independent engine dependency check passed.
- RustSec scanned 347 locked dependencies against 1,617 advisories. It reported the unmaintained `chrono` 0.4.45 dependency in the lockfile through `serde_with`. Cargo did not include it in the inspected Linux dependency tree. The scanner could not refresh the optional crates.io index during this run. [RUSTSEC-2026-0543](https://rustsec.org/advisories/RUSTSEC-2026-0543)
- An independent Linux consumer ran against Devnet 0.12.0 with the production packages in JIT and relocated AOT. Both runs read RPC 0.10.2, the Sepolia chain ID and height, received matching headers on two streams, cancelled one, received a further header on its sibling and used HTTP after WebSocket shutdown.
- The standalone CLI example printed RPC 0.10.2, the chain ID, height 7 and the next header at height 8, then exited successfully.
- The production Android ARM64 integration APK cold-launched on the API 35 x86_64 emulator with ARM64 translation. ADB reverse connected it to Devnet on the host. The app logged success after the same public SDK reads, two streams, cancellation, HTTP reuse and shutdown checks. The APK passed `zipalign -c -P 16 4`. All four ELF load segments in the production Rust library had 16 KiB alignment. The runtime page size was 4 KiB.
- The Flutter example’s Android ARM64 release APK launched on the same emulator. Connect displayed RPC 0.10.2, Subscribe displayed a newly mined header and Stop restored the Subscribe control. After backgrounding and resuming, the app subscribed again and displayed a newly mined header. The example APK passed the 16 KiB ZIP alignment check. APK SHA-256 `c1738cf70ebfa2ae42ee93e99b3dba2bf636992f354a9b9a0ca031d3dd312ee0`.
- The Windows native-backed Dart tests passed concurrent initialization, typed errors, initial connection state and repeated session close.
- In one WSL Ubuntu 22.04 x64 AOT run with Dart 3.14.2, 30 batches of 1,000 synchronous bridge reads averaged 0.63 µs per call at the median batch and 1.05 µs at p95. Thirty sequential loopback block-number requests took 658.80 µs median and 857.60 µs p95. These measurements include competing local builds.

## Remaining release checks

- Run the Android integration on native ARM64 and verify a runtime with 16 KiB pages.
- Build the iOS device and simulator applications. The hosted macOS desktop native-backed Dart tests passed, and the iOS device build reached a Rust linker failure under Xcode 26.5.
- Obtain a green hosted CI run. The first run passed on Windows and exposed Linux binding drift and the iOS linker failure. [Hosted results](../docs/CURRENT_STATE.md#hosted-ci)

## Phase 2 and 3

The [read-only HTTP validation report](phase-2-3.md) tracks the expanded provider, hosted and local platform evidence, and performance measurements.
