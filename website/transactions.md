# Transactions

Use `TransactionEngine` to prepare, sign, submit and track Starknet v3 transactions. The SDK provides `InvokeV3Builder`, `DeclareV3Builder` and `DeployAccountV3Builder` for drafts.

The examples cover offline hashing, explicit estimation and simulation, manual and coordinated submission, tracking, and L1 message fee estimation.

## Transaction lifecycle

```text
Build draft → read nonce → estimate fees → set resource bounds
           → finalize and hash → sign → submit → track receipt
```

Use `prepare()`, `sign()` and `submit()` to inspect and sign each step explicitly. Use `execute()` to run those steps through the engine’s coordinated account lane.

## Transaction builders

A draft describes an operation before the engine applies the nonce and resource bounds. A query includes these fields in a form used for estimation and simulation. A finalized transaction has a broadcast digest ready to sign. A signed transaction carries the account signature. All three builders accept optional `V3Options` for fields such as the tip.

The following fragments show each constructor. Example 1 shows a full program.

```dart
final invoke = InvokeV3Builder(
  senderAddress: accountAddress,
  calldata: await profile.encodeCalls([counterIncrement]),
);

final declare = DeclareV3Builder(
  senderAddress: accountAddress,
  contractClass: counterArtifact.contractClass,
  compiledClassHash: counterArtifact.compiledClassHash,
);

final deploy = DeployAccountV3Builder(
  classHash: profile.classHash,
  salt: accountSalt,
  constructorCalldata: await profile.constructorCalldata(publicKey),
);
```

For the Counter artifacts and complete submissions, see [Write Methods](write-methods.md). For funding and deploying an account through the high-level API, see [Accounts](accounts.md).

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

Use this operation after independently confirming the original outcome. See [Recover pending transactions](#advanced-recover-pending-transactions).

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

## Prerequisites

Save each complete program as its own file in a native Dart project that uses the SDK. Example 1 runs offline. For the online examples, set `STARKNET_SEPOLIA_RPC` to an HTTPS endpoint supporting JSON-RPC 0.10.2. The programs check the chain ID.

For Counter transactions, set `ACCOUNT_ADDRESS` and `ACCOUNT_KEY` for an account matching the SDK’s OpenZeppelin Cairo Account 1.0.0 profile. Supply the test key as 64 hexadecimal digits without `0x`. Set `COUNTER_ADDRESS` to a deployed Counter instance, such as the one in [Write Methods](write-methods.md#example-1-declare-deploy-and-invoke-counter).

> **Testnet only.** Submissions spend test STRK. Keep keys out of source files, logs, and shell history. Live Sepolia compatibility for the demonstrated account class and contracts remains unverified.

## Example 1 — Build and hash a transaction

This offline example uses illustrative addresses, a fixed nonce and fixed resource bounds. Query signing uses a different version from broadcast v3, so the same draft has two different digests. Use the query form for estimation and simulation.

Save as `hash_transaction.dart` and run `dart run hash_transaction.dart`.

```dart
import 'package:starknet/starknet.dart';

Future<void> main() async {
  final chainId = ChainId.fromHex('0x534e5f5345504f4c4941');
  final nonce = Nonce.fromHex('0x1');
  const profile = OpenZeppelinAccountProfile();
  final call = FunctionCall(
    contractAddress: ContractAddress.fromHex('0x5678'),
    entryPointSelector: await selectorFromName('increment'),
    calldata: [],
  );
  final draft = InvokeV3Builder(
    senderAddress: ContractAddress.fromHex('0x1234'),
    calldata: await profile.encodeCalls([call]),
  );
  final price = BigInt.from(10).pow(12);
  final l1 = ResourceBounds(
    maxAmount: BigInt.from(10000),
    maxPricePerUnit: price,
  );
  final bounds = ResourceBoundsMapping(
    l1Gas: l1,
    l1DataGas: l1,
    l2Gas: ResourceBounds(
      maxAmount: BigInt.from(50000000),
      maxPricePerUnit: price,
    ),
  );
  final query = await draft.prepareQuery(
    chainId: chainId,
    nonce: nonce,
    resourceBounds: bounds,
  );
  final finalTx = await draft.finalize(
    chainId: chainId,
    nonce: nonce,
    resourceBounds: bounds,
  );
  final queryHash = await TransactionHasher.hash(
    query.request.transaction,
    chainId: chainId,
    query: true,
  );
  final finalHash = await TransactionHasher.hash(
    finalTx.request.transaction,
    chainId: chainId,
  );
  print('Query hash: ${query.transactionHash.toCanonicalHex()}');
  print('Final hash: ${finalTx.transactionHash.toCanonicalHex()}');
  print('Calculated final hash: ${finalHash.toCanonicalHex()}');
  print(
    'Hashes match: ${queryHash == query.transactionHash && finalHash == finalTx.transactionHash}',
  );
  print('Query and final hashes differ: ${queryHash != finalHash}');
}
```

### Sample output (abridged)

```text
Query hash: 0x335bc5d516a6c5d120e26dddb20eeb8a4a922b98aed09b71f83607f820d574a
Final hash: 0x188bac554d0c824add414a7f4b9b48591ed44585ad217a6c2917cc40d76868e
Calculated final hash: 0x188bac554d0c824add414a7f4b9b48591ed44585ad217a6c2917cc40d76868e
Hashes match: true
Query and final hashes differ: true
```

## Example 2 — Estimate fees and simulate

This program builds and signs a query for Counter’s `increment()` function. The initial query bounds come from the engine integration test and are illustrative. Review them for your network. Both RPC requests use the same confirmed block and signed query. Estimation and simulation leave the chain and account nonce unchanged.

Save as `estimate_and_simulate.dart` and run `dart run estimate_and_simulate.dart`.

```dart
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final endpoint = Uri.parse(env['STARKNET_SEPOLIA_RPC']!);
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  StarkSigner? signer;
  Account? account;
  try {
    final chainId = await provider.chainId();
    if (chainId != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final key = env['ACCOUNT_KEY'] ?? '';
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(key)) {
      throw ArgumentError('Expected a 64-digit test key without 0x');
    }
    final bytes = Uint8List.fromList(Felt.fromHex(key).bytes);
    signer = await StarkSigner.importKey(bytes);
    const profile = OpenZeppelinAccountProfile();
    account = await Account.connect(
      engine: engine,
      address: ContractAddress.fromHex(env['ACCOUNT_ADDRESS']!),
      profile: profile,
      signer: signer,
      chainId: chainId,
    );
    final counter = await Contract.fromAddress(
      address: ContractAddress.fromHex(env['COUNTER_ADDRESS']!),
      provider: provider,
    );
    final call = await counter.prepareCall('increment');
    final draft = InvokeV3Builder(
      senderAddress: account.address,
      calldata: await profile.encodeCalls([call]),
    );
    final head = await provider.blockHashAndNumber();
    final blockId = BlockId.hash(head.blockHash);
    final nonce = await provider.getNonce(
      blockId: blockId,
      contractAddress: account.address,
    );
    final price = BigInt.from(10).pow(12);
    final l1 = ResourceBounds(
      maxAmount: BigInt.from(10000),
      maxPricePerUnit: price,
    );
    final bounds = ResourceBoundsMapping(
      l1Gas: l1,
      l1DataGas: l1,
      l2Gas: ResourceBounds(
        maxAmount: BigInt.from(50000000),
        maxPricePerUnit: price,
      ),
    );
    final query = await draft.prepareQuery(
      chainId: chainId,
      nonce: nonce,
      resourceBounds: bounds,
    );
    final signature = profile.encodeSignature(
      query.request,
      await signer.sign(query.request),
    );
    final transaction = query.forEstimation(signature);
    final fees = await provider.estimateFee(
      transactions: [transaction],
      blockId: blockId,
    );
    final fee = fees.single;
    print('Fee: ${fee.overallFee} ${fee.unit.name.toUpperCase()}');
    print('L1 gas: ${fee.l1GasConsumed} units at ${fee.l1GasPrice} per unit');
    print(
      'L1 data gas: ${fee.l1DataGasConsumed} units at ${fee.l1DataGasPrice} per unit',
    );
    print('L2 gas: ${fee.l2GasConsumed} units at ${fee.l2GasPrice} per unit');

    final simulation = await provider.simulateTransactions(
      transactions: [transaction],
      blockId: blockId,
    );
    print('Simulated transactions: ${simulation.transactions.length}');
    final result = simulation.transactions.single;
    print(
      'Simulation fee: ${result.fee.overallFee} ${result.fee.unit.name.toUpperCase()}',
    );
    final trace = result.trace;
    if (trace is! TransactionTraceInvoke) {
      throw StateError('Expected an invoke trace');
    }
    final execution = trace.value.executeInvocation;
    print('Simulation execution: ${execution.runtimeType}');
    if (execution is ExecuteInvocationReverted) {
      throw StateError('Simulation reverted');
    }
  } on StarknetException catch (error) {
    stderr.writeln(
      '${error.operation}: ${error.kind.name}, RPC ${error.rpcCode}',
    );
    exitCode = 1;
  } finally {
    await account?.dispose();
    await signer?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

### Sample output (abridged)

```text
Fee: 1110976000000000 FRI
Simulated transactions: 1
Simulation execution: ExecuteInvocationSuccess
```

## Example 3 — Prepare, sign and submit

Preparation estimates fees, selects a nonce, and applies the fee policy. The default run prints the digest and bounds. Set `SUBMIT_TRANSACTION=yes` to sign and submit, then check the receipt and read Counter again. Use a Counter you control and avoid concurrent writes from this account. Detached preparation leaves nonce coordination to the caller.

Save as `submit_transaction.dart` and run `dart run submit_transaction.dart`.

```dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final endpoint = Uri.parse(env['STARKNET_SEPOLIA_RPC']!);
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  StarkSigner? signer;
  Account? account;
  try {
    final chainId = await provider.chainId();
    if (chainId != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final key = env['ACCOUNT_KEY'] ?? '';
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(key)) {
      throw ArgumentError('Expected a 64-digit test key without 0x');
    }
    final bytes = Uint8List.fromList(Felt.fromHex(key).bytes);
    signer = await StarkSigner.importKey(bytes);
    const profile = OpenZeppelinAccountProfile();
    account = await Account.connect(
      engine: engine,
      address: ContractAddress.fromHex(env['ACCOUNT_ADDRESS']!),
      profile: profile,
      signer: signer,
      chainId: chainId,
    );
    final counter = await Contract.fromAddress(
      address: ContractAddress.fromHex(env['COUNTER_ADDRESS']!),
      provider: provider,
    );
    final call = await counter.prepareCall('increment');
    final draft = InvokeV3Builder(
      senderAddress: account.address,
      calldata: await profile.encodeCalls([call]),
    );
    final prepared = await engine.prepare(
      draft,
      options: TransactionOptions(
        chainId: chainId,
        signQuery: profile.requiresQuerySignature(AccountOperation.invoke),
      ),
      signer: signer,
      signatureEncoder: profile.encodeSignature,
    );
    print('Prepared hash: ${prepared.transactionHash}');
    final bounds = prepared.request.transaction.common.resourceBounds;
    for (final (name, gas) in [
      ('L1', bounds.l1Gas),
      ('L1 data', bounds.l1DataGas),
      ('L2', bounds.l2Gas),
    ]) {
      print(
        '$name: ${gas.maxAmount} units at ${gas.maxPricePerUnit} FRI per unit',
      );
    }
    if (env['SUBMIT_TRANSACTION'] != 'yes') return;

    final readCount = await counter.prepareCall('get_current_count');
    final before = (await provider.call(
      request: readCount,
      blockId: BlockId.latest,
    )).single.toBigInt();
    print('Initial counter: $before');
    final signed = await engine.sign(
      prepared,
      signer: signer,
      signatureEncoder: profile.encodeSignature,
    );
    print('Signed hash: ${signed.transactionHash}');
    final submitted = await engine.submit(signed);
    print('Submitted hash: ${submitted.transactionHash}');
    final receipt = await submitted.waitForReceipt();
    final tx = receipt.receipt;
    if (tx is! TransactionReceiptInvoke ||
        tx.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Increment did not succeed');
    }
    print('Execution successful');
    final after = (await provider.call(
      request: readCount,
      blockId: BlockId.latest,
    )).single.toBigInt();
    print('Final counter: $after');
    if (after != before + BigInt.one) {
      throw StateError('Expected one increment');
    }
  } on UncertainSubmission catch (error) {
    stderr.writeln(
      'Submission uncertain. Check ${error.transactionHash} before retrying.',
    );
    exitCode = 1;
  } on TimeoutException {
    stderr.writeln('Receipt timeout. Check the printed hash before retrying.');
    exitCode = 1;
  } on StarknetException catch (error) {
    stderr.writeln(
      '${error.operation}: ${error.kind.name}, RPC ${error.rpcCode}',
    );
    exitCode = 1;
  } finally {
    await account?.dispose();
    await signer?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

### Sample output (abridged)

```text
Initial counter: 1
Submitted hash: 0x...
Execution successful
Final counter: 2
```

## Example 4 — Execute and track transactions

Set `TRANSACTION_HASH` to track an existing transaction using only the endpoint. Alternatively, set `EXECUTE_TRANSACTION=yes` to send a Counter increment with the configured signer. The engine coordinates nonce selection within the same engine for that account. With neither variable set, the program prints instructions. If the node cannot find the transaction, the outcome remains uncertain.

Save as `execute_and_track.dart` and run `dart run execute_and_track.dart`.

```dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final existingHash = env['TRANSACTION_HASH'];
  final execute = env['EXECUTE_TRANSACTION'] == 'yes';
  if (existingHash != null && execute) {
    throw ArgumentError('Choose tracking or execution');
  }
  if (existingHash == null && !execute) {
    print(
      'Set TRANSACTION_HASH to track or EXECUTE_TRANSACTION=yes to submit.',
    );
    return;
  }
  final endpoint = Uri.parse(env['STARKNET_SEPOLIA_RPC']!);
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  StarkSigner? signer;
  Account? account;
  try {
    final chainId = await provider.chainId();
    if (chainId != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    TransactionHash hash;
    if (existingHash != null) {
      hash = TransactionHash.fromHex(existingHash);
    } else {
      final key = env['ACCOUNT_KEY'] ?? '';
      if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(key)) {
        throw ArgumentError('Expected a 64-digit test key without 0x');
      }
      final bytes = Uint8List.fromList(Felt.fromHex(key).bytes);
      signer = await StarkSigner.importKey(bytes);
      const profile = OpenZeppelinAccountProfile();
      account = await Account.connect(
        engine: engine,
        address: ContractAddress.fromHex(env['ACCOUNT_ADDRESS']!),
        profile: profile,
        signer: signer,
        chainId: chainId,
      );
      final counter = await Contract.fromAddress(
        address: ContractAddress.fromHex(env['COUNTER_ADDRESS']!),
        provider: provider,
      );
      final call = await counter.prepareCall('increment');
      final draft = InvokeV3Builder(
        senderAddress: account.address,
        calldata: await profile.encodeCalls([call]),
      );
      try {
        final submitted = await engine.execute(
          draft,
          signer: signer,
          signatureEncoder: profile.encodeSignature,
          options: TransactionOptions(
            chainId: chainId,
            signQuery: profile.requiresQuerySignature(AccountOperation.invoke),
          ),
        );
        hash = submitted.transactionHash;
      } on UncertainSubmission catch (error) {
        hash = error.transactionHash;
        print('Submission uncertain. Checking $hash.');
      }
    }

    print('Transaction hash: $hash');
    final tracked = engine.track(hash);
    final recognized = await engine.reconcile(hash);
    if (recognized == null) {
      print(
        'Transaction outcome remains uncertain. Check the hash before retrying.',
      );
      return;
    }
    print('Status: ${(await tracked.status()).runtimeType}');
    final receipt = await tracked.waitForReceipt();
    final (finality, execution) = switch (receipt.receipt) {
      TransactionReceiptInvoke(:final value) => (
        value.finalityStatus,
        value.executionResult,
      ),
      TransactionReceiptDeclare(:final value) => (
        value.finalityStatus,
        value.executionResult,
      ),
      TransactionReceiptDeploy(:final value) => (
        value.finalityStatus,
        value.executionResult,
      ),
      TransactionReceiptDeployAccount(:final value) => (
        value.finalityStatus,
        value.executionResult,
      ),
      TransactionReceiptL1Handler(:final value) => (
        value.finalityStatus,
        value.executionResult,
      ),
    };
    print('Finality: ${finality.name}');
    print('Execution result: ${execution.runtimeType}');
    if (execution is! ExecutionResultSucceeded) exitCode = 1;
  } on TimeoutException {
    stderr.writeln('Receipt timeout. Check the printed hash before retrying.');
    exitCode = 1;
  } on StarknetException catch (error) {
    stderr.writeln(
      '${error.operation}: ${error.kind.name}, RPC ${error.rpcCode}',
    );
    exitCode = 1;
  } finally {
    await account?.dispose();
    await signer?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

### Sample output (abridged)

```text
Transaction hash: 0x...
Finality: acceptedOnL2
Execution result: ExecutionResultSucceeded
```

## Example 5 — Estimate L1 message fees

Set `L2_RECEIVER_ADDRESS` to a deployed contract exposing `handle_message_from_l1(from_address, count)`. This example models an illustrative Ethereum sender and a payload containing the count `2`. The RPC simulates delivery and returns a fee in WEI. The program needs only an endpoint and receiver address.

Use the L2 Receiver [Cairo source](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/src/l2_receiver.cairo), [Sierra artifact](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/l1_l2_receiver.contract_class.json) and [CASM artifact](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/l1_l2_receiver.compiled_contract_class.json) to prepare a compatible deployment.

Save as `estimate_message_fee.dart` and run `dart run estimate_message_fee.dart`.

```dart
import 'dart:io';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final endpoint = Uri.parse(env['STARKNET_SEPOLIA_RPC']!);
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  try {
    final chainId = await provider.chainId();
    if (chainId != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final message = MessageFromL1(
      fromAddress: BigInt.from(0x1234),
      toAddress: ContractAddress.fromHex(env['L2_RECEIVER_ADDRESS']!),
      selector: await selectorFromName('handle_message_from_l1'),
      payload: Calldata([Felt.fromInt(2)]),
    );
    final fee = await provider.estimateMessageFee(
      message: message,
      blockId: BlockId.latest,
    );
    print('Fee: ${fee.overallFee} ${fee.unit.name.toUpperCase()}');
    print('L1 gas: ${fee.l1GasConsumed} units at ${fee.l1GasPrice} per unit');
    print(
      'L1 data gas: ${fee.l1DataGasConsumed} units at ${fee.l1DataGasPrice} per unit',
    );
    print('L2 gas: ${fee.l2GasConsumed} units at ${fee.l2GasPrice} per unit');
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

### Sample output (abridged)

```text
Fee: 416810000000000 WEI
```

## Advanced — Recover pending transactions

Preserve the original hash after an uncertain submission. `reconcile(hash)` checks whether the node recognizes it. A null result or a receipt timeout leaves the outcome uncertain. Cancelling the local wait leaves the submitted transaction in flight.

Use `resolvePending()` only on the original engine while it holds the unresolved coordinated submission. Independently establish the outcome before releasing the lane. For example, after confirming acceptance by the chain, pass `accepted: true`.

```dart
await engine.resolvePending(accountAddress, transactionHash, accepted: true);
```

An accepted transaction can revert and still consume its nonce. Pass `accepted: false` only after independently confirming non-acceptance. Keep checking the original hash while the outcome is unknown. The [controlled lifecycle test](https://github.com/rukafe0x/starknet-dart-ffi/blob/main/packages/starknet/test/lifecycle_test.dart) exercises recovery without rebroadcasting the unresolved transaction.

