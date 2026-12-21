# Transactions

Use `TransactionEngine` to prepare, sign, submit and track Starknet v3 transactions. The SDK provides `InvokeV3Builder`, `DeclareV3Builder` and `DeployAccountV3Builder` for drafts.

The example simulates an invoke, estimates an L1 handler fee and inspects the result of a submitted invoke. The account and write guides show declaration and deploy-account flows. Use `reconcile` after ambiguous failures. A timed-out wait does not cancel a submitted transaction.

## Methods

| Method | What it does |
| --- | --- |
| [`prepareQuery()`](#preparequery) | Prepare the query-only form of a transaction. |
| [`finalize()`](#finalize) | Build the final transaction and calculate its signing hash. |
| [`TransactionHasher.hash()`](#transaction-hash) | Calculate the canonical hash for a v3 transaction. |
| [`estimateFee()`](#estimatefee) | Estimate fees for one or more prepared transactions. |
| [`estimateMessageFee()`](#estimatemessagefee) | Estimate the fee for an L1 handler message. |
| [`simulateTransactions()`](#simulatetransactions) | Run prepared transactions in simulation and inspect traces and fees. |
| [`prepare()`](#prepare) | Read the nonce and apply the fee policy and resource bounds. |
| [`sign()`](#sign) | Use a signer and signature encoder to sign a finalized transaction. |
| [`submit()`](#submit) | Send a signed transaction to the RPC provider. |
| [`execute()`](#execute) | Prepare, sign and submit through the engine’s coordinated account lane. |
| [`track()`](#track) | Create a tracking handle from a known transaction hash. |
| [`status()`](#status) | Read the current transaction status. |
| [`waitForReceipt()`](#waitforreceipt) | Poll for a receipt with the requested finality and cancellation options. |
| [`reconcile()`](#reconcile) | Check whether the node recognizes a transaction with an uncertain outcome. |
| [`resolvePending()`](#resolvepending) | Resolve a pending account lane using the engine’s nonce and outcome checks. |
| [`dispose()`](#dispose) | Release the engine. |

## Method details

### prepareQuery

Prepare the query-only form of a transaction.

```dart
Future<PreparedQueryTransaction> prepareQuery({
    required ChainId chainId,
    required Nonce nonce,
    required ResourceBoundsMapping resourceBounds,
  })
```

### finalize

Build the final transaction and calculate its signing hash.

```dart
Future<FinalizedTransaction> finalize({
    required ChainId chainId,
    required Nonce nonce,
    required ResourceBoundsMapping resourceBounds,
  })
```

### Transaction hash

`TransactionHasher.hash(transaction, chainId: chainId)` calculates the canonical hash for the selected chain. Supply `query: true` when hashing the query version used for signed estimation.

### estimateFee

Estimate fees for one or more prepared transactions.

```dart
Future<List<FeeEstimate>> estimateFee({
    required List<EstimatableTransactionV3> transactions,
    required BlockId blockId,
    Set<EstimateFeeFlag> flags = const {},
  })
```

### estimateMessageFee

Estimate the fee for an L1 handler message.

```dart
Future<MessageFeeEstimate> estimateMessageFee({
    required MessageFromL1 message,
    required BlockId blockId,
  })
```

### simulateTransactions

Run prepared transactions in simulation and inspect traces and fees.

```dart
Future<SimulationResult> simulateTransactions({
    required List<EstimatableTransactionV3> transactions,
    required BlockId blockId,
    Set<SimulationFlag> flags = const {},
  })
```

### prepare

Read the nonce and apply the fee policy and resource bounds.

```dart
Future<FinalizedTransaction> prepare(
    TransactionDraft draft, {
    TransactionOptions options = const TransactionOptions(),
    Signer? signer,
    SignatureEncoder? signatureEncoder,
  })
```

### sign

Use a signer and signature encoder to sign a finalized transaction.

```dart
Future<SignedTransaction> sign(
    FinalizedTransaction prepared, {
    required Signer signer,
    required SignatureEncoder signatureEncoder,
  })
```

### submit

Send a signed transaction to the RPC provider.

```dart
Future<SubmittedTransaction> submit(SignedTransaction signed)
```

### execute

Prepare, sign and submit through the engine’s coordinated account lane.

```dart
Future<SubmittedTransaction> execute(
    TransactionDraft draft, {
    required Signer signer,
    required SignatureEncoder signatureEncoder,
    TransactionOptions options = const TransactionOptions(),
    TransactionCancellation? cancellation,
  })
```

### track

Create a tracking handle from a known transaction hash.

```dart
SubmittedTransaction track(TransactionHash hash)
```

### status

Read the current transaction status.

```dart
Future<TransactionStatus> status()
```

### waitForReceipt

Poll for a receipt with the requested finality and cancellation options.

```dart
Future<TransactionReceiptWithBlockInfo> waitForReceipt({
    TransactionWaitOptions options = const TransactionWaitOptions(),
    TransactionCancellation? cancellation,
  })
```

### reconcile

Check whether the node recognizes a transaction with an uncertain outcome.

```dart
Future<SubmittedTransaction?> reconcile(TransactionHash hash)
```

### resolvePending

Resolve a pending account lane using the engine’s nonce and outcome checks.

Use this operation after independently confirming whether the original transaction was accepted. The [SDK reconciliation test](https://github.com/rukafe0x/starknet-dart-ffi/blob/main/packages/starknet/test/lifecycle_test.dart) exercises the recovery path through a controlled RPC peer.

```dart
Future<void> resolvePending(
    ContractAddress address,
    TransactionHash hash, {
    required bool accepted,
  })
```

### dispose

Release the engine.

```dart
Future<void> dispose()
```

See [Accounts](accounts.md) for account-managed execution and [Write Methods](write-methods.md) for sending externally signed transactions.

## Complete example

Follow [Getting Started](quickstart.md) to install the workspace tools. Run from the repository root.

```bash
dart run examples/dart_cli/bin/examples/transactions.dart
```

{{ dart-example:transactions }}

### Sample output

```text
Status: TransactionStatusAcceptedOnL2
...
Known submission found: true
Counter: 3
```

