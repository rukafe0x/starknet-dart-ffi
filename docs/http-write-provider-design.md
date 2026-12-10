# HTTP write provider design

**Status** Accepted for Phase 2B and 3B. See the [provider usage guide](http-provider.md#prepared-transaction-submission), [wire audit](write-rpc-compatibility.md), and [validation record](../validation/phase-2b-3b.md).

## Public Dart API

Add three asynchronous methods to the existing `RpcProvider`. The concrete requests can be final version-specific classes. Introduce sealed variant families when a second supported submission version gives callers a reason to match across variants. A separate public read or write interface can wait for a concrete consumer need. Call sites already use the final `RpcProvider`, and a second interface would add a new lifecycle contract with no current usage.

```dart
// Proposed methods on RpcProvider.
Future<InvokeTransactionResult> addInvokeTransaction(
  BroadcastedInvokeTransactionV3 transaction,
);
Future<DeclareTransactionResult> addDeclareTransaction(
  BroadcastedDeclareTransactionV3 transaction,
);
Future<DeployAccountTransactionResult> addDeployAccountTransaction(
  BroadcastedDeployAccountTransactionV3 transaction,
);
```

Constructors require already prepared transaction fields. Each model exposes version 3 through the existing `TransactionVersion`. Share v3 validation and private conversion where fields align. Keep variant-specific fields on each public class. Reuse the existing `Nonce`, `Felt`, `Calldata`, `ContractAddress`, `TransactionHash`, `ClassHash`, `DataAvailabilityMode`, and `EntryPointSelector`. Reuse `ChainId` when a caller checks the endpoint, with no transaction field added for it. Add validated factories for `ResourceBounds`, `ResourceBoundsMapping`, `SierraEntryPoint`, and `EntryPointsByType`. `SierraClassForSubmission` accepts typed Sierra fields and nullable ABI, and can offer `fromRead(FlattenedSierraClass)` to preserve a supplied read ABI. Historical `Transaction` and `ContractClass` response variants retain their existing shapes.

`TransactionSignature` owns an immutable ordered collection of `Felt`. Constructors snapshot mutable inputs and apply structural validation. Keep value equality for small value types and follow existing conventions for large read and write records. Required arrays may be empty and remain present. Query version, unknown versions, out-of-range components, and malformed encoded operands fail locally. The node decides account validity, acceptance of the signature, calldata interpretation, fees, and class validity. The SDK exposes no signing, verification, hash calculation, nonce management, fee estimation, simulation, class compilation, or wallet API.

`InvokeTransactionResult` contains a required `TransactionHash`. `DeclareTransactionResult` adds the returned `ClassHash`, and `DeployAccountTransactionResult` adds the returned `ContractAddress`. Preserve these exact values. Return the result when the node acknowledges submission. A caller can use `getTransactionStatus(transactionHash: ...)`, `getTransactionByHash(transactionHash: ...)`, and `getTransactionReceipt(transactionHash: ...)` on the same provider to learn subsequent state.

## Request and response flow

```mermaid
sequenceDiagram
    participant D as Public Dart RpcProvider
    participant B as Internal FRB adapter
    participant E as sn-engine
    participant N as Starknet HTTP node
    D->>B: Submit immutable typed v3 request
    B->>E: Typed records and packed values on existing handle
    E->>E: Admit, validate, convert, encode under limits
    E->>N: Send one HTTP request on shared client
    N-->>E: Correlated result or error
    E-->>B: Typed result or bounded structured error
    B-->>D: Result or StarknetException with submission outcome
```

- **Dart.** Validate construction and request limits before packing. Convert large felt sequences into checked contiguous `Uint8List` buffers of 32-byte big-endian elements. Keep `null` distinct from an empty buffer. Use checked FRB unsigned 64-bit conversion and 16-byte big-endian bounds prices, with public `BigInt` for both widths. Measure Dart preparation separately from the asynchronous native call. If large packing exceeds a Flutter frame budget, move preparation off the UI isolate with a qualified transfer mechanism. Platform calls, encoding, and network waits remain asynchronous.
- **FRB.** Add async methods on the existing opaque handle in `http_api.rs`. Use internal records and a private adapter. Forward immutable inputs and convert outputs without protocol decisions. Validate bridge widths and element alignment at the native boundary because a native or stale caller may bypass Dart validation. Reuse the current FRB runtime, initialization, ownership and disposal. Keep generated DTOs, functions, and types out of public Dart declarations.
- **Engine.** Own checked felt conversion and preserve zero and modulus-minus-one without truncation or reduction. Use upstream `Add*TransactionRequestRef` serializers and result deserializers for the supported shapes. Use the [omit-ABI branch](write-rpc-compatibility.md#sierra-class-in-a-declare-request) for declare when applicable. Encode into a bounded buffer and distinguish preflight failures before transport submission. The optional proof is already base64 text on the wire. Carry it as a string and preserve it exactly after structural validation. ABI is also an exact text value. The default DTO path transfers no transaction JSON.
- **Shared transport.** The existing engine provider, currently named `ReadProvider`, retains one `Arc<Transport>`, endpoint, Reqwest client and pool, TLS, configured headers, response limits, timer budget and cancellation token. Extend the handle in place. Keep existing Rust read entry points source compatible. Route the three write method enums through an explicit write-only entry on that transport with an operation-local disposition. Reuse common request envelope and bounded response helpers. Use the upstream request and result types on this path even if the upstream `Provider::add_*` convenience methods cannot carry the operation-local state. Reject unknown methods and write enums on the generic pre-existing read path before sending. Keep its batch entry read-only.

## Admission, deadlines, and write disposition

Keep the existing 32-request native cap for reads and writes. Add a provisional write sublimit of two large in-flight requests per provider, with a nonblocking Dart admission check before encoding and native checks before unpacking. Start qualification with a provisional 16 MiB encoded write request cap, separately configurable with a validated finite maximum if measurements justify it. Use checked length arithmetic, bound incoming wire byte counts and text before expensive conversions, and cap the encoded JSON during serialization. Measure worst-case expansion and concurrent copies in Dart, FRB, Rust values and the HTTP buffer. Tune limits against a realistic Sierra fixture and record the chosen production values. These are SDK memory budgets. Node-specific size and fee limits remain independent.

Treat the existing request timeout as a single admission-to-response native deadline. Check cancellation or timeout before scheduling send, including after expensive preparation. Give encoding bounded cooperative work or bounded offloaded execution as measurements require. Release permits and temporary buffers on success, failure, and cancellation. If an encoding job must finish after local cancellation, keep its permit until the job releases memory and suppress egress. At the send boundary mark the request as possibly sent immediately before execution. Resolve the race so a definitively decoded correlated response wins if already committed to the operation state. The outer Dart and Rust close still stop new calls immediately and safely release the provider, with idempotent disposal and no lock held across HTTP awaits.

| Evidence for the current call | Public result or outcome |
| --- | --- |
| Local close before admission, local validation/serialization/admission failure, deadline before egress, or transport evidence proving that no request bytes were sent | `notSent` |
| A valid correlated error that definitively rejects this attempt, in the [method error set](write-rpc-compatibility.md#rpc-errors) or the applicable general JSON-RPC rejections | `rejected` |
| A valid correlated success with all typed fields decoded | Typed result. Submission is acknowledged. |
| Timeout or interruption after egress begins, in-flight disposal, gateway failure, malformed/oversized/wrong-ID response, unclassifiable peer error, or bridge failure after dispatch with no definitive outcome | `unknown` |

Default to `unknown` whenever egress may have occurred and no definitive response was decoded. A Reqwest error label such as `is_connect()` alone does not establish byte-level evidence for all pooled and proxied cases. A JSON-RPC error with a missing, null, or mismatched ID also leaves the outcome unknown. A proxy's HTTP `429`, `502`, `503`, or `504` can follow submission. Preserve the status and do not treat it as a node rejection. Preserve bounded correlated RPC error details if available within an HTTP error response, while using a conservative HTTP-outcome classification.

### No automatic write replay

Application-level writes use one send call, regardless of the existing read `maxAttempts`. Never follow redirects, honor `Retry-After` for writes, fail over, batch submissions, or rebuild or alter a prepared transaction. Keep the client's existing Reqwest retry policy at `never()` and leave read retries unchanged. The locked HTTP client uses Reqwest 0.13.5, Hyper 1.13.0 and hyper-util 0.1.21, with HTTP/1 on the audited feature path. hyper-util's pooled-client default can recover a reused connection if Hyper hands back the original unstarted request. Hyper's HTTP/1 dispatcher can hand back a queued message when it never started dispatching it. Errors after that point must stay non-replayable. This is a source finding and needs the wire-level cases in the validation plan. [Reqwest retry policy](https://docs.rs/reqwest/0.13.5/reqwest/retry/fn.never.html) · [hyper-util client source](https://docs.rs/hyper-util/0.1.21/src/hyper_util/client/legacy/client.rs.html) · [Hyper HTTP/1 dispatch source](https://docs.rs/hyper/1.13.0/src/hyper/proto/h1/dispatch.rs.html)

Approve the observable guarantee of no repeat transmission of any request that may have started sending, including partial bodies. A fresh connection for a request demonstrably still unsent is permitted under that definition. If the pinned transport cannot meet the guarantee, or the approved policy forbids recovery even for unsent messages, block the write path and evaluate an explicit pooled-client retry control or a narrow upstream change. Keep one pool and preserve the validated TLS and read behavior. The acceptance evidence must cover the locked shipped feature graph and any subsequent HTTP version enablement before that version can carry writes.

### Error details and reconciliation

Extend `StarknetException` with additive optional submission fields and an internal or additive named constructor, preserving the existing positional constructor and read mapping. Proposed fields are `SubmissionOutcome?`, `SubmissionRejection?` for known node rejections, and `SubmissionRpcDetails?`. Retain `FailureKind`, operation, exact signed RPC code within the supported protocol range, HTTP status, and the existing safe `rpcMessage` convention. Store the node's original message as an explicit detail when allowed by the safety budget, with a truncation or redaction flag when it changes. Preserve unknown codes by number and optional structured data, including missing versus explicit null. Parse in Rust with bounded nesting, node and byte counts. Use a small typed JSON value representation in Dart with exact numeric text for open-schema `error.data`. Use finite flat records at the FRB boundary if required by the pinned generator. Limit this representation to node error details.

Treat peer diagnostics as untrusted. Retain safe information within documented budgets and omit or redact recognized authentication fields and values, URL credentials and echoed transaction material. Keep no raw envelope, request body, tokens, headers or endpoint in application-facing exceptions. Suppress all peer text and data in default `toString`, Rust `Debug` and logs. Tests must verify both structured unknown details and protection against echoed secrets. Source-defined error categories and safe local text remain available if peer details are discarded.

Applications may reconcile `unknown` through status, transaction and receipt reads using a caller-known hash on the same network. A missing transaction or receipt can be temporary. Nonce provides diagnostic context and cannot identify a submitted transaction. If the caller has no hash, the SDK cannot reliably identify the result of that attempt. A duplicate is a rejection for this attempt. Keep recovery and the decision to submit again with the caller.

## Compatibility decisions

- Keep the same package, provider and connection pool. Add write methods and additive errors. This preserves current callers and the transport's authentication, TLS, and cancellation behavior.
- Keep one compiled binding surface for reads and writes. Generate matching Dart and Rust artifacts with pinned FRB and require native version/hash consistency and manifest integrity. The prebuilt hook stays the consumer path. The source hook remains available for SDK development. A Cargo write feature or separate binaries would multiply ABI and support combinations. Revisit only with measured platform-specific cost.
- The provider carries arbitrary account signature data as ordered felts. OpenZeppelin's Falcon-512 SHAKE Hint and Direct presets have different signature layouts. This design can carry either externally prepared layout within protocol and SDK limits. The transport need not know whether a hint is present. Synthetic variable-length fixtures establish transport fidelity. Real Hint and Direct acceptance requires separate account, encoding and node checks in a later approved phase. [OpenZeppelin account release](https://github.com/OpenZeppelin/cairo-contracts/releases/tag/v4.1.0-rc.0) · [OpenZeppelin verifier comparison](https://github.com/OpenZeppelin/cairo-pq-verifiers)
- Future construction, hashing, fee estimation, simulation, SNIP-12, SNIP-9, account migration and signing can produce these prepared request types. Persistent WSS and transaction subscriptions remain independent read-side work. Keep existing Phase 1 WS entry points and the HTTP-only engine build intact.
