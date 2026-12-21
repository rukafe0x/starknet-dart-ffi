# Current project state

The public documentation portal has a progressive index of SDK topics, a standalone MIT License page, and runnable Dart examples embedded directly from the CLI workspace. The Pages workflow continues to publish the generated Dart API under `/api/`. [Preview and publishing instructions](publish-documentation.md)

Phase 6 adds the Cairo 1 contract API, ERC-20 and ERC-721, event decoding, SNIP-12 typed messages, SNIP-9 v2 execution and OpenZeppelin UDC deployment. The Dart API delegates serialization and message hashing to Rust. Devnet uses an isolated restore and a checked-in NFT artifact pair. [Contributor workflow](how-to-contribute.mdx#test-phase-6-contracts) · [Validation](../validation/README.md#phase-6-contracts)

Phase 5C in `5ec94be` adds deployment checks, explicit account disposal and rotation for OpenZeppelin Cairo 1.0.0. An account borrows its engine and both signers. After a lost response, recover against the original engine with the transaction hash. After restart, inspect the receipt and reconnect to the verified owner. [Contributor procedure](how-to-contribute.mdx#rotate-the-openzeppelin-100-key)

Phase 5A and 5B development on `main` at `a5fc30a` adds generic accounts and the OpenZeppelin Cairo 1.0.0 profile over the existing transaction engine. Local Devnet checks cover signer verification, explicit funding and deployment, transfer, multicall, declaration and rejected signatures. Production signing still requires independent review. [Account tests](how-to-contribute.mdx#test-accounts)

Engine interoperability now uses fixed Starknet.js vectors, including signatures and starting nonces, on isolated Devnet restores. See the [fixture procedure](how-to-contribute.mdx#maintain-transaction-reference-vectors).

Functional testing and packaging checks follow [ADR 0021](adr/0021-functional-testing.md). Prior performance measurements remain in the validation records.

## Implemented

- The Rust engine, generated native bridge, public Dart API, CLI, and Flutter app are in the workspace. The SDK supports typed RPC version, chain ID, block number, new headers, connection states, cancellation, and explicit shutdown.
- Local evidence records passing standalone Linux JIT and relocated AOT against Devnet 0.12.0, Windows native-backed Dart tests, and a production Android ARM64 release tested through ARM64 translation on x86_64 with a 4 KiB runtime. APK and native-library alignment evidence is available. [Validation notes](../validation/README.md)

## Hosted CI

The [baseline run](https://github.com/rukafe0x/starknet-dart-ffi/actions/runs/49631337494) passed Windows. Ubuntu dependency advisories and the Apple native link failed. See [current findings](../validation/pre-phase-5.md#remaining-checks). The working tree has no hosted result.

### Historical Phase 1 evidence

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

The Melos commands and individual IDE tests use Dart for tool installation, node lifecycle, dump validation and fixture preparation. The suites load independent signed vectors. The repository carries the reference fixtures as data and uses external independent verification for intentional updates. The auxiliary declaration class is stored locally. The independent packaging, bridge and mobile validation scripts still use Bash. [Devnet validation](../validation/devnet-contracts.md#verification-on-14-december-2026)

Melos installs Devnet 0.12.0 and Scarb 2.6.2 with project-local asdf. Manual startup and the contract, read and write suites restore separate instances from one repository dump with full history. The smoke suite exercises Counter, MyToken, and the L2 receiver. The historical Hello deployment remains in the pinned dump and the regeneration procedure to preserve the history used by signed vectors. The optional `devnet:setup` validates the dump. [Setup and coverage](../validation/devnet-contracts.md)

Melos `test` runs the Dart HTTP mock tests and named live cases for all 25 reads and three writes. Linux CI runs the read and write suites in separate steps. Counter uses historical block state to verify reads and a signed increment to verify writes. Positive storage-proof and L1 message-status responses use mock peers. [HTTP RPC tests](../validation/devnet-contracts.md#run-the-http-json-rpc-tests)

Devnet 0.12.0 is the sole test version for CI and local validation. The signed-write runner verifies the native binary version before starting the fixture. [Provider and Devnet validation](../validation/README.md#provider-and-devnet)

## Dart formatting and lint

The root Melos scripts offer `format`, `format:check`, `analyze` and `lint`. CI uses the same `lint` command as contributors. The checks cover handwritten workspace Dart code and use the official recommended lints. [Contributor workflow](how-to-contribute.mdx#how-to-open-a-pull-request)
