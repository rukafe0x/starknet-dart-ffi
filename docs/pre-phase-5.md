# Transaction engine and Phase 5A entry criteria

The SDK now supports building and signing v3 transactions with a caller-supplied account encoding. The local signer is for development. See [validation](../validation/pre-phase-5.md) for tested targets and limits.

## Using the engine

Import `package:starknet/starknet.dart`. The narrower `provider.dart`, `crypto.dart` and `transactions.dart` entry points reference the same types. Supply the expected chain and a spending cap in FRI. The caller encodes the account's execute calldata and signature.

```dart
Future<TransactionReceiptWithBlockInfo> send(
  TransactionEngine engine,
  ChainId chain,
  ContractAddress sender,
  Calldata calldata,
  Signer signer,
  SignatureEncoder encode,
  BigInt maxFee,
) async {
  final submitted = await engine.execute(
    InvokeV3Builder(senderAddress: sender, calldata: calldata),
    signer: signer,
    signatureEncoder: encode,
    options: TransactionOptions(
      chainId: chain,
      feePolicy: FeePolicy(maxFee: maxFee),
    ),
  );
  return submitted.waitForReceipt();
}
```

Create one `TransactionEngine(provider: provider)` for cooperating calls and dispose it after work finishes. Signers and the provider remain caller-owned. Inspect the receipt's execution result even after acceptance. [Runnable example and comparisons](../examples/dart_cli/test/integration/engine_test.dart)

- Automatic bounds use an unsigned query with validation skipped by default. For accounts requiring validation, set `signQuery: true` and supply appropriate `queryBounds`. The final digest always needs its own signature. Set `simulate: true` for a preflight of the signed transaction.
- The default policy rounds amount and price up independently to 120% for each resource. Set per-resource limits or a total cap. Explicit `resourceBounds` bypass estimation. An explicit nonce overrides automatic selection.
- For detached signing, use `engine.prepare`, review the finalized request, call `engine.sign` or attach an encoded signature, then call `engine.submit`. The caller coordinates nonces for detached submissions. For declarations use `SierraClassForSubmission.fromArtifact` and the compiled class hash for the target network. Compilation stays outside the SDK.
- After a lost response, coordinated execution checks the canonical hash once. If `UncertainSubmission` escapes, store that hash and check `engine.reconcile(hash)`. A null result is inconclusive. Use `resolvePending(address, hash, accepted: ...)` only after independent confirmation. Never blindly repeat the operation. Restarting the engine loses its in-memory reservations.
- `TransactionCancellation` stops further steps before broadcast and can end a receipt wait. It cannot retract a dispatched write, dismiss an external signing prompt or abort an individual native HTTP read. Use `TransactionWaitOptions` to set the deadline, backoff and target finality.

## Critical path and gates

| Stage | Dependency and implementation | Acceptance and risk |
| --- | --- | --- |
| 2 · medium | Validated limbs, packed hash operations and native primitives in `crypto.rs` and `src/crypto.dart` | `test:crypto`, regression vectors, independent checks and comparative measurements. Audit remains open. |
| 3 · medium | Reuse the request adapter, typed bridge and `src/fees.dart` | `test:fees` and `test:lifecycle` cover the three RPC additions and error paths. Broader network parity remains open. |
| 4A · high | Immutable builders in `src/transactions.dart` and canonical Rust `submissions/preparation.rs` depend on 2 and 3 | `test:interop` must match broadcast payloads, query and final hashes and class fixtures. Verify new protocol fields on every upgrade. |
| 4B · high | Opaque signer and external signer interface depend on 2, independently of 4A | `test:signer` and `test:transactions` cover key lifecycle and signing. Device authorization and storage stay outside scope. |
| 4C · high | `nonce.rs` and `src/lifecycle.dart` integrate the prior stages | Require all three Devnet writes, concurrent execution, cancellation and no double send after a lost response. |

**Before starting Phase 5A**, require a green candidate regression run, reviewed signer limitations and dependency findings, agreement on signature encoding and nonce ownership, and an explicit decision on outstanding network and platform gates. Do not infer production readiness from Devnet. Parallel work includes positive L1 status and storage proof fixtures, Sepolia conformance, independent security review, size investigation and cross-target prebuilt qualification. Per-request transport cancellation is a separate enhancement. No generic accounts, profiles, key persistence, new WSS features or new signature schemes are included.

[Architecture decisions](DECISIONS.md) · [Contributor commands](how-to-contribute.mdx) · [Open tasks](TASKS.md)
