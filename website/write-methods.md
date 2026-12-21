# Write Methods

Submit signed v3 transactions with `RpcProvider`. The example loads the workspace’s pre-signed vectors and funds the account deployment address on its isolated Devnet.

Use the returned transaction hash to read the receipt and inspect the execution result.

See [write RPC coverage](write-rpc-compatibility.md) for compatibility and rejection details.

## Methods

| Method | What it does |
| --- | --- |
| [`addInvokeTransaction()`](#addinvoketransaction) | Submit a signed invoke transaction and return its hash. |
| [`addDeclareTransaction()`](#adddeclaretransaction) | Submit a signed Sierra declaration and return its transaction and class hashes. |
| [`addDeployAccountTransaction()`](#adddeployaccounttransaction) | Submit a signed account deployment and return its transaction hash and address. |

## Method details

### addInvokeTransaction

Submit a signed invoke transaction and return its hash.

```dart
Future<InvokeTransactionResult> addInvokeTransaction(
    BroadcastedInvokeTransactionV3 transaction,
  )
```

### addDeclareTransaction

Submit a signed Sierra declaration and return its transaction and class hashes.

```dart
Future<DeclareTransactionResult> addDeclareTransaction(
    BroadcastedDeclareTransactionV3 transaction,
  )
```

### addDeployAccountTransaction

Submit a signed account deployment and return its transaction hash and address.

```dart
Future<DeployAccountTransactionResult> addDeployAccountTransaction(
    BroadcastedDeployAccountTransactionV3 transaction,
  )
```

## Complete example

Follow [Getting Started](quickstart.md) to install the workspace tools. Run from the repository root.

```bash
dart run examples/dart_cli/bin/examples/write_methods.dart
```

{{ dart-example:write_methods }}

### Sample output

```text
Counter: 2
...
Declared class: 0x02828aff8455cb0eb2bc46f8c94b511ed699510b311447887637720297a7798f
```

