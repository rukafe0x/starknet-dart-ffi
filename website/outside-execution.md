# Outside Execution (SNIP-9)

Use the supported OpenZeppelin SNIP-9 v2 interface so one account can authorize a call and another can submit it. Choose a caller restriction and execution window explicitly.

The submitter pays the fee for executing an authorized call. Once the call succeeds, the consumed outside nonce prevents replay.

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

## Usage example

The first program runs offline. The second uses two accounts on the same chain.

For online examples, set `STARKNET_SEPOLIA_RPC` to an HTTPS endpoint supporting JSON-RPC 0.10.2. Examples that sign use `ACCOUNT_ADDRESS` and `ACCOUNT_KEY` for a test account matching the SDK’s OpenZeppelin Cairo Account 1.0.0 profile. When a second signer is used, set `SECOND_ACCOUNT_ADDRESS` and `SECOND_ACCOUNT_KEY` too. Use hexadecimal test keys and keep them out of source files and logs. Live Sepolia compatibility remains unverified.

Save each program in a native Dart project with the SDK installed.

### Construct and inspect an authorization

This offline example builds revision 1 typed data for a single Counter increment. The authorization binds the caller, the time window, the call, and the outside nonce. The outside nonce tracks use of the authorization separately from the submitter’s transaction nonce.

Save as `outside_execution_1.dart` and run `dart run outside_execution_1.dart`.

```dart
import 'package:starknet/starknet.dart';

Future<void> main() async {
  final author = ContractAddress.fromHex('0x1234');
  final chainId = ChainId.fromHex('0x534e5f5345504f4c4941');
  final request = OutsideExecution(
    caller: ContractAddress.fromHex('0x5678'),
    nonce: Felt.fromInt(42),
    executeAfter: BigInt.from(1700000000),
    executeBefore: BigInt.from(1700000600),
    calls: [
      FunctionCall(
        contractAddress: ContractAddress.fromHex('0xabcd'),
        entryPointSelector: await selectorFromName('increment'),
        calldata: [],
      ),
    ],
  );
  final data = await request.typedData(chainId);
  print(data.toJson());
  print('Authorization digest: ${await data.messageHash(author)}');
}
```

Illustrative output (abridged)

```text
Authorization digest: 0x...
```

### Authorize a second account to execute

Set `COUNTER_ADDRESS` and configure two distinct OpenZeppelin accounts. With `EXECUTE_OUTSIDE=yes`, the author signs a caller-bound authorization and the funded second account submits the call and pays the fee. The program checks the receipt and confirms that the authorization nonce was consumed.

Save as `outside_execution_2.dart` and run `dart run outside_execution_2.dart`.

```dart
import 'dart:io';
import 'dart:math';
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
  Account? other;
  StarkSigner? otherSigner;
  try {
    final chainId = await provider.chainId();
    if (chainId != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    if (env['EXECUTE_OUTSIDE'] != 'yes') {
      print('Set EXECUTE_OUTSIDE=yes to authorize and submit.');
      return;
    }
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
    final otherKey = env['SECOND_ACCOUNT_KEY']!;
    otherSigner = await StarkSigner.importKey(
      Uint8List.fromList(Felt.fromHex(otherKey).bytes),
    );
    other = await Account.connect(
      engine: engine,
      address: ContractAddress.fromHex(env['SECOND_ACCOUNT_ADDRESS']!),
      chainId: chainId,
      profile: const OpenZeppelinAccountProfile(),
      signer: otherSigner,
    );
    if (owner.address == other.address)
      throw StateError('Use two distinct accounts');
    final target = await Contract.fromAddress(
      provider: provider,
      address: ContractAddress.fromHex(env['COUNTER_ADDRESS']!),
    );
    final latest = await provider.getBlockWithTxHashes(blockId: BlockId.latest);
    if (latest is! MaybePreConfirmedBlockWithTxHashesBlock) {
      throw StateError('Expected a confirmed block');
    }
    final time = latest.value.timestamp;
    final random = Random.secure();
    // A 128-bit nonce fits within a felt.
    var value = BigInt.zero;
    for (var index = 0; index < 16; index++) {
      value = (value << 8) | BigInt.from(random.nextInt(256));
    }
    final nonce = Felt.fromBigInt(value);
    final request = OutsideExecution(
      caller: other.address,
      nonce: nonce,
      executeAfter: time > BigInt.zero ? time - BigInt.one : BigInt.zero,
      executeBefore: time + BigInt.from(600),
      calls: [await target.prepareCall('increment')],
    );
    final data = await request.typedData(chainId);
    if (!await owner.isOutsideExecutionNonceValid(nonce)) {
      throw StateError('Outside nonce unavailable');
    }
    final before = (await target.call('get_current_count')).single as BigInt;
    final signed = await owner.signOutsideExecution(request);
    if (!await owner.verifyTypedData(data, signed.signature, onChain: false)) {
      throw StateError('Invalid authorization signature');
    }
    final call = await signed.prepareCall();
    final submitted = await other.execute([call]);
    print('Transaction hash: ${submitted.transactionHash}');
    final submittedReceipt = (await submitted.waitForReceipt()).receipt;
    if (submittedReceipt is! TransactionReceiptInvoke ||
        submittedReceipt.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Transaction did not succeed');
    }
    final after = (await target.call('get_current_count')).single as BigInt;
    if (after != before + BigInt.one ||
        await owner.isOutsideExecutionNonceValid(nonce)) {
      throw StateError('Expected one increment and a consumed nonce');
    }
    print('Counter: $before to $after');
    print('Outside nonce consumed');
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
    await other?.dispose();
    await otherSigner?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

Illustrative output (abridged)

```text
Transaction hash: 0x...
Counter: 7 to 8
Outside nonce consumed
```

