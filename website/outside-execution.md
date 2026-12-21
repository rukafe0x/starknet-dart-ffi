# Outside Execution (SNIP-9)

Use the supported OpenZeppelin SNIP-9 v2 interface so one account can authorize a call and another can submit it. Choose a caller restriction and execution window explicitly.

The example binds the request to the second account, increments Counter, shows the consumed nonce and attempts to replay the signed request on the isolated node.

## Methods

| Method | What it does |
| --- | --- |
| [`typedData()`](#typeddata) | Build revision 1 typed data for the outside execution request. |
| [`isOutsideExecutionNonceValid()`](#isoutsideexecutionnoncevalid) | Check whether the authorizing account’s outside nonce is available. |
| [`signOutsideExecution()`](#signoutsideexecution) | Authorize the request with the owner account’s signer. |
| [`prepareCall()`](#preparecall) | Build the authenticated call for the submitting account. |
| [`execute()`](#execute) | Submit the prepared call using the other account. |

## Method details

### typedData

Build revision 1 typed data for the outside execution request.

```dart
Future<TypedData> typedData(ChainId chainId)
```

### isOutsideExecutionNonceValid

Check whether the authorizing account’s outside nonce is available.

```dart
Future<bool> isOutsideExecutionNonceValid(Felt nonce)
```

### signOutsideExecution

Authorize the request with the owner account’s signer.

```dart
Future<SignedOutsideExecution> signOutsideExecution(
    OutsideExecution request,
  )
```

### prepareCall

Build the authenticated call for the submitting account.

```dart
Future<FunctionCall> prepareCall()
```

### execute

Submit the prepared call using the other account.

```dart
Future<SubmittedTransaction> execute(
    List<FunctionCall> calls, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

See [Typed Data](typed-data.md) for the SNIP-12 message format.

## Complete example

Follow [Getting Started](quickstart.md) to install the workspace tools. Run from the repository root.

```bash
dart run examples/dart_cli/bin/examples/outside_execution.dart
```

{{ dart-example:outside_execution }}

### Sample output

```text
Counter: 2
Outside nonce consumed
Replay rejected: rpc
```

