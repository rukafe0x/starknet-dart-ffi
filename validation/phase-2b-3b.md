# Phase 2B and 3B implementation and validation

Local implementation and validation on 7 December 2026, based on `d7a2a9f`. Results describe the working-tree candidate. [Acceptance criteria](../docs/phase-2b-3b-plan.md#acceptance-traceability)

## Implemented

- The Dart `RpcProvider` exposes v3 invoke, Sierra declaration and deploy-account submission. The same native handle, pooled client, TLS and lifecycle serve reads and writes. Rust validates packed felts and encodes each request with upstream types. A borrowed typed adapter preserves omitted Sierra ABI. The API preserves variable-length signatures, u64 and u128 bounds, and the exact typed hash, class or address returned by the node.
- Write failures distinguish `notSent`, `rejected` and `unknown`. The transport performs one application-level send regardless of read configuration. Bounded structured diagnostics preserve known and unknown codes, explicit null, and exact JSON numbers. Prior read retry behavior stays in the read path.
- The CLI accepts a local prepared JSON file. The Flutter invoke action is behind `STARKNET_LOCAL_WRITES` and a local endpoint. The original Devnet qualification used Starknet.js 10.8.0 to produce independent vectors. Production Cargo and pub lockfiles are unchanged. [Usage and limits](../docs/http-provider.md)

## Local evidence

- On Windows the 13-test native-backed Dart suite passed. It exercised existing read and Phase 1 behavior, all three new FRB paths, unknown error details, ABI presence parity, and a 45,000-felt Sierra program. The public model and request also preserve the full u64 Sierra entry-point index. Dart analysis passed for the workspace packages, both examples and benchmarks.
- The Windows Rust workspace tests passed with five write cases. The final HTTP-only write suite passed six cases, including the added input-cap check and pooled failure cases. Socket fixtures observed one attempt after partial receipt, complete receipt with no reply, gateway statuses and redirects. Other tests covered malformed acknowledgement, invalid felt results, duplicate rejection, and disposal before and after dispatch. The six FRB files matched by SHA-256 after another generation with the pinned tools and formatter.
- Linux passed 14 workspace tests and 10 HTTP-only engine tests. A trusted TLS fixture reused the same HTTPS connection for a read and an invoke write, then exercised hostname and untrusted-root failures. Pinned Clippy with warnings denied and the HTTP-only production dependency exclusion check passed.
- The Linux x64 release producer built a 14,026,600-byte unstripped native library. The prebuilt hook rejected a bad checksum before a prepared asset was accepted. A separate consumer contained no Rust sources. Its PATH excluded Rust, Cargo, rustup and FRB codegen. Existing typed reads passed in standalone Dart JIT and relocated AOT. The write fixture passed through the relocated AOT consumer on Devnet 0.12.0.
- The independently prepared invoke, declare and deploy-account transactions returned the expected hashes and reached successful mined receipts. The fixture reused the returned hashes with the public Dart status and receipt methods after mining. It verified recorded transaction types, the declared class, and the deployed account class. It observed codes 55 for invalid signature, 53 for insufficient resources, 59 for duplicate, 52 for invalid nonce, 60 for compiled-class mismatch, 51 for already declared and 54 for unfunded deployment. The CLI refused the query-only version. The source fixture uses the Sierra program and matching CASM hash from the pinned Devnet source archive. [Devnet fixture runner](write_devnet.sh) · [Pinned Devnet release](https://github.com/starknet-io/starknet-devnet/releases/tag/v0.12.0)
- The Android ARM64 release example built with the local invoke UI enabled. The APK passed 16 KiB ZIP alignment and the producer library had 16 KiB alignment on all four ELF load segments. A device was unavailable for execution.

The signed Devnet declaration used a supplied ABI. Omitted, empty and nonempty ABI have conformance coverage through the native bridge and a mock. Invoke proof and proof-facts have wire-preservation coverage. Cryptographic proof submission and real Falcon Hint and Direct accounts remain separate qualifications.

## Linux x64 AOT performance

Single run on WSL Linux x64 with Dart 3.14.2 and prebuilt Rust 1.100.1, using a loopback mock. Three warmups and 20 samples per workload. Timing includes Dart packing, FRB, native serialization, HTTP and acknowledgement conversion. Signature shapes are synthetic.

| Workload | Request bytes | Median | p95 |
| --- | ---: | ---: | ---: |
| Invoke, 2 signature felts | 806 | 0.88 ms | 1.10 ms |
| Invoke, 16 signature felts | 1,758 | 0.79 ms | 1.08 ms |
| Invoke, 31 signature felts | 2,778 | 0.86 ms | 0.98 ms |
| Invoke, 60 signature felts | 4,750 | 0.95 ms | 1.31 ms |
| Invoke, 12,000 calldata felts | 816,670 | 12.35 ms | 16.66 ms |
| Deploy, 12,000 constructor felts | 816,764 | 15.06 ms | 36.10 ms |
| Declare, 45,000 Sierra felts | 3,060,842 | 44.18 ms | 47.77 ms |

Peak consumer RSS was 179,662,848 bytes. Across five declare batches at concurrency 1, 4 and 16, the SDK admitted 5, 10 and 10 submissions, and rejected 0, 10 and 70 at admission. The batches took 220 ms, 442 ms and 625 ms respectively. Measurements capture contention and the two-write cap. Separate component timings and live-node timing remain unmeasured. The benchmark source was retired as recorded in [ADR 0021](../docs/adr/0021-functional-testing.md).

| Release artifact | Phase 2/3 baseline | Phase 2B/3B candidate | Delta |
| --- | ---: | ---: | ---: |
| Linux x64 native library, unstripped | 13,470,192 B | 14,026,600 B | +556,408 B |
| Windows x64 release DLL | 9,019,904 B | 9,433,088 B | +413,184 B |
| Android ARM64 producer native library | 13,417,576 B | 13,961,824 B | +544,248 B |
| Android ARM64 example APK | 24,820,926 B | 25,193,726 B | +372,800 B |

The APK entry for `lib/arm64-v8a/libstarknet_native.so` was 8,631,928 bytes. The example build enables the optional local invoke UI. [Baseline report](phase-2-3.md#performance)

## Acceptance and outstanding work

- Criteria 2–17 and 22–25 have implementation, checked wire fixtures, or architecture evidence. Precision and field preservation cross real FRB. Query versions cannot be constructed through the public submission types. Socket tests cover repeat transmission, and both error outcome and structured error data reach Dart. The oversized-input test verifies local failure before any socket request.
- Criteria 18–21, 26 and 27 have Linux prebuilt AOT evidence. Local signed Devnet success, typed reads, checksum validation, and an isolated no-Rust consumer all passed. Platform-wide distribution qualification remains separate.
- Criteria 29–30 have Linux x64 release timings plus artifact sizes for Linux, Windows and Android. Criteria 31–35 are tracked by the scope and dependency review, regression suite, provider docs, and handoff. The signer fixture is validation-only.
- Criteria 1 and 28 require continued platform tracking. Hosted CI for this candidate has not run. The existing Apple native link failure and physical Android ARM64 with a 16 KiB runtime remain open. This work did not publish new artifacts.
