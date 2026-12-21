# Contract Interaction

The contract API uses Cairo ABI definitions to encode arguments and decode results. Reads need a provider and address. Invocations also need an authorized account.

Cairo integers use `int` or `BigInt`, field values use `Felt`, `u256` uses `Uint256`, byte arrays use `Uint8List`, structs use named maps and enums use `CairoEnum`. Lists represent arrays, spans and positional tuple values. Use `ContractArtifact.fromJson` with Sierra and CASM JSON, then declare the class before deploying.

## Methods

| Method | What it does |
| --- | --- |
| [`fromJson()`](#fromjson) | Read a Sierra ABI definition or contract artifact JSON. |
| [`fromArtifact()`](#fromartifact) | Load an ABI from a compiled contract artifact. |
| [`fromClass()`](#fromclass) | Read an ABI from the RPC result for a Sierra class. |
| [`fromAddress()`](#fromaddress) | Fetch and load the ABI for a deployed Cairo 1 contract. |
| [`encodeConstructor()`](#encodeconstructor) | Encode constructor inputs as calldata. |
| [`decodeResult()`](#decoderesult) | Decode raw RPC output using the selected function’s ABI. |
| [`prepareCall()`](#preparecall) | Encode a call with its destination, selector and calldata. |
| [`call()`](#call) | Run a read and decode the return values. |
| [`invoke()`](#invoke) | Submit a contract call through the attached account. |
| [`decodeEvent()`](#decodeevent) | Decode the keys and data of a matching event. |
| [`decodeEvents()`](#decodeevents) | Decode matching events from a receipt or RPC response. |
| [`deployContract()`](#deploycontract) | Submit deployment through the supported UDC. |
| [`waitForContract()`](#waitforcontract) | Verify the deployment receipt and deployed class before opening the contract. |

## Method details

### fromJson

Read a Sierra ABI definition or contract artifact JSON.

```dart
static Future<ContractAbi> fromJson(String json)
```

### fromArtifact

Load an ABI from a compiled contract artifact.

```dart
static Future<ContractAbi> fromArtifact(String json)
```

### fromClass

Read an ABI from the RPC result for a Sierra class.

```dart
static Future<ContractAbi> fromClass(ContractClass value)
```

### fromAddress

Fetch and load the ABI for a deployed Cairo 1 contract.

```dart
static Future<Contract> fromAddress({
    required ContractAddress address,
    required RpcProvider provider,
    Account? account,
    BlockId blockId = BlockId.latest,
  })
```

### encodeConstructor

Encode constructor inputs as calldata.

```dart
Future<Calldata> encodeConstructor([
    List<Object?> arguments = const [],
  ])
```

### decodeResult

Decode raw RPC output using the selected function’s ABI.

```dart
Future<List<Object?>> decodeResult(
    String function,
    Iterable<Felt> result,
  )
```

### prepareCall

Encode a call with its destination, selector and calldata.

```dart
Future<FunctionCall> prepareCall(
    String function, {
    List<Object?> arguments = const [],
  })
```

### call

Run a read and decode the return values.

```dart
Future<List<Object?>> call(
    String function, {
    List<Object?> arguments = const [],
    BlockId blockId = BlockId.latest,
  })
```

### invoke

Submit a contract call through the attached account.

```dart
Future<SubmittedTransaction> invoke(
    String function, {
    List<Object?> arguments = const [],
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

### decodeEvent

Decode the keys and data of a matching event.

```dart
Future<ContractEvent> decodeEvent(Object event)
```

### decodeEvents

Decode matching events from a receipt or RPC response.

```dart
Future<List<ContractEvent>> decodeEvents(Iterable<Object> events)
```

### deployContract

Submit deployment through the supported UDC.

```dart
Future<SubmittedContractDeployment> deployContract({
    required ContractArtifact artifact,
    required Felt salt,
    List<Object?> constructorArgs = const [],
    bool notFromZero = false,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

### waitForContract

Verify the deployment receipt and deployed class before opening the contract.

```dart
Future<Contract> waitForContract({
    TransactionWaitOptions options = const TransactionWaitOptions(),
    TransactionCancellation? cancellation,
  })
```

See [ERC-20](erc20.md) and [ERC-721](erc721.md) for typed token wrappers.

## Complete example

Follow [Getting Started](quickstart.md) to install the workspace tools. Run from the repository root.

```bash
dart run examples/dart_cli/bin/examples/smart_contracts.dart
```

{{ dart-example:smart_contracts }}

### Sample output

```text
Counter after: 4
...
Constructor event: openzeppelin::token::erc721::erc721::ERC721Component::Transfer
```

