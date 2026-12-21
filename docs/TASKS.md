# SDK tasks

Use the [approved Phase 1 plan](phase-1-plan.md) for the foundation and the [approved Phase 2B and 3B plan](phase-2b-3b-plan.md) for write submission. This shortlist tracks work by priority. The [latest handoff](HANDOFF.md) identifies the resume point.

## Pre-Phase 5 priorities

1. Review the [baseline dependency findings](../validation/pre-phase-5.md#remaining-checks). Obtain upgrade approval before changing pinned versions. Require a clean audit or documented disposition.
2. Qualify the candidate on hosted targets and repeat no-Rust consumption. Continue the platform checks below.
3. Review native signer security and account encoding boundaries. Extend official crypto vectors, proof-field and negative transaction cases. Require independent review before production key use.
4. Obtain positive live proof and L1 status evidence and run authorized Sepolia conformance. Record network-specific gaps. Individual HTTP cancellation remains separate.
5. Keep signer, dependency, network and platform qualification open for release. Local Phase 5 development follows [ADR 0008](adr/0008-cryptographic-agility.md).

## Open in priority order

- Verify the reorganized documentation and direct License link on the next GitHub Pages deployment. [Publishing steps](publish-documentation.md#enable-github-pages-after-pushing-to-main)

1. **P1 · Verify normalized FRB regeneration in hosted CI.** The workflow now applies the pinned Rust formatter after FRB codegen. A Windows repeat matched all six file hashes. Done when the hosted regeneration check passes for the current candidate.
2. **P1 · Diagnose iOS device linking and qualify Apple builds.** Investigate the baseline aws-lc-sys `___chkstk_darwin` failure from `flutter build ios --release --no-codesign -v` with Xcode 26.5, then reproduce any fix with `flutter build ios --simulator`. Done when both builds and the workflow's ARM64 slice checks succeed, with the relevant logs linked from validation notes.
3. **P1 · Verify native ARM64 Android release and 16 KiB runtime.** Use the [Android Devnet harness](../tool/android_devnet.sh) with a suitable target and record the ABI, page size, install, and application result. Done when the Android SDK integration passes on native ARM64 and a 16 KiB runtime is verified.
4. **P1 · Close Phase 1 hosted CI.** After the fixes, verify all matrix jobs and the Devnet 0.12.0 checks. Done when a green run for the candidate commit is linked in the validation notes and remaining release gates are accounted for.

## Completed

- Phase 6 implements the contract API, ERC-20 and ERC-721, Cairo ABI and events, typed signing, SNIP-9 v2 and UDC deployment. [Contract validation](../validation/README.md#phase-6-contracts)

- Phase 5C adds traditional account lifecycle management and recoverable key rotation. [Rotation workflow](how-to-contribute.mdx#rotate-the-openzeppelin-100-key)

- Added the account facade, OpenZeppelin 1.0.0 profile and focused account suites. [Account workflow](how-to-contribute.mdx#test-accounts)

- Retired the in-repository reference generator and npm dependencies. Keep independent vector provenance with the fixtures. [Maintenance guide](how-to-contribute.mdx#maintain-transaction-reference-vectors)
- Retired executable benchmarks and synthetic stress workloads. [Functional testing decision](adr/0021-functional-testing.md)

- Migrate standard development and packaging checks to Dart and Rust. Qualify the new Linux CI steps on the next candidate push.

- Implemented [pre-Phase 5 SDK functionality](pre-phase-5.md) locally. [Linux checks and limitations](../validation/pre-phase-5.md).

- Added Dart formatting and strict analysis to Melos and CI. [Contributor workflow](how-to-contribute.mdx#how-to-open-a-pull-request)

- Moved Melos and IDE test orchestration to Dart. Verified independent read and write tests, node cleanup and the local auxiliary Sierra class. [Test guide](../validation/devnet-contracts.md)
- Qualified the native asset loader and FRB lifecycle on Windows and in an independent Linux Dart consumer.
- Built the Rust engine, typed Dart facade, CLI and Flutter examples, dependency locks, and initial CI.
- Verified the HTTP/WS vertical slice, acknowledged cancellation with a live sibling stream, bounded overflow, and Android release behavior through ARM64 translation. [Validation evidence](../validation/README.md)
- Added the saved Devnet fixture workflow and verified all four restored classes and a signed Counter increment through Dart on WSL Linux x64. [Contract fixture results](../validation/devnet-contracts.md)
- Verified the reduced asdf installation, Scarb build, shared dump, reproducible Starknet.js deployments and isolated restores on WSL Linux x64. [Starknet toolchain](../validation/devnet-contracts.md)
- Added automatic project-local Devnet selection to the signed-write validation command. [Devnet test commands](../validation/devnet-contracts.md)
- Added separate Melos suites with named cases for every Dart HTTP RPC method. [HTTP RPC tests](../validation/devnet-contracts.md#run-the-http-json-rpc-tests)
- Consolidated local and CI Devnet tests on 0.12.0 and verified the regression suites against the native binary. [Devnet validation](../validation/README.md#provider-and-devnet)

## Read provider follow-up

- Qualify live IDE runs with native Windows and macOS backends and verify the Docker fallback. Check per-suite isolation and cleanup after stopping a debug session.

Phases 2 and 3 delivered the [read-only RPC provider](http-provider.md) at `d7a2a9f`. The [RPC compatibility matrix](http-rpc-compatibility.md) records acceptance and follow-up status.

- Obtain a hosted CI run with the normalized binding generation and expanded HTTP tests. The original hosted failure remains historical evidence until a new run verifies the fix.
- Qualify release-native artifacts for each target before packaging. The iOS linker diagnosis and native ARM64 Android runtime gates are carried over from Phase 1.
- Use a node fixture with a real L1-to-L2 message or a proof-capable node if live validation of those response types becomes available. Keep deterministic mock coverage for both.

## Phase 2B and 3B follow-up

- Local mock, signed Devnet, prebuilt consumer and release benchmark evidence for all three v3 HTTP writes is in the [validation record](../validation/phase-2b-3b.md).
- Qualify the candidate in hosted CI and repeat native distribution checks for supported targets. Preserve physical Android and Apple linkage gates. Keep omitted-ABI and invoke proof wire coverage while tracking additional signed live-node cases separately.
- Verify the contract suite in hosted Linux CI. Check the asdf installation, Scarb build, snapshot validation, seeded values for the three smoke-tested contracts, mined Counter increment, reset, and unchanged dump after both HTTP suites. [Contract fixture commands](../validation/devnet-contracts.md)
