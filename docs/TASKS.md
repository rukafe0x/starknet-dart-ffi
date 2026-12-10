# SDK tasks

Use the [approved Phase 1 plan](phase-1-plan.md) for the foundation and the [approved Phase 2B and 3B plan](phase-2b-3b-plan.md) for write submission. This shortlist tracks work by priority. The [latest handoff](HANDOFF.md) identifies the resume point.

## Open in priority order

1. **P1 · Verify normalized FRB regeneration in hosted CI.** The workflow now applies the pinned Rust formatter after FRB codegen. A Windows repeat matched all six file hashes. Done when the hosted regeneration check passes for the current candidate.
2. **P1 · Diagnose iOS device linking and qualify Apple builds.** Capture full linker diagnostics from `flutter build ios --release --no-codesign -v` with Xcode 26.5, then reproduce any fix with `flutter build ios --simulator`. Done when both builds and the workflow's ARM64 slice checks succeed, with the relevant logs linked from validation notes.
3. **P1 · Verify native ARM64 Android release and 16 KiB runtime.** Use the [Android Devnet harness](../tool/android_devnet.sh) with a suitable target and record the ABI, page size, install, and application result. Done when the Android SDK integration passes on native ARM64 and a 16 KiB runtime is verified.
4. **P1 · Close Phase 1 hosted CI.** After the fixes, verify all matrix jobs and both pinned Devnet checks. Done when a green run for the candidate commit is linked in the validation notes and remaining release gates are accounted for.

## Completed

- Qualified the native asset loader and FRB lifecycle on Windows and in an independent Linux Dart consumer.
- Built the Rust engine, typed Dart facade, CLI and Flutter examples, dependency locks, and initial CI.
- Verified the HTTP/WS vertical slice, acknowledged cancellation with a live sibling stream, bounded overflow, and Android release behavior through ARM64 translation. [Validation evidence](../validation/README.md)
- Added the saved Devnet fixture workflow and verified all four restored classes and a signed Counter increment through Dart on WSL Linux x64. [Contract fixture results](../validation/devnet-contracts.md)
- Added project-local asdf installation and verified repeatable `sncast` deployments, stable fixture hashes and addresses, and the Scarb build on WSL Linux x64. [Starknet toolchain](../validation/devnet-contracts.md)
- Added automatic project-local Devnet selection to the signed-write validation command. [Devnet test commands](../validation/devnet-contracts.md)

## Read provider follow-up

Phases 2 and 3 delivered the [read-only RPC provider](http-provider.md) at `d7a2a9f`. The [RPC compatibility matrix](http-rpc-compatibility.md) records acceptance and follow-up status.

- Obtain a hosted CI run with the normalized binding generation and expanded HTTP tests. The original hosted failure remains historical evidence until a new run verifies the fix.
- Qualify release-native artifacts for each target before packaging. The iOS linker diagnosis and native ARM64 Android runtime gates are carried over from Phase 1.
- Use a node fixture with a real L1-to-L2 message or a proof-capable node if live validation of those response types becomes available. Keep deterministic mock coverage for both.

## Phase 2B and 3B follow-up

- Local mock, signed Devnet, prebuilt consumer and release benchmark evidence for all three v3 HTTP writes is in the [validation record](../validation/phase-2b-3b.md).
- Qualify the candidate in hosted CI and repeat native distribution checks for supported targets. Preserve physical Android and Apple linkage gates. Keep omitted-ABI and invoke proof wire coverage while tracking additional signed live-node cases separately.
- Verify the dedicated four-contract Melos suite in hosted Linux CI. Its acceptance checks cover the pinned asdf installation, the Scarb build, reproducible `sncast` deployments, all four restored states, and a mined Counter increment through the public Dart SDK. [Contract fixture commands](../validation/devnet-contracts.md)
