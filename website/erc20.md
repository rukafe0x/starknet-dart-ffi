# ERC-20

Use `ERC20` with the pinned MyToken fixture. Amounts are `Uint256` in base units.

Construct the wrapper with a `Contract` or use `fromAddress`. For writes, attach the submitting `Account`. The `prepare` methods return `FunctionCall` values for `Account.execute`.

## Methods

| Method | What it does |
| --- | --- |
| [`fromAddress()`](#fromaddress) | Load a deployed token ABI. |
| [`name()`](#name) | Read the token name. |
| [`symbol()`](#symbol) | Read the token symbol. |
| [`decimals()`](#decimals) | Read the display precision. |
| [`totalSupply()`](#totalsupply) | Read the total supply in base units. |
| [`balanceOf()`](#balanceof) | Read an address’s balance. |
| [`allowance()`](#allowance) | Read the spender’s remaining allowance from an owner. |
| [`approve()`](#approve) | Set a spender allowance. |
| [`transfer()`](#transfer) | Send tokens from the attached account. |
| [`transferFrom()`](#transferfrom) | Send tokens from an owner using the spender’s allowance. |
| [`prepareApprove()`](#prepareapprove) | Encode an approval call. |
| [`prepareTransfer()`](#preparetransfer) | Encode a transfer call. |
| [`prepareTransferFrom()`](#preparetransferfrom) | Encode a delegated transfer call. |

## Method details

### fromAddress

Load a deployed token ABI.

```dart
static Future<ERC20> fromAddress({
    required ContractAddress address,
    required RpcProvider provider,
    Account? account,
  })
```

### name

Read the token name.

```dart
Future<String> name()
```

### symbol

Read the token symbol.

```dart
Future<String> symbol()
```

### decimals

Read the display precision.

```dart
Future<int> decimals()
```

### totalSupply

Read the total supply in base units.

```dart
Future<Uint256> totalSupply()
```

### balanceOf

Read an address’s balance.

```dart
Future<Uint256> balanceOf(ContractAddress owner)
```

### allowance

Read the spender’s remaining allowance from an owner.

```dart
Future<Uint256> allowance(
    ContractAddress owner,
    ContractAddress spender,
  )
```

### approve

Set a spender allowance.

```dart
Future<SubmittedTransaction> approve(
    ContractAddress spender,
    Uint256 amount, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

### transfer

Send tokens from the attached account.

```dart
Future<SubmittedTransaction> transfer(
    ContractAddress recipient,
    Uint256 amount, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

### transferFrom

Send tokens from an owner using the spender’s allowance.

```dart
Future<SubmittedTransaction> transferFrom(
    ContractAddress owner,
    ContractAddress recipient,
    Uint256 amount, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

### prepareApprove

Encode an approval call.

```dart
Future<FunctionCall> prepareApprove(
    ContractAddress spender,
    Uint256 amount,
  )
```

### prepareTransfer

Encode a transfer call.

```dart
Future<FunctionCall> prepareTransfer(
    ContractAddress recipient,
    Uint256 amount,
  )
```

### prepareTransferFrom

Encode a delegated transfer call.

```dart
Future<FunctionCall> prepareTransferFrom(
    ContractAddress owner,
    ContractAddress recipient,
    Uint256 amount,
  )
```

See [Contract Interaction](contracts.md) for ABI calls and event decoding.

## Complete example

Follow [Getting Started](quickstart.md) to install the workspace tools. Run from the repository root.

```bash
dart run examples/dart_cli/bin/examples/erc20.dart
```

{{ dart-example:erc20 }}

### Sample output

```text
Recipient balance increased by 13
Final allowance is 7
```

