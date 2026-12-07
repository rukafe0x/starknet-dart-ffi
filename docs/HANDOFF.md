# Latest development handoff

- **Checkpoint** 7 December 2026, 14:43 America/Santiago (UTC−03:00)
- **Agent** Codex
- **Objective** Implement Phases 2 and 3 as a read-only Starknet HTTP and HTTPS provider.
- **Checkout** `main` at `f915825`, tracking `origin/main`. The agent-memory documentation changes were already in the working tree. Use `git status --short` to inventory both sets of local changes.

## Implemented

- Added the reusable Rust `ReadProvider`, 25 typed RPC reads, and the Dart `RpcProvider`. Existing Phase 1 examples remain runnable. The new CLI path and Flutter screen use the HTTP API.
- Added provider configuration, bounded retries and responses, pagination, structured errors, source and checksum-validated prebuilt hooks, tests, benchmark drivers, and CI checks.
- The provider lives in `packages/starknet/lib/src/rpc/` and `packages/starknet_native/rust/crates/sn-engine/src/{provider,reads,http}.rs`. The bridge uses `packages/starknet_native/rust/src/{http_api,rpc_models}.rs` and the checked-in generated files. See [coverage](http-rpc-compatibility.md).

## Validation and resume

- Standalone Linux JIT and relocated AOT passed live Devnet 0.12.0 reads, explicit page continuation, and historical traces. The Phase 1 WebSocket smoke passed in the same runs. The Devnet proof query returned code 42 and the synthetic L1 message lookup returned code 29. Mock tests cover typed successful responses for these cases.
- The final Windows native-backed Dart suite passed nine tests. Linux Rust passed eight workspace tests and four HTTP-only tests, including TLS trust, hostname and untrusted-root checks. Rust formatting, Clippy, the dependency graph, and Dart analysis passed. The Linux CLI returned a block, transaction, receipt and events. The Android ARM64 release app passed through translation on an x86_64 emulator with 4 KiB pages.
- The staged Linux x64 package rejected an incorrect checksum and passed JIT and relocated AOT with no Cargo or rustup on the consumer PATH. The six generated bindings reproduced after Windows codegen and formatting. [Validation and performance report](../validation/phase-2-3.md)
- Run `bash tool/generate_bindings.sh` with pinned FRB and cargo-expand before comparing generated sources. Run `bash validation/devnet.sh 0.12.0 bash tool/standalone.sh` for the isolated source consumer and `bash validation/devnet.sh 0.12.0 bash tool/prebuilt_consumer.sh` for the prebuilt test with Cargo removed from the consumer's PATH.
- Hosted CI, iOS linkage, and native ARM64 Android with 16 KiB pages remain open. The existing macOS job needs full Xcode linker diagnostics before changing the native link configuration. [Prior CI results](CURRENT_STATE.md#hosted-ci)
