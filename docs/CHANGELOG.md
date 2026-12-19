# Project changelog

## 2026-12-19

- Added Cairo ABI-backed contracts, ERC-20 and ERC-721 interfaces, receipt and HTTP event decoding, SNIP-12 typed messages, SNIP-9 v2 and UDC deployment.

- Added deployment inspection, signer revalidation, account disposal and OpenZeppelin 1.0.0 key rotation. The nonce lane keeps conflicting writes blocked while a rotation awaits verification.

## 2026-12-18

- Added generic accounts and OpenZeppelin Cairo 1.0.0 support for deployment, calls, multicalls, declarations and SRC-6 verification.

- Retired executable benchmarks and synthetic stress workloads. The standalone and prebuilt checks continue to exercise functional SDK behavior.

- Moved contract deployment to the SDK, added fixed positive and negative RPC and packaging fixtures, and removed the in-repository Starknet.js generator and npm dependencies.

Engine tests now verify fixed independent hashes, signatures and wire payloads against isolated Devnet restores. Verify intentional fixture updates independently before editing the stored values.

## 2026-12-17 · Unreleased

Added native cryptography, query fees and simulation, v3 builders, signing, tracking, recovery, independent Devnet checks and benchmarks. [Transaction engine and Phase 5A gates](pre-phase-5.md) · [Historical validation](../validation/pre-phase-5.md)

## 2026-12-14

- Moved Melos setup, Devnet management and integration tests to Dart. Individual RPC tests can run in an IDE. Added `melos test:infrastructure` and a local, checksum-verified Sierra fixture. [Contributor guide](how-to-contribute.mdx)
- Replaced per-suite deployments with a shared Devnet dump. Melos now installs only Devnet and Scarb. The initial dump used Starknet.js. The [current regeneration procedure](../validation/devnet-contracts.md#regenerate-the-shared-dump) uses the SDK.
- Standardized Devnet tests on 0.12.0 and retired the older CI comparison. The signed-write harness now checks the native binary version before startup. [Devnet test instructions](../validation/README.md#provider-and-devnet)

## 2026-12-11

- Added Melos commands for named tests of all 25 Dart HTTP reads and three v3 write methods, with isolated Counter-based Devnet fixtures. [HTTP RPC tests](../validation/devnet-contracts.md#run-the-http-json-rpc-tests)

## 2026-12-10

- Made the signed-write validation suite use the Devnet binary installed by Melos when available, so WSL users can run it without Docker. [Devnet test commands](../validation/devnet-contracts.md)
- Added a project-local asdf toolchain through Melos and migrated the four fixture declarations and deployments to `sncast` in local runs and Linux CI. [Tool versions and commands](../validation/devnet-contracts.md)
- Added four Cairo contract fixtures and Melos commands to seed, save, and restore their Devnet state. Added a Linux CI suite for independent deployments, state restoration, and a signed Counter invoke through the Dart SDK. [Devnet fixtures](../validation/devnet-contracts.md)

## 2026-12-07

- Implemented typed v3 invoke, declare and deploy-account HTTP submission with one send per attempt, bounded structured diagnostics and local prepared-transaction examples. Verified signed submissions through a relocated Linux x64 prebuilt consumer. [Write validation](../validation/phase-2b-3b.md)

- Drafted the Phase 2B and 3B write RPC plan, verified the pinned write schema against the installed Rust types, and recorded isolated Devnet route evidence. [Write RPC plan](phase-2b-3b-plan.md)

- Added the Phase 2 and 3 HTTP provider, typed protocol values and responses, explicit event pagination, historical traces, and source and checksum-verified prebuilt consumer paths. [HTTP provider reference](http-provider.md)
- Added shared agent instructions, a Claude Code import, a project map, and a persistent handoff with prioritized release checks.
- Recorded the first hosted workflow results and the remaining Linux regeneration and iOS linker failures. [Current state](CURRENT_STATE.md)

## 2026-12-06

- Established the Dart and Cargo workspaces, independent Rust engine, generated FFI bridge, typed Dart SDK, CLI and Flutter examples, and initial CI. The baseline entered Git at `f915825`.
- Qualified Devnet 0.12.0 with JSON-RPC 0.10.2 and recorded local Linux, Windows, and translated Android release results. [Validation evidence](../validation/README.md)
