# Pre-Phase 5 validation

17 December 2026, local changes over `main` at `b4cacda`, Linux x64 on WSL, Core i5-8250U. Tests used an isolated copy with the pinned tools, Rust 1.100.1, FRB 2.13.0, starknet-rust 0.20.1, Devnet 0.12.0 and RPC 0.10.2. No public network transactions.

## Reproduction and results

Use the [contributor setup](../docs/how-to-contribute.mdx). Run from the workspace root.

| Command | Local outcome |
| --- | --- |
| `dart run melos run test:all` | Clean lint. 16 Rust and 69 Dart tests passed. Dart totals were 26 SDK, 25 live reads, 3 write regressions, 5 engine, 9 infrastructure and 1 contract suite. |
| `dart run melos run test` | 13 mock, 25 read, 3 write and 2 fee/simulation cases passed. These overlap the full run. |
| `cargo test --locked --manifest-path packages/starknet_native/rust/crates/sn-engine/Cargo.toml --no-default-features` | 12 passed with WSS disabled. |
| `cargo clippy --locked --workspace --all-targets --manifest-path packages/starknet_native/rust/Cargo.toml -- -D warnings` | Passed. |
| `bash tool/generate_bindings.sh` | Regeneration matched native Rust and Dart output after line-ending normalization. |
| `bash validation/write_devnet.sh prebuilt` | Linux consumer without Rust on PATH, JIT and relocated AOT passed. Includes native development signer smoke and existing provider flows. |

[Crypto tests](../packages/starknet/test/crypto_test.dart) include upstream pair, selector and address fixtures, key lifecycle and invalid inputs. [Engine integration](../examples/dart_cli/test/integration/engine_test.dart) uses SDK signing and submission for invoke, declare and deploy-account. All six broadcast/query hashes matched Starknet.js 10.8.0. Signed broadcast objects matched after normalizing hex values and parsing ABI JSON. Sierra and compiled class hashes matched dump fixtures. This checks semantic equivalence, not byte ordering. The suite also covers signed fee queries, message fees, simulation and two coordinated increments. [Lifecycle mocks](../packages/starknet/test/lifecycle_test.dart) cover lost responses, nonce recovery, signing cancellation, timeout, limits and indexed errors.

## Comparative measurements

Run `dart run melos run benchmark:all`. These measurements ran the three component programs individually. Times are median / p95 in microseconds per operation or whole batch, rounded to integers. Each uses 3 warmups and 20 samples, reporting sorted samples 10 and 19. Rust uses a release executable. Dart uses `dart run` with the native bridge and includes marshaling. JavaScript loops over individual pairs. The machine was shared with other builds. Use these as observations, not isolated performance guarantees.

| Operation | Rust | Dart FFI | Starknet.js |
| --- | ---: | ---: | ---: |
| Poseidon 1 | 6 / 6 | 402 / 579 | 472 / 675 |
| Poseidon 16 | 119 / 163 | 816 / 1311 | 5264 / 6067 |
| Poseidon 256 | 1787 / 1950 | 2701 / 3911 | 78019 / 91601 |
| Poseidon 4096 | 31611 / 40867 | 28108 / 31862 | 1297025 / 1526629 |
| Pedersen 1 | 20 / 21 | 606 / 763 | 1785 / 2757 |
| Pedersen 16 | 350 / 751 | 1214 / 1630 | 29486 / 36808 |
| Pedersen 256 | 6019 / 8050 | 6175 / 7126 | 416243 / 569883 |
| Pedersen 4096 | 80608 / 88476 | 80860 / 91073 | 12139307 / 16629699 |
| Sign | 266 / 357 | 964 / 1399 | — |
| Verify | 673 / 1218 | 1171 / 1563 | — |
| Invoke preparation | — | 798 / 1059 | — |

Dart peak process RSS was 353,878,016 bytes. Prebuilt write harness peak RSS was 189,444,096 bytes. These process totals include different workloads. The unstripped Linux library grew from [14,026,600 bytes](phase-2b-3b.md) to 16,219,752 bytes (+2,193,152 bytes, 15.6%). This warrants a same-toolchain section and symbol comparison before release. The earlier measurement is historical. No release size waiver is assumed.

## Remaining checks

The [baseline CI run](https://github.com/rukafe0x/starknet-dart-ffi/actions/runs/49631337494) passed Windows. [Ubuntu](https://github.com/rukafe0x/starknet-dart-ffi/actions/runs/49631337494/job/152852946245) reported RustSec findings RUSTSEC-2026-0650, RUSTSEC-2026-0649 and RUSTSEC-2026-0659 against serde_json 1.0.154 and the chrono maintenance warning. [Apple](https://github.com/rukafe0x/starknet-dart-ffi/actions/runs/49631337494/job/152852946285) reported undefined `___chkstk_darwin` in aws-lc-sys. No hosted run covers the local changes.

Still open are a dependency remediation decision, independent signer review, expanded official vectors and edge-field comparisons, native Apple and Android qualification including 16 KiB Android, other prebuilt targets, positive live storage proof and L1 message status, and Sepolia conformance. `test:sepolia` is an opt-in read smoke check only and was not run. [Readiness criteria](../docs/pre-phase-5.md)
