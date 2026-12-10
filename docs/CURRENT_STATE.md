# Current project state

Snapshot reviewed on 7 December 2026 against `main` at `d7a2a9f`. Phase 1 and the Phase 2/3 HTTP read provider are committed. Platform validation and a green hosted matrix remain open.

## Implemented

- The Rust engine, generated native bridge, public Dart API, CLI, and Flutter app are in the workspace. The SDK supports typed RPC version, chain ID, block number, new headers, connection states, cancellation, and explicit shutdown.
- Local evidence records passing standalone Linux JIT and relocated AOT against Devnet 0.12.0, Windows native-backed Dart tests, and a production Android ARM64 release tested through ARM64 translation on x86_64 with a 4 KiB runtime. APK and native-library alignment evidence is available. [Validation notes](../validation/README.md)

## Hosted CI

The [first Phase 1 SDK run](https://github.com/rukafe0x/starknet-dart-ffi/actions/runs/47706655368) completed with an overall failure on the baseline commit.

- Windows passed its full job. [Windows job](https://github.com/rukafe0x/starknet-dart-ffi/actions/runs/47706655368/job/146262622968)
- Ubuntu passed its preceding Rust and Dart checks and stopped after regeneration changed two import-order lines in `frb_generated.rs`. The hosted Devnet and Android steps did not run. [Ubuntu job](https://github.com/rukafe0x/starknet-dart-ffi/actions/runs/47706655368/job/146262622606)
- macOS passed desktop Rust and Dart checks. The iOS device build failed at the Rust native link step under Xcode 26.5. The visible log provides a generic linker failure. The underlying diagnostic and simulator outcome remain unverified. [macOS job](https://github.com/rukafe0x/starknet-dart-ffi/actions/runs/47706655368/job/146262622955)

The review found no push, pull request or workflow-dispatch runs for `d7a2a9f` in the repository connector. Native ARM64 Android runtime and 16 KiB page-size validation are still outstanding. The prior RustSec audit reported a maintenance advisory for `chrono` in the lockfile, documented with its scope in the validation notes. See the [prioritized tasks](TASKS.md) and [latest handoff](HANDOFF.md).

## Phase 2 and 3 read provider

The HTTP-only Dart `RpcProvider` and Rust `ReadProvider` implement the 25 targeted reads. The Phase 1 API remains available. Standalone Linux JIT and relocated AOT passed against Devnet for the supported node behavior, including typed blocks and transactions, contract calls, event pagination, and historical traces. Devnet returned RPC code 42 for storage proofs and code 29 for the synthetic L1 hash. See the [provider reference](http-provider.md) and [method-by-method coverage](http-rpc-compatibility.md).

Linux x64 prebuilt packaging and the translated Android ARM64 release passed locally. Hosted CI, Apple native linking, and native ARM64 Android with a 16 KiB runtime remain open. [Validation report](../validation/phase-2-3.md)

## Phase 2B and 3B write provider

Invoke, declare, and deploy-account submission are implemented. The three v3 methods share the HTTP provider and use a dedicated single-send path. Windows native-backed Dart and Rust tests passed, including pooled send counting and FRB transfer of large classes. The Linux x64 relocated prebuilt consumer passed all three independently signed submissions, read regressions, and checksum validation without Rust build tools. The signed-write harness can use the project-local Devnet installed by Melos. [Write API](http-provider.md#prepared-transaction-submission) · [Validation](../validation/phase-2b-3b.md)

Omitted ABI is verified in conformance fixtures. The signed Devnet declaration used a supplied ABI. Live invoke proof acceptance and post-quantum account workflows remain future qualification. Hosted CI and inherited platform release gates are still open.

The Android ARM64 release example with the local invoke flow built and passed ZIP and ELF 16 KiB alignment. Native runtime testing on a suitable device remains open.

## Reusable Devnet contract state

Melos installs a project-local asdf toolchain and uses `sncast` to deploy four pinned Cairo 2.6.2 fixtures. Setup saves an importable state file and an address manifest in the ignored `.dart_tool/devnet/contracts/` directory. Installation, the Scarb build, the deployments, the restores, and the signed Dart Counter test passed on WSL Linux x64 with Devnet 0.12.0. The Linux workflow includes the same sequence. Hosted verification is pending. [Setup and coverage](../validation/devnet-contracts.md)
