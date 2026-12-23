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

## Usage example

The following programs use a Counter contract for ABI, calls and deployment, and a token receipt for event decoding.

For online examples, set `STARKNET_SEPOLIA_RPC` to an HTTPS endpoint supporting JSON-RPC 0.10.2. Examples that sign use `ACCOUNT_ADDRESS` and `ACCOUNT_KEY` for a test account matching the SDK’s OpenZeppelin Cairo Account 1.0.0 profile. When a second signer is used, set `SECOND_ACCOUNT_ADDRESS` and `SECOND_ACCOUNT_KEY` too. Use hexadecimal test keys and keep them out of source files and logs. Live Sepolia compatibility remains unverified.

Save each program in a native Dart project with the SDK installed.

### Load a Cairo ABI

Download the pinned [Counter Sierra artifact](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/contract2_Counter.contract_class.json) into the working directory. The inline ABI shows a constructor accepting one field element. Counter itself takes no constructor arguments.

Save as `contracts_1.dart` and run `dart run contracts_1.dart`.

```dart
import 'dart:io';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final inline = await ContractAbi.fromJson('''
[
  {"type":"constructor","name":"constructor",
   "inputs":[{"name":"initial","type":"core::felt252"}]}
]
''');
  final words = await inline.encodeConstructor([Felt.fromInt(42)]);
  print(
    'Constructor calldata: ${words.values.map((word) => word.toBigInt()).toList()}',
  );

  final artifact = await File('contract2_Counter.contract_class.json')
      .readAsString();
  final abi = await ContractAbi.fromArtifact(artifact);
  final count = await abi.decodeResult('get_current_count', [Felt.fromInt(7)]);
  print('Decoded count: ${count.single}');
}
```

Illustrative output (abridged)

```text
Constructor calldata: [42]
Decoded count: 7
```

### Read and invoke Counter

Set `COUNTER_ADDRESS` to a Counter exposing `get_current_count()` and `increment()`. The default run reads and prepares the call. Set `INVOKE_CONTRACT=yes` and configure the account to submit an increment.

Save as `contracts_2.dart` and run `dart run contracts_2.dart`.

```dart
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final endpoint = Uri.parse(
    env['STARKNET_SEPOLIA_RPC'] ?? 'https://rpc.example.com',
  );
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  Account? owner;
  StarkSigner? ownerSigner;
  try {
    final chainId = await provider.chainId();
    if (chainId != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final address = ContractAddress.fromHex(env['COUNTER_ADDRESS']!);
    final classInfo = await provider.getClassAt(
      blockId: BlockId.latest,
      contractAddress: address,
    );
    final abi = await ContractAbi.fromClass(classInfo);
    final counter = await Contract.fromAddress(
      address: address,
      provider: provider,
    );
    print('Initial count: ${(await counter.call('get_current_count')).single}');

    final read = await counter.prepareCall('get_current_count');
    final raw = await provider.call(request: read, blockId: BlockId.latest);
    print(
      'Decoded count: ${(await abi.decodeResult('get_current_count', raw)).single}',
    );
    final increment = await counter.prepareCall('increment');
    print('Increment calldata: ${increment.calldata.values}');
    if (env['INVOKE_CONTRACT'] != 'yes') return;
    final ownerKey = env['ACCOUNT_KEY']!;
    ownerSigner = await StarkSigner.importKey(
      Uint8List.fromList(Felt.fromHex(ownerKey).bytes),
    );
    owner = await Account.connect(
      engine: engine,
      address: ContractAddress.fromHex(env['ACCOUNT_ADDRESS']!),
      chainId: chainId,
      profile: const OpenZeppelinAccountProfile(),
      signer: ownerSigner,
    );
    final writable = Contract(
      address: address,
      abi: abi,
      provider: provider,
      account: owner,
    );
    final submitted = await writable.invoke('increment');
    print('Transaction hash: ${submitted.transactionHash}');
    final submittedReceipt = (await submitted.waitForReceipt()).receipt;
    if (submittedReceipt is! TransactionReceiptInvoke ||
        submittedReceipt.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Transaction did not succeed');
    }
    print('Updated count: ${(await counter.call('get_current_count')).single}');
  } on UncertainSubmission catch (error) {
    stderr.writeln(
      'Check transaction ${error.transactionHash} before retrying.',
    );
    exitCode = 1;
  } on StarknetException catch (error) {
    stderr.writeln(
      '${error.operation}: ${error.kind.name}, RPC ${error.rpcCode}',
    );
    exitCode = 1;
  } finally {
    await owner?.dispose();
    await ownerSigner?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

Illustrative output (abridged)

```text
Initial count: 7
Decoded count: 7
Increment calldata: []
Transaction hash: 0x...
Updated count: 8
```

### Deploy a Counter instance

Save the [Sierra artifact](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/contract2_Counter.contract_class.json) and [CASM artifact](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/contract2_Counter.compiled_contract_class.json) under their original names. Set `DEPLOYMENT_SALT` to a fresh hexadecimal value for the new instance. Set `DEPLOY_CONTRACT=yes` to declare the class if needed and deploy through the Universal Deployer Contract. The declared class supplies the code and the salt helps select the instance address.

Save as `contracts_3.dart` and run `dart run contracts_3.dart`.

```dart
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final endpoint = Uri.parse(
    env['STARKNET_SEPOLIA_RPC'] ?? 'https://rpc.example.com',
  );
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  Account? owner;
  StarkSigner? ownerSigner;
  try {
    final chainId = await provider.chainId();
    if (chainId != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final artifact = await ContractArtifact.fromJson(
      sierra: await File('contract2_Counter.contract_class.json')
          .readAsString(),
      casm: await File('contract2_Counter.compiled_contract_class.json')
          .readAsString(),
      algorithm: CompiledClassHashAlgorithm.blake2s,
    );
    print('Class hash: ${artifact.classHash}');
    if (env['DEPLOY_CONTRACT'] != 'yes') return;
    final salt = Felt.fromHex(env['DEPLOYMENT_SALT']!);
    final ownerKey = env['ACCOUNT_KEY']!;
    ownerSigner = await StarkSigner.importKey(
      Uint8List.fromList(Felt.fromHex(ownerKey).bytes),
    );
    owner = await Account.connect(
      engine: engine,
      address: ContractAddress.fromHex(env['ACCOUNT_ADDRESS']!),
      chainId: chainId,
      profile: const OpenZeppelinAccountProfile(),
      signer: ownerSigner,
    );
    try {
      await provider.getClass(
        blockId: BlockId.latest,
        classHash: artifact.classHash,
      );
    } on StarknetException catch (error) {
      if (error.kind != FailureKind.rpc || error.rpcCode != 28) rethrow;
      final declared = await owner.declare(
        contractClass: artifact.contractClass,
        compiledClassHash: artifact.compiledClassHash,
      );
      print('Transaction hash: ${declared.transactionHash}');
      final declaredReceipt = (await declared.waitForReceipt()).receipt;
      if (declaredReceipt is! TransactionReceiptDeclare ||
          declaredReceipt.value.executionResult is! ExecutionResultSucceeded) {
        throw StateError('Transaction did not succeed');
      }
    }

    final deployment = await owner.deployContract(
      artifact: artifact,
      salt: salt,
    );
    print('Deployment hash: ${deployment.transaction.transactionHash}');
    final deployed = await deployment.waitForContract();
    print('Deployed Counter: ${deployed.address}');
    print(
      'Initial count: ${(await deployed.call('get_current_count')).single}',
    );
  } on UncertainSubmission catch (error) {
    stderr.writeln(
      'Check transaction ${error.transactionHash} before retrying.',
    );
    exitCode = 1;
  } on StarknetException catch (error) {
    stderr.writeln(
      '${error.operation}: ${error.kind.name}, RPC ${error.rpcCode}',
    );
    exitCode = 1;
  } finally {
    await owner?.dispose();
    await ownerSigner?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

Illustrative output (abridged)

```text
Class hash: 0x...
Deployment hash: 0x...
Deployed Counter: 0x...
Initial count: 1
```

### Decode events from a receipt

Set `ERC20_ADDRESS` and `TRANSACTION_HASH` to a token address and a known transfer hash. Event decoding uses the contract ABI and filters the receipt by the emitting address.

Save as `contracts_4.dart` and run `dart run contracts_4.dart`.

```dart
import 'dart:io';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final endpoint = Uri.parse(
    env['STARKNET_SEPOLIA_RPC'] ?? 'https://rpc.example.com',
  );
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  try {
    final chainId = await provider.chainId();
    if (chainId != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final token = await Contract.fromAddress(
      provider: provider,
      address: ContractAddress.fromHex(env['ERC20_ADDRESS'] ?? '0x1234'),
    );
    final hash = TransactionHash.fromHex(env['TRANSACTION_HASH'] ?? '0x5678');
    final receipt = (await provider.getTransactionReceipt(
      transactionHash: hash,
    )).receipt;
    if (receipt is! TransactionReceiptInvoke) {
      print('Expected a transfer invocation receipt.');
      return;
    }
    final events = receipt.value.events.where(
      (event) => event.fromAddress == token.address,
    );
    final decoded = await token.decodeEvents(events);
    print('Matching events: ${decoded.length}');
    if (events.isNotEmpty) {
      final first = await token.decodeEvent(events.first);
      print('Event: ${first.name}');
      print('Fields: ${first.fields}');
    }
  } on StarknetException catch (error) {
    stderr.writeln(
      '${error.operation}: ${error.kind.name}, RPC ${error.rpcCode}',
    );
    exitCode = 1;
  } finally {
    await provider.dispose();
  }
}
```

Illustrative output (abridged)

```text
Matching events: 1
Event: openzeppelin::token::erc20::erc20::ERC20Component::Transfer
```

