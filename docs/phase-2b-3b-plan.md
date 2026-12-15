# Phase 2B and 3B HTTP write RPC plan

**Status** Approved on 7 December 2026. This document preserves the implementation stages and acceptance criteria.

The older Devnet compatibility check described here was retired after standardizing the test suites on 0.12.0. [Active Devnet test instructions](../validation/README.md#provider-and-devnet)

## Executive summary

Add the three RPC 0.10.2 v3 submission operations to the existing HTTP/HTTPS `RpcProvider` for externally prepared and signed transactions. Phase 2B adds typed request and result models. Phase 3B extends the same Rust provider and pooled transport with a write-specific policy. Invoke provides the first end-to-end test of that policy. Declare needs a Rust adapter to preserve an omitted Sierra ABI. Devnet route detection passed for all three methods. Successful signed submission, no replay after egress, large payload bounds and consumer artifacts remain implementation gates.

The [compatibility audit](write-rpc-compatibility.md) records exact methods, field and error mappings, installed upstream support and observed Devnet behavior. The [provider design](http-write-provider-design.md) specifies public interfaces, Rust serialization, write outcomes, provider reuse and future signer compatibility. The [validation plan](write-rpc-validation-plan.md) covers tests, CI, distribution and measurements.

## Current project assessment

The review started on a clean `main` at `d7a2a9f` (`Add read only rpc methods`). Phase 1 supplies the native bridge, independent Rust engine, HTTP and WS smoke, SDK and both examples. Phases 2 and 3 add 25 typed HTTP reads, separate from the Phase 1 WS client, with immutable Dart protocol models, native retries, limits, headers, TLS, and cancellation. The public API is in [provider.dart](../packages/starknet/lib/src/rpc/provider.dart) and uses private bridge records. The [engine](../packages/starknet_native/rust/crates/sn-engine/src) owns the network. The [FFI entry](../packages/starknet_native/rust/src/http_api.rs) forwards each async operation through the opaque provider handle. Read status, transactions, receipts and nonce can already be used for reconciliation. The source and prebuilt modes share the [native build hook](../packages/starknet_native/hook/build.dart). [Architecture](architecture.md) · [Provider reference](http-provider.md)

Preserve Flutter 3.50.2, Dart 3.14.2, Rust 1.100.1 with edition 2024, FRB and FRB codegen 2.13.0, and cargo-expand 1.0.129. Use the installed Software Mansion core and provider crates 0.20.1, Reqwest 0.13.5, Tokio 1.54.1, Serde 1.0.229, serde_json 1.0.154, thiserror 2.0.21, and tracing 0.1.44 from the lockfile. Use Devnet 0.12.0 for 0.10.2 write tests and preserve the existing 0.11.0 compatibility check. The HTTP-only feature inspection shows the upstream crates and Reqwest HTTP/1 TLS path. Existing transitive crypto and duplicate versions in the locked graph provide no reason to add signer functionality. Keep the SDK independent of focustree/starknet.dart. [Toolchain pins](../tool/toolchains.json) · [Rust lockfile](../packages/starknet_native/rust/Cargo.lock) · [Upstream dependency decision](adr/0002-upstream-starknet.md)

| Previous-phase evidence | Open work relevant to writes |
| --- | --- |
| Linux standalone Devnet source consumer passed JIT and relocated AOT. Phase 1 WS smoke ran alongside it. Windows native-backed Dart passed nine tests. Linux Rust passed eight workspace tests and four HTTP-only engine tests. | Existing read proof and L1 message successful response types have mock evidence. Live Devnet returned 42 and 29 respectively in the recorded setup. Additional read variants can be tracked separately and old coverage must keep passing. |
| Windows reproduced all six generated file hashes with pinned formatting. | The original hosted Linux job failed on generated Rust import ordering before its Devnet and Android steps. A green hosted run with the normalization and read additions is still required. The repository connector returned no push, pull request or workflow-dispatch runs for the reviewed HEAD. |
| The prior Windows hosted job passed. macOS hosted desktop checks passed. | The prior iOS device native link step failed under Xcode 26.5. Capture the full linker diagnostics and qualify device and simulator ARM64 builds. |
| Local translated Android ARM64 release and Flutter read UI passed on x86_64 with 4 KiB pages. APK and ELF alignment were checked. | Native ARM64 and execution on a 16 KiB runtime require actual targets. They gate qualification of that release target. |
| Linux x64 checksum validation and prebuilt JIT and relocated AOT passed with Rust sources absent and Cargo/rustup removed from consumer PATH. | Repeat with the new binding hash and prepared distribution artifacts. Qualify each target before its consumer release. Keep the documented audit findings under existing security checks. |

[Local and prior measurements](../validation/phase-2-3.md) · [Hosted CI evidence](CURRENT_STATE.md#hosted-ci) · [Open platform tasks](TASKS.md)

## Ordered implementation

The file paths below were estimated before implementation. Use the [validation record](../validation/phase-2b-3b.md) to distinguish implemented behavior from outstanding verification.

### 1. Reconfirm repository and dependency baseline

- **Objective and dependencies.** Pin the approved starting commit, the applicable instructions, and the inherited release gates. Runs first.
- **Files and approach.** Review `tool/toolchains.json`, both production lockfiles, engine manifests, `tool/generate_bindings.sh`, the package hook, `.github/workflows/ci.yaml`, and local validation notes. Capture `cargo tree --locked -d`, `cargo tree --locked -e features`, and an HTTP-only tree. Refresh hosted and platform evidence.
- **Acceptance and validation.** Confirm the current toolchain and absence of a new production dependency. Record or resolve each inherited blocker and rerun relevant Rust and Dart baseline checks before changing code.
- **Complexity and parallelism.** Low. Platform follow-up is independent of the schema audit. Keep source architecture changes separate from inherited platform fixes.

### 2. Freeze protocol fixtures and compatibility gates

- **Objective and dependencies.** Turn the audited RPC 0.10.2 schema and installed serializers into acceptance fixtures. Depends on pinned versions from Stage 1.
- **Files and approach.** Extend `docs/write-rpc-compatibility.md` as evidence changes and prepare schema-derived data in `packages/starknet_native/rust/crates/sn-engine/tests/fixtures/`. Record named params, v3/query handling, the error sets, ABI omission, function-index ceiling, and proof presence.
- **Acceptance and validation.** Verify all three methods against the pinned write/core schemas and installed actual source. Confirm the Devnet route probe and agree on the two declare interoperability limits. A positive mock later proves SDK encoding only.
- **Complexity and parallelism.** Medium. Fixture design and external test-tool qualification can run independently after the version pin. Watch for differences between read and broadcasted declare.

### 3. Add typed protocol and bridge models

- **Objective and dependencies.** Expose immutable v3 inputs and typed results with a precise private bridge shape. Depends on Stage 2 field inventory.
- **Files and approach.** Add `packages/starknet/lib/src/rpc/submissions.dart` and wire it into `starknet.dart`. Update `src/rpc/models.dart` and `types.dart` only where validated factories or existing conversions need changes. Add focused Rust write DTOs and conversions in `packages/starknet_native/rust/src/write_models.rs` and `sn-engine/src/submissions.rs`. Reuse read value types and model distinct broadcasted fields, including optional text. Use exact widths for packed fields and unsigned prices.
- **Acceptance and validation.** Verify immutability and bounds, hashes and nonce exactness, empty versus missing values, query/non-v3 rejection, variable-length signature fidelity, and no public FRB API. Use Rust and Dart fixtures to exercise handwritten conversions and generate the common bindings when the surfaces stabilize.
- **Complexity and parallelism.** Medium to high. Dart and native model work can proceed independently after agreement on DTO field shapes. Numeric narrowing and multiple copies of large inputs are the primary risks.

### 4. Implement shared submission infrastructure

- **Objective and dependencies.** Add one-attempt write egress with explicit outcomes and bounded resources. Design can start with Stage 3. Integrate against its stable error and DTO shape.
- **Files and approach.** Extend `sn-engine/src/provider.rs`, `http.rs`, `error.rs` and the existing Dart exception and provider files. Add focused transport tests in `sn-engine/tests/`. Keep one pool and explicitly key the write path on the three methods. Track the operation-local send boundary, share bounded envelope parsing and carry structured peer diagnostics without leaking them into default logs.
- **Acceptance and validation.** Test HTTP send counts, partial sends, gateway status, redirects, deadlines, shutdown races, correlated result/error, unknown RPC details, and unchanged read retries. Source inspection alone does not close the pooled recovery gate.
- **Complexity and parallelism.** High. Admission and error records can progress alongside model work once their contracts are agreed. Invoke integration gates release of this path. If a potentially sent request reappears or the policy disallows unsent recovery, stop this shared path for review.

### 5. Qualify invoke end to end

- **Objective and dependencies.** Prove the full pipeline on the simplest signed fixture. Depends on Stages 3 and 4.
- **Files and approach.** Extend `sn-engine/src/submissions.rs`, `packages/starknet_native/rust/src/http_api.rs` and `packages/starknet/lib/src/rpc/provider.dart`. Add Rust conformance and `packages/starknet/test/write_provider_test.dart` coverage. Adapt the Dart CLI prototype to a prepared invoke record.
- **Acceptance and validation.** Verify upstream v3 JSON, signature/calldata, optional proof/facts, exact hash and structured errors. Inspect status and receipt on a local deterministic Devnet using an independently prepared transaction. Verify gateway or cancelled calls present the correct outcome.
- **Complexity and parallelism.** Medium to high due to first full FRB and socket qualification. Devnet fixture generation can start sooner. Treat unresolved retry or binding failures here as gates for the other methods.

### 6. Qualify deploy account

- **Objective and dependencies.** Add the account-independent deploy submission through the proven path. Depends on Stages 3 and 4 with Stage 5 evidence before end-to-end acceptance.
- **Files and approach.** Add deploy conversion, native method and Dart facade in the Stage 5 files. Extend the fixture runner under `validation/` with an independently prepared deploy transaction and controlled class and prefunding setup.
- **Acceptance and validation.** Confirm exact class hash, salt, constructor calldata and typed return address/hash. Test missing class, invalid funds and large constructor calldata. Verify address and post-mining receipt on Devnet.
- **Complexity and parallelism.** Medium. Can proceed alongside Stage 7 after the invoke path is stable. Coordinate shared source edits and regenerate bindings together.

### 7. Qualify declare

- **Objective and dependencies.** Submit externally prepared Sierra declarations while preserving optional ABI and limiting memory. Depends on Stages 3 and 4 with Stage 5 evidence before end-to-end acceptance.
- **Files and approach.** Add reported class hash, checked class conversion and the bounded omit-ABI adapter to the Stage 5 files and focused engine module. Add pinned Sierra fixtures and parity tests. Use upstream Serde when ABI is supplied, with a narrow alternate serialization branch when it is absent.
- **Acceptance and validation.** Verify required fields, omit versus empty ABI, index bounds, size/compilation/version/hash errors, concurrent large transfer and release under cancellation. Verify Devnet acknowledgement and subsequent class and receipt reads. If the adapter or node cannot support the omitted case, document the precise limitation and ask for approval of any reduced scope.
- **Complexity and parallelism.** High due to serializer compatibility, fixture provenance and peak memory. Can proceed alongside Stage 6 without a separate provider.

### 8. Integrate examples, regression, CI and distribution

- **Objective and dependencies.** Prove the supported behavior across public consumers and target platforms. Depends on the three method paths. Fixture and harness work can start earlier.
- **Files and approach.** Update `validation/`, `tool/`, `examples/dart_cli/bin/main.dart`, `examples/flutter_app/lib/main.dart`, `benchmarks/`, `sn-engine/examples/` and `.github/workflows/ci.yaml` as described in the [validation plan](write-rpc-validation-plan.md). Rebuild checked-in bindings via the existing pinned script, verify packaged artifact hashes and test no-Rust consumption.
- **Acceptance and validation.** Pass all relevant Rust, Dart, FRB, mock and live checks, both examples, and existing read/WS regressions. Repeat baseline and candidate measurement under the same settings and record target-level artifact evidence. Carry inherited unqualified targets as release gates.
- **Complexity and parallelism.** High. Platform jobs, bench runs, packaged consumer tests and examples can proceed independently using matching artifacts. Development test tooling must stay out of the shipped graph.

### 9. Close the evidence and handoff

- **Objective and dependencies.** Provide a verifiable implementation status for each requirement. Depends on Stage 8 and evidence from earlier stages.
- **Files and approach.** Keep architecture and accepted rationale in `docs/architecture.md` and the relevant ADRs, field coverage in the RPC matrix, and the user-facing reference in `docs/http-provider.md`. Update `docs/testing-strategy.md`, `docs/ci-cd-design.md`, the validation record under `validation/`, and root `README.md` with commands and supported behavior. Update `docs/CURRENT_STATE.md`, `docs/TASKS.md`, `docs/HANDOFF.md` and `docs/CHANGELOG.md` with actual results, open limitations and the next checkpoint.
- **Acceptance and validation.** Link tests and CI runs to acceptance criteria, list failures and unavailable targets, document caller reconciliation and no-Rust installation, and verify all example commands. Keep the future signer/account phase separate.
- **Complexity and parallelism.** Low to medium. Update claims as evidence lands and reconcile final status after the matrix.

## Risk and go/no-go decision

| Risk | Control and decision gate |
| --- | --- |
| Unsupported versions, missing upstream fields and incorrect serialization | Pin v3, reject query versions before egress, and compare captured frames with fixtures. Keep declare optional-ABI adapter scoped and record the upstream index ceiling. Preserve optional invoke proof and facts independently. |
| Precision and ECDSA coupling | Exact unsigned widths and ordered felt buffers. Compare boundary values across Dart, FRB and Rust. Vary signature length and values freely. Keep signing and validation out of the SDK. |
| Ambiguity, duplicate and unsafe replay | One write egress. Record outcome at the send boundary and validate using counted sockets. Preserve unknowns and correlated rejection details. Caller-controlled reconciliation only. |
| Large payload and peak native memory | Bound input, encoded size, response, concurrency and copies. Qualify realistic Sierra payloads and cancellation behavior before deciding production caps. |
| FRB compatibility, binary size and distribution | Pin and reproduce generated files, match artifact hashes, measure same-target native size deltas and run an isolated no-Rust consumer. Preserve the current single artifact set. |
| Devnet fixture generation and Falcon-512 | Use independent isolated v3 fixtures and track real node support per method. Variable-length synthetic tests establish lossless transport. Real Hint and Direct transactions and account workflows require later independent qualification. |

**Implementation order** Use invoke as the first end-to-end gate for the shared send path, with deploy and declare following that qualification. The declared `function_idx` ceiling remains an upstream coverage difference. Keep release and node compatibility claims tied to the [validation record](../validation/phase-2b-3b.md).

## Acceptance traceability

Numbers match the milestone brief. Evidence and any open items are in the [validation record](../validation/phase-2b-3b.md).

| # | Requirement | Evidence to record |
| --- | --- | --- |
| 1 | Prior blockers resolved or documented | Current state, hosted evidence and target qualification status linked in Stage 1 and refreshed for the candidate. |
| 2 | All three 0.10.2 methods, or precise blockers | Method audit, named wire fixture and signed Devnet result per method. Record upstream or node limitations. |
| 3 | Strongly typed broadcasted models | Dart constructors and static analysis confirm concrete variant requests at all three entry points. |
| 4 | Correct transaction versions | Compare upstream serialization with the pinned version schema and confirm v3 bytes in captured requests. |
| 5 | Preserve required fields | Schema-derived per-variant test compares all fields, including required empty arrays where supplied. |
| 6 | Reject query-only submission | Native conversion and FFI tests exercise query discriminator and assert zero socket requests where input exposes a version. The public v3 constructor cannot construct a query request. |
| 7 | Preserve felt precision | Round-trip zero and modulus-minus-one across real FRB and JSON, and reject out-of-range input. |
| 8 | Preserve resource bounds precision | Exercise all three gas buckets with maximum u64 and u128 plus out-of-range tests. |
| 9 | Variable-length signatures | Capture empty, two-element, multi-element and large felt lists, with exact order and values. |
| 10 | Signature algorithm independence | Review constructors and production dependency changes, and run variable-length and non-ECDSA-shaped mock fixtures. |
| 11 | Rust owns serialization | Inspect call graph and prove canonical fixtures originate at the engine boundary. Verify Dart sends typed DTOs. |
| 12 | Reuse existing provider | Integration tests interleave reads and writes on one opaque handle and pooled HTTP connection, with current auth and TLS. |
| 13 | Internal FRB types | Static API inspection and an external package import/run using public types only. |
| 14 | Typed results | Decode and reuse result hashes or address from all three responses, with malformed result cases checked. |
| 15 | Structured RPC errors | Dart tests assert code, message, data, known category, unknown code availability and redaction behavior. |
| 16 | No automatic write retry | Count bytes/requests on socket failures, restart of idle pooled connection, partial sends, redirects and retryable HTTP statuses. Assert read policy still works. |
| 17 | Distinguishable ambiguous outcomes | Fault-injection and cancellation-race tests assert `notSent`, `rejected`, acknowledged result and `unknown` based on observed evidence. |
| 18 | Externally prepared invoke succeeds | Independently prepared signed invoke on isolated Devnet returns a matching transaction hash. |
| 19 | Externally prepared declare succeeds | Independently prepared signed declare on isolated Devnet returns matching transaction/class hashes, with class read evidence. |
| 20 | Externally prepared deploy succeeds | Independently prepared deploy with fixture prefunding returns matching transaction hash and address. |
| 21 | Read methods inspect submitted transactions | Status/transaction/receipt using the exact returned hash before and after controlled mining as applicable. |
| 22 | Large class crosses FFI | Multi-MiB Dart-to-native Sierra test and capture, size-bound tests, and peak memory evidence. |
| 23 | Deterministic Devnet suite passes | Capture all isolated cases and rerun from a clean controlled node, recording any verified Devnet limitation. |
| 24 | Read regression passes | All existing read tests, source/prebuilt Devnet checks and current Phase 1 smoke pass. |
| 25 | Reproducible bindings | Two pinned regeneration passes and clean comparison of every generated file on supported generator targets. |
| 26 | Native distribution still functions | Matching prebuilt staged asset tests and checksum or ABI mismatch fixtures. Record platform builds. |
| 27 | Consumer uses no Rust tools | Staged isolated JIT and relocated AOT with no Rust sources or build tools and a prepared local submission. |
| 28 | Relevant CI passes | Link candidate's required matrix runs and record target-specific failures, gates and follow-ups. |
| 29 | Performance is measured | Publish baseline/candidate timing and memory evidence from qualified runs in the validation record. |
| 30 | Native binary sizes are measured | Publish same-target library size deltas and Android APK size separately. |
| 31 | No new WebSocket features | Review API and dependency diff and run existing WS smoke plus HTTP-only engine tests. |
| 32 | No SDK signing | Inspect exports, dependency graph and examples. Any signing fixture generator stays validation-only. |
| 33 | No account-specific SDK features | Inspect public facade and engine call path for account-independent prepared records and no nonce orchestration. |
| 34 | No fee estimation or simulation | Inspect new method allowlist, API and example calls. Ensure only three write RPCs are added. |
| 35 | Architecture and handoff updated | Cross-check README commands, reference/docs, ADR, compatibility, testing and handoff against actual evidence. |
