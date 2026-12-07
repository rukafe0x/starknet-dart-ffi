# SDK tasks

Use the [approved Phase 1 plan](phase-1-plan.md) for scope and acceptance criteria. This shortlist tracks implementation and validation work by priority. The [latest handoff](HANDOFF.md) identifies the resume point.

## Open in priority order

1. **P1 · Verify normalized FRB regeneration in hosted CI.** The workflow now applies the pinned Rust formatter after FRB codegen. A Windows repeat matched all six file hashes. Done when the hosted regeneration check passes for the current candidate.
2. **P1 · Diagnose iOS device linking and qualify Apple builds.** Capture full linker diagnostics from `flutter build ios --release --no-codesign -v` with Xcode 26.5, then reproduce any fix with `flutter build ios --simulator`. Done when both builds and the workflow's ARM64 slice checks succeed, with the relevant logs linked from validation notes.
3. **P1 · Verify native ARM64 Android release and 16 KiB runtime.** Use the [Android Devnet harness](../tool/android_devnet.sh) with a suitable target and record the ABI, page size, install, and application result. Done when the Android SDK integration passes on native ARM64 and a 16 KiB runtime is verified.
4. **P1 · Close Phase 1 hosted CI.** After the fixes, verify all matrix jobs and both pinned Devnet checks. Done when a green run for the candidate commit is linked in the validation notes and remaining release gates are accounted for.

## Completed

- Qualified the native asset loader and FRB lifecycle on Windows and in an independent Linux Dart consumer.
- Built the Rust engine, typed Dart facade, CLI and Flutter examples, dependency locks, and initial CI.
- Verified the HTTP/WS vertical slice, acknowledged cancellation with a live sibling stream, bounded overflow, and Android release behavior through ARM64 translation. [Validation evidence](../validation/README.md)

## Active work

Phase 2 and 3 implement the [read-only RPC provider](http-provider.md). The current acceptance and follow-up status is in the [RPC compatibility matrix](http-rpc-compatibility.md) and [handoff](HANDOFF.md).

- Obtain a hosted CI run with the normalized binding generation and expanded HTTP tests. The original hosted failure remains historical evidence until a new run verifies the fix.
- Qualify release-native artifacts for each target before packaging. The iOS linker diagnosis and native ARM64 Android runtime gates are carried over from Phase 1.
- Use a node fixture with a real L1-to-L2 message or a proof-capable node if live validation of those response types becomes available. Keep deterministic mock coverage for both.
