# Accounts

Use `Account` to verify a signer, deploy an account, execute calls, declare a class or rotate a key. The account handles fee estimation, signing and submission. [Write Methods](write-methods.md) shows how to submit signed transactions directly with `RpcProvider`.

Jump to [verification](#example-1-connect-and-verify-an-account), [deployment](#example-2-deploy-a-new-account), [multicall](#example-3-execute-multiple-contract-calls), [declaration](#example-4-declare-a-contract-class) or [key rotation](#example-5-rotate-and-recover-account-keys).

## Methods

| Method | What it does |
| --- | --- |
| [`connect()`](#connect) | Connect an existing deployed account to a provider and signer. |
| [`undeployed()`](#undeployed) | Derive and prepare an account that has yet to be deployed. |
| [`prepareDeployment()`](#preparedeployment) | Prepare a deploy-account transaction for inspection or signing. |
| [`deploy()`](#deploy) | Submit an account deployment. |
| [`isDeployed()`](#isdeployed) | Check whether the account exists at the requested block. |
| [`prepareInvoke()`](#prepareinvoke) | Prepare a transaction containing one or more account calls. |
| [`execute()`](#execute) | Submit one or more calls in one account transaction. |
| [`prepareDeclare()`](#preparedeclare) | Prepare an account-authorized class declaration. |
| [`declare()`](#declare) | Submit a class declaration. |
| [`deployContract()`](#deploycontract) | Deploy a contract instance through the Universal Deployer Contract. |
| [`getPublicKey()`](#getpublickey) | Read the public key exposed by the OpenZeppelin account. |
| [`verifySigner()`](#verifysigner) | Validate the configured signer against the deployed account. |
| [`isValidSignature()`](#isvalidsignature) | Ask the deployed account to validate a digest and signature. |
| [`rotateKey()`](#rotatekey) | Submit OpenZeppelin key rotation and return a handle to track it. |
| [`reconcileKeyRotation()`](#reconcilekeyrotation) | Recover an in-progress rotation by its known transaction hash. |
| [`dispose()`](#dispose) | Release the account handle. |

## Method details

### connect

Connect an existing deployed account to a provider and signer.

```dart
static Future<Account> connect({
    required TransactionEngine engine,
    required ContractAddress address,
    required AccountProfile profile,
    required Signer signer,
    required ChainId chainId,
  })
```

### undeployed

Derive and prepare an account that has yet to be deployed.

```dart
static Future<Account> undeployed({
    required TransactionEngine engine,
    required AccountProfile profile,
    required Signer signer,
    required ChainId chainId,
    required Felt salt,
  })
```

### prepareDeployment

Prepare a deploy-account transaction for inspection or signing.

```dart
Future<FinalizedTransaction> prepareDeployment({
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
  })
```

### deploy

Submit an account deployment.

```dart
Future<SubmittedTransaction> deploy({
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

### isDeployed

Check whether the account exists at the requested block.

```dart
Future<bool> isDeployed({BlockId blockId = BlockId.latest})
```

### prepareInvoke

Prepare a transaction containing one or more account calls.

```dart
Future<FinalizedTransaction> prepareInvoke(
    List<FunctionCall> calls, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
  })
```

### execute

Submit one or more calls in one account transaction.

```dart
Future<SubmittedTransaction> execute(
    List<FunctionCall> calls, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

### prepareDeclare

Prepare an account-authorized class declaration.

```dart
Future<FinalizedTransaction> prepareDeclare({
    required SierraClassForSubmission contractClass,
    required ClassHash compiledClassHash,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
  })
```

### declare

Submit a class declaration.

```dart
Future<SubmittedTransaction> declare({
    required SierraClassForSubmission contractClass,
    required ClassHash compiledClassHash,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

### deployContract

Deploy an instance of a declared class with the Universal Deployer Contract. See the [Smart Contracts example](contracts.md#usage-example) for deployment and confirmation.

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

### getPublicKey

Read the public key exposed by the OpenZeppelin account.

```dart
Future<PublicKey> getPublicKey({BlockId blockId = BlockId.latest})
```

### verifySigner

Validate the configured signer against the deployed account.

```dart
Future<void> verifySigner()
```

### isValidSignature

Ask the deployed account to validate a digest and signature.

```dart
Future<bool> isValidSignature({
    required Felt hash,
    required Signature signature,
    BlockId blockId = BlockId.latest,
  })
```

### rotateKey

Submit OpenZeppelin key rotation and return a handle to track it.

```dart
Future<KeyRotation> rotateKey({
    required OwnershipAcceptanceSigner newSigner,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  })
```

### reconcileKeyRotation

Recover a pending rotation on the same engine using its transaction hash. A null result is inconclusive.

```dart
Future<KeyRotation?> reconcileKeyRotation({
    required TransactionHash transactionHash,
    required OwnershipAcceptanceSigner newSigner,
    TransactionCancellation? cancellation,
  })
```

### dispose

Release the account handle.

```dart
Future<void> dispose()
```

See [Transactions](transactions.md) for the transaction engine and [Outside Execution](outside-execution.md) for authorizing another account.

## Prerequisites

Each example is a separate native Dart program. Set `STARKNET_SEPOLIA_RPC` to an HTTPS endpoint supporting JSON-RPC 0.10.2. The examples check the Sepolia chain ID and use the exact OpenZeppelin Cairo Account 1.0.0 class supported by `OpenZeppelinAccountProfile`. Check that your network and account support it. Live Sepolia compatibility has not been verified.

- For an existing account, set `ACCOUNT_ADDRESS` and `ACCOUNT_KEY`. If you need an account, start with [Example 2](#example-2-deploy-a-new-account).
- Supply each test key through your local environment as 64 hexadecimal digits without `0x`. Keep keys out of source files, shell history and logs. Use disposable test accounts only.
- Start with all submission flags unset. Enable only the flag for the operation you intend to send, then unset it. Transactions spend test STRK. Run one program at a time per account.

The `prepare...` methods estimate fees and return a preview. They do not reserve a nonce. The submission methods prepare, sign and send in one step, so each program chooses one path per run. A preview hash may differ from the submitted hash. If a response is lost or a wait times out, [check the transaction receipt](read-methods.md#gettransactionreceipt) before trying again.

## Example 1 — Connect and verify an account

`Account.connect()` checks the account class and signer. You can repeat that check with `verifySigner()`. The last call asks the deployed account to validate a signature through a read-only RPC call. Compare this with [local signature verification](cryptography.md#example-2-signing-and-verification). Neither check submits a transaction.

Save as `connect.dart` and run `dart run connect.dart`.

```dart
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;

  final endpoint = Uri.parse(env['STARKNET_SEPOLIA_RPC']!);
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final key = env['ACCOUNT_KEY'] ?? '';
  if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(key)) {
    throw ArgumentError('Expected 64 hexadecimal digits without 0x');
  }

  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  const profile = OpenZeppelinAccountProfile();
  StarkSigner? signer;
  Account? account;

  try {
    final chain = await provider.chainId();
    if (chain != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final bytes = Uint8List(32);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = int.parse(key.substring(2 * i, 2 * i + 2), radix: 16);
    }
    signer = await StarkSigner.importKey(bytes);
    account = await Account.connect(
      engine: engine,
      profile: profile,
      signer: signer,
      chainId: chain,
      address: ContractAddress.fromHex(env['ACCOUNT_ADDRESS']!),
    );

    print('Account deployed: ${await account.isDeployed()}');
    final publicKey = await account.getPublicKey();
    print('Public key length: ${publicKey.bytes.length} bytes');

    // connect() already checked the signer. Repeat the check explicitly.
    await account.verifySigner();
    print('Signer verified');

    final digest = Felt.fromInt(42);
    final signature = await signer.signDigest(digest);
    final valid = await account.isValidSignature(
      hash: digest,
      signature: signature,
    );
    print('Signature valid: $valid');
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

### Sample output

```text
Account deployed: true
Public key length: 32 bytes
Signer verified
Signature valid: true
```

## Example 2 — Deploy a new account

1. Set `NEW_ACCOUNT_KEY` to a dedicated test key you have saved securely and `ACCOUNT_SALT` to a stable hexadecimal value such as `0x1234`. Leave `PREVIEW_ONLY` and `DEPLOY_ACCOUNT` unset. Run once to get the predicted address.
2. Send test STRK to that address. Set `STRK_ADDRESS` to the verified STRK token contract on the same network. Keep the key and salt unchanged. The program caps the maximum fee at the available balance in FRI.
3. Set `PREVIEW_ONLY=yes` to inspect the deployment hash and resource bounds without submitting.
4. Unset `PREVIEW_ONLY` and set `DEPLOY_ACCOUNT=yes` to deploy. The program reconnects with the same signer after successful execution. Use that address and key as `ACCOUNT_ADDRESS` and `ACCOUNT_KEY` in the other examples.

Save as `deploy.dart` and run `dart run deploy.dart`.

```dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final submit = env['DEPLOY_ACCOUNT'] == 'yes';
  final preview = env['PREVIEW_ONLY'] == 'yes';
  if (submit && preview) {
    throw ArgumentError('Unset DEPLOY_ACCOUNT for preview mode');
  }
  final endpoint = Uri.parse(env['STARKNET_SEPOLIA_RPC']!);
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final key = env['NEW_ACCOUNT_KEY'] ?? '';
  if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(key)) {
    throw ArgumentError('Expected 64 hexadecimal digits without 0x');
  }

  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  const profile = OpenZeppelinAccountProfile();
  StarkSigner? signer;
  Account? account;
  Account? connected;
  try {
    final chain = await provider.chainId();
    if (chain != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final bytes = Uint8List(32);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = int.parse(key.substring(2 * i, 2 * i + 2), radix: 16);
    }
    signer = await StarkSigner.importKey(bytes);

    // Check the class before sending any funds to the predicted address.
    await provider.getClass(
      blockId: BlockId.latest,
      classHash: profile.classHash,
    );
    account = await Account.undeployed(
      engine: engine,
      profile: profile,
      signer: signer,
      chainId: chain,
      salt: Felt.fromHex(env['ACCOUNT_SALT']!),
    );
    print('Predicted address: ${account.address.toCanonicalHex()}');
    if (await account.isDeployed()) {
      print('Already deployed. No transaction sent.');
      return;
    }
    if (!submit && !preview) {
      print('Fund this address with test STRK before continuing.');
      return;
    }

    final balance = await provider.call(
      blockId: BlockId.latest,
      request: FunctionCall(
        contractAddress: ContractAddress.fromHex(env['STRK_ADDRESS']!),
        entryPointSelector: await selectorFromName('balanceOf'),
        calldata: [account.address],
      ),
    );
    final [low, high] = balance;
    final available = low.toBigInt() + (high.toBigInt() << 128);
    print('Balance: $available FRI');
    if (available == BigInt.zero) {
      print('Insufficient funding. No transaction sent.');
      return;
    }
    final options = TransactionOptions(feePolicy: FeePolicy(maxFee: available));
    if (preview) {
      final prepared = await account.prepareDeployment(options: options);
      final bounds = prepared.request.transaction.common.resourceBounds;
      print('Preview hash: ${prepared.transactionHash}');
      // Each resource has a maximum quantity and price per unit.
      for (final (name, gas) in [
        ('L1', bounds.l1Gas),
        ('L1 data', bounds.l1DataGas),
        ('L2', bounds.l2Gas),
      ]) {
        print(
          '$name: ${gas.maxAmount} units at ${gas.maxPricePerUnit} FRI per unit',
        );
      }
      return;
    }

    final submitted = await account.deploy(options: options);
    print('Transaction hash: ${submitted.transactionHash}');
    final receipt = await submitted.waitForReceipt();
    final tx = receipt.receipt;
    if (tx is! TransactionReceiptDeployAccount ||
        tx.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Transaction did not succeed');
    }
    print('Execution successful');
    if (!await account.isDeployed()) throw StateError('Deployment not visible');
    connected = await Account.connect(
      engine: engine,
      profile: profile,
      signer: signer,
      chainId: chain,
      address: account.address,
    );
    print('Deployed and verified: ${connected.address.toCanonicalHex()}');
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
    await connected?.dispose();
    await account?.dispose();

    await signer?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

### Sample output (abridged)

On the first run

```text
Predicted address: 0x...
Fund this address with test STRK before continuing.
```

After funding and opting in

```text
Transaction hash: 0x...
Execution successful
Deployed and verified: 0x...
```

## Example 3 — Execute multiple contract calls

Set `COUNTER_ADDRESS` to the instance from [Write Methods](write-methods.md#example-1-declare-deploy-and-invoke-counter). Use a Counter you control so other calls do not change the count between reads.

The default run previews two calls to `increment()`. Set `EXECUTE_CALLS=yes` with `PREVIEW_ONLY` unset to submit both calls in one transaction with one signature and one nonce.

Save as `multicall.dart` and run `dart run multicall.dart`.

```dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final submit = env['EXECUTE_CALLS'] == 'yes';
  final preview = env['PREVIEW_ONLY'] == 'yes';
  if (submit && preview) {
    throw ArgumentError('Unset EXECUTE_CALLS for preview mode');
  }
  final endpoint = Uri.parse(env['STARKNET_SEPOLIA_RPC']!);
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final key = env['ACCOUNT_KEY'] ?? '';
  if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(key)) {
    throw ArgumentError('Expected 64 hexadecimal digits without 0x');
  }

  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  const profile = OpenZeppelinAccountProfile();
  StarkSigner? signer;
  Account? account;

  try {
    final chain = await provider.chainId();
    if (chain != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final bytes = Uint8List(32);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = int.parse(key.substring(2 * i, 2 * i + 2), radix: 16);
    }
    signer = await StarkSigner.importKey(bytes);
    account = await Account.connect(
      engine: engine,
      profile: profile,
      signer: signer,
      chainId: chain,
      address: ContractAddress.fromHex(env['ACCOUNT_ADDRESS']!),
    );

    final counter = await Contract.fromAddress(
      address: ContractAddress.fromHex(env['COUNTER_ADDRESS']!),
      provider: provider,
    );
    final readCount = await counter.prepareCall('get_current_count');
    final before = await provider.call(
      request: readCount,
      blockId: BlockId.latest,
    );
    final initial = before.single.toBigInt();
    print('Initial counter: $initial');

    final increment = await counter.prepareCall('increment');
    final calls = [increment, increment];
    print('Calls: ${calls.length}');
    if (!submit) {
      final prepared = await account.prepareInvoke(calls);
      final bounds = prepared.request.transaction.common.resourceBounds;
      print('Preview hash: ${prepared.transactionHash}');
      // Each resource has a maximum quantity and price per unit.
      for (final (name, gas) in [
        ('L1', bounds.l1Gas),
        ('L1 data', bounds.l1DataGas),
        ('L2', bounds.l2Gas),
      ]) {
        print(
          '$name: ${gas.maxAmount} units at ${gas.maxPricePerUnit} FRI per unit',
        );
      }
      return;
    }

    final submitted = await account.execute(calls);
    print('Transaction hash: ${submitted.transactionHash}');
    final receipt = await submitted.waitForReceipt();
    final tx = receipt.receipt;
    if (tx is! TransactionReceiptInvoke ||
        tx.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Transaction did not succeed');
    }
    print('Execution successful');
    final after = await provider.call(
      request: readCount,
      blockId: BlockId.latest,
    );
    final current = after.single.toBigInt();
    print('Final counter: $current');
    if (current != initial + BigInt.two) {
      throw StateError('Unexpected change. Check for other writers.');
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

### Sample output (submission)

```text
Initial counter: 2
Calls: 2
Transaction hash: 0x...
Execution successful
Final counter: 4
```

## Example 4 — Declare a contract class

Download the [Counter Sierra class](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/contract2_Counter.contract_class.json) and [compiled CASM class](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/contract2_Counter.compiled_contract_class.json) to your working directory. Keep the original filenames.

The program skips a class already declared on this network, including one declared in Write Methods. Otherwise it previews the declaration. Set `DECLARE_CONTRACT=yes` with `PREVIEW_ONLY` unset to submit. Declaring a class makes its code available. Use [deployContract()](contracts.md#deploycontract) to create an instance.

Save as `declare.dart` and run `dart run declare.dart`.

```dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final submit = env['DECLARE_CONTRACT'] == 'yes';
  final preview = env['PREVIEW_ONLY'] == 'yes';
  if (submit && preview) {
    throw ArgumentError('Unset DECLARE_CONTRACT for preview mode');
  }
  final endpoint = Uri.parse(env['STARKNET_SEPOLIA_RPC']!);
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final key = env['ACCOUNT_KEY'] ?? '';
  if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(key)) {
    throw ArgumentError('Expected 64 hexadecimal digits without 0x');
  }

  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  const profile = OpenZeppelinAccountProfile();
  StarkSigner? signer;
  Account? account;

  try {
    final chain = await provider.chainId();
    if (chain != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final bytes = Uint8List(32);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = int.parse(key.substring(2 * i, 2 * i + 2), radix: 16);
    }
    signer = await StarkSigner.importKey(bytes);
    account = await Account.connect(
      engine: engine,
      profile: profile,
      signer: signer,
      chainId: chain,
      address: ContractAddress.fromHex(env['ACCOUNT_ADDRESS']!),
    );

    final artifact = await ContractArtifact.fromJson(
      sierra: await File('contract2_Counter.contract_class.json')
          .readAsString(),
      casm: await File('contract2_Counter.compiled_contract_class.json')
          .readAsString(),
      algorithm: CompiledClassHashAlgorithm.blake2s,
    );
    print('Counter class hash: ${artifact.classHash.toCanonicalHex()}');
    try {
      await provider.getClass(
        blockId: BlockId.latest,
        classHash: artifact.classHash,
      );
      print('Already declared. No transaction sent.');
      return;
    } on StarknetException catch (error) {
      if (error.kind != FailureKind.rpc || error.rpcCode != 28) rethrow;
    }

    if (!submit) {
      final prepared = await account.prepareDeclare(
        contractClass: artifact.contractClass,
        compiledClassHash: artifact.compiledClassHash,
      );
      final bounds = prepared.request.transaction.common.resourceBounds;
      print('Preview hash: ${prepared.transactionHash}');
      // Each resource has a maximum quantity and price per unit.
      for (final (name, gas) in [
        ('L1', bounds.l1Gas),
        ('L1 data', bounds.l1DataGas),
        ('L2', bounds.l2Gas),
      ]) {
        print(
          '$name: ${gas.maxAmount} units at ${gas.maxPricePerUnit} FRI per unit',
        );
      }
      return;
    }

    final submitted = await account.declare(
      contractClass: artifact.contractClass,
      compiledClassHash: artifact.compiledClassHash,
    );
    print('Transaction hash: ${submitted.transactionHash}');
    final receipt = await submitted.waitForReceipt();
    final tx = receipt.receipt;
    if (tx is! TransactionReceiptDeclare ||
        tx.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Transaction did not succeed');
    }
    print('Execution successful');
    await provider.getClass(
      blockId: BlockId.latest,
      classHash: artifact.classHash,
    );
    print('Counter class verified');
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

### Sample output (repeat run)

```text
Counter class hash: 0x...
Already declared. No transaction sent.
```

## Example 5 — Rotate and recover account keys

> **Warning:** Rotation changes which key controls the account. Losing the replacement key can permanently lock you out. Use a disposable testnet account and securely preserve both keys until you have confirmed the outcome.

Set `ACCOUNT_KEY` to the current key and `NEW_ACCOUNT_KEY` to a different, securely saved test key. Run with `ROTATE_KEY` unset to verify the existing account without changing it. To rotate, unset `PREVIEW_ONLY` and set `ROTATE_KEY=yes`.

For an optional recovery demonstration, also set `DEMO_RECOVERY=yes` **before submitting**. Cancelling the local wait leaves the transaction in flight. The program resumes tracking the same hash with the same engine. A null result means the outcome is still unknown.

Save as `rotate.dart` and run `dart run rotate.dart`.

```dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
  final submit = env['ROTATE_KEY'] == 'yes';
  final preview = env['PREVIEW_ONLY'] == 'yes';
  if (submit && preview) {
    throw ArgumentError('Unset ROTATE_KEY for preview mode');
  }
  final endpoint = Uri.parse(env['STARKNET_SEPOLIA_RPC']!);
  if (endpoint.scheme != 'https') throw ArgumentError('Use HTTPS');
  final key = env['ACCOUNT_KEY'] ?? '';
  if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(key)) {
    throw ArgumentError('Expected 64 hexadecimal digits without 0x');
  }

  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );
  final engine = TransactionEngine(provider: provider);
  const profile = OpenZeppelinAccountProfile();
  StarkSigner? signer;
  Account? account;
  StarkSigner? replacement;
  try {
    final chain = await provider.chainId();
    if (chain != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    final bytes = Uint8List(32);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = int.parse(key.substring(2 * i, 2 * i + 2), radix: 16);
    }
    signer = await StarkSigner.importKey(bytes);
    account = await Account.connect(
      engine: engine,
      profile: profile,
      signer: signer,
      chainId: chain,
      address: ContractAddress.fromHex(env['ACCOUNT_ADDRESS']!),
    );

    if (!submit) {
      print('Rotation disabled. No transaction sent.');
      return;
    }
    final nextKey = env['NEW_ACCOUNT_KEY'] ?? '';
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(nextKey)) {
      throw ArgumentError('Expected a 64-digit replacement key without 0x');
    }
    final nextBytes = Uint8List(32);
    for (var i = 0; i < nextBytes.length; i++) {
      nextBytes[i] = int.parse(nextKey.substring(2 * i, 2 * i + 2), radix: 16);
    }
    replacement = await StarkSigner.importKey(nextBytes);
    final current = await account.getPublicKey();
    final next = await replacement.publicKey();
    if (current.bytes.join(',') == next.bytes.join(',')) {
      throw StateError('The replacement public key must be different');
    }

    var rotation = await account.rotateKey(newSigner: replacement);
    final hash = rotation.transactionHash;
    print('Rotation hash: $hash');
    if (env['DEMO_RECOVERY'] == 'yes') {
      // Interrupt local tracking only. The transaction has already been sent.
      try {
        await rotation.waitForReceipt(
          cancellation: TransactionCancellation()..cancel(),
        );
      } on TransactionCancelled {
        print('Local wait cancelled. Checking the same hash.');
        final recovered = await account.reconcileKeyRotation(
          transactionHash: hash,
          newSigner: replacement,
        );
        if (recovered == null) {
          stderr.writeln(
            'Rotation unresolved. Check the receipt before reconnecting.',
          );
          exitCode = 1;
          return;
        }
        rotation = recovered;
      }
    }

    final receipt = await rotation.waitForReceipt();
    final tx = receipt.receipt;
    if (tx is! TransactionReceiptInvoke ||
        tx.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Rotation did not succeed');
    }
    await account.verifySigner();
    if (!identical(account.signer, replacement)) {
      throw StateError('Replacement signer not installed');
    }
    print('New signer verified');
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
    await replacement?.dispose();
    await signer?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

### Sample output (recovery)

```text
Rotation hash: 0x...
Local wait cancelled. Checking the same hash.
New signer verified
```

The SDK installs the replacement signer only after verifying successful execution and the on-chain key. Unset both rotation flags after the run. Once confirmed, use the replacement key as `ACCOUNT_KEY`.

If the process restarts, the new engine has no pending rotation to reconcile. Check the original receipt and current public key, then reconnect with the confirmed owner. Do not submit another rotation to recover an uncertain result.

