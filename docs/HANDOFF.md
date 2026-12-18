# Latest handoff

17 December 2026, 23:09 America/Santiago · Codex · `main` at `b4cacda`. The pre-Phase 5 implementation is local and uncommitted. No dependency versions changed. No push, publication or Phase 5A implementation.

## Objective and completed work

Implement protocol cryptography, the remaining three HTTP fee and simulation methods, and the v3 transaction lifecycle. See the [guide](pre-phase-5.md), [decisions](DECISIONS.md) and [validation report](../validation/pre-phase-5.md). The two original packages share the same native engine. Account calldata and signature formatting are caller-owned.

Changed areas include `packages/starknet/lib` and tests, `sn-engine` crypto, nonce, submission preparation and HTTP adapters, native bridge and regenerated files, Cargo direct dependencies and lock graph, CLI integration and reference tools, benchmarks, validation fixtures, packaging scripts, Melos, CI and shared docs. Use `git status --short` to include new files.

## Evidence and resume steps

On WSL Linux x64, `dart run melos run test:all` passed 16 Rust and 69 Dart tests. `dart run melos run test` passed 43 overlapping HTTP cases after replacing shell-sensitive name filters. Pinned binding regeneration matched, Clippy passed and the HTTP-only engine passed 12 tests. Linux JIT and relocated AOT consumer checks passed without Rust on the consumer PATH. After final cancellation and key cleanup, lint, 26 SDK and 5 Devnet engine tests passed again.

1. Inspect the working tree and [priorities](TASKS.md). From the root run `flutter pub get --enforce-lockfile`, `dart run melos run starknet:setup`, `dart run melos run contracts:build` and `dart run melos run test:all`. Use the [contributor prerequisites](how-to-contribute.mdx).
2. Compare the 15.6% unstripped Linux size increase under identical toolchains. Reproduce with `dart run melos run test:prebuilt` and `dart run melos run benchmark:all`. The recorded baseline is historical.
3. Baseline CI shows serde_json advisories and Apple linkage failure. Seek upgrade approval before changing pins. Qualify the candidate on hosted targets, native Android including 16 KiB and Apple. No candidate hosted run yet.
4. Keep signing development-only pending independent review. Expand vectors and live proof and L1 status evidence. Sepolia smoke was not run and cannot establish full conformance. Review [entry criteria](pre-phase-5.md) before starting account abstraction.
