# Write Methods

Submit signed v3 transactions with `RpcProvider`. The first example declares a Counter class, deploys an instance and increments it. The second deploys a new account.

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

## Prerequisites

Each example is a separate Dart program. Use a native Dart project with the SDK installed and set `STARKNET_SEPOLIA_RPC` to an HTTPS endpoint supporting JSON-RPC 0.10.2. Both examples check the chain ID and use the SDK's `OpenZeppelinAccountProfile` (Cairo Account 1.0.0). The network must support that exact account class. Compatibility with a live Sepolia deployment has not been verified.

> **Testnet only.** These programs submit transactions and spend test STRK. Use dedicated test keys supplied through your local environment as 64 hexadecimal digits without `0x`. Keep keys out of source files, shell history and logs. The development signer is unsuitable for production.

The account's `prepareDeclare()`, `prepareInvoke()` and `prepareDeployment()` methods call `estimateFee()` automatically when you omit resource bounds. They apply margins before signing. See [Transactions](transactions.md) for explicit estimation and [Accounts](accounts.md) for account setup.

Run one program at a time per account. Each program prints the locally calculated hash before sending, compares it with the RPC response and waits for successful execution. If submission is uncertain or a receipt times out, [check the transaction status and receipt](read-methods.md#gettransactionstatus) using the printed hash before trying again.

## Example 1 — Declare, deploy and invoke Counter

Counter starts at 1. Calling `increment()` adds one, and `get_current_count()` reads the value. Declaring the class makes its code available. The first invoke transaction asks the Universal Deployer Contract (UDC) to deploy an instance. The second calls `increment()` on that instance. Only account deployment uses `addDeployAccountTransaction()`.

1. Set `ACCOUNT_ADDRESS` and `ACCOUNT_KEY` for a funded account matching the profile above. If you need an account, start with [Example 2](#example-2-deploy-a-new-account).
2. Download the [Sierra class](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/contract2_Counter.contract_class.json) and [compiled CASM class](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/contract2_Counter.compiled_contract_class.json) into your working directory. Keep their original filenames.
3. Save the program as `counter.dart` and run `dart run counter.dart`. Each run reuses the class if already declared and deploys a new instance with a fresh salt. The program checks the UDC class before submitting.

```dart
import 'dart:async';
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

    // Counter starts at 1. increment() adds one. get_current_count() reads it.
    final artifact = await ContractArtifact.fromJson(
      sierra: await File('contract2_Counter.contract_class.json')
          .readAsString(),
      casm: await File('contract2_Counter.compiled_contract_class.json')
          .readAsString(),
      algorithm: CompiledClassHashAlgorithm.blake2s,
    );
    print('Counter class hash: ${artifact.classHash.toCanonicalHex()}');

    final udcAddress = ContractAddress.fromHex(
      '0x02ceed65a4bd731034c01113685c831b01c15d7d432f71afb1cf1634b53a2125',
    );
    final udcClass = await provider.getClassHashAt(
      blockId: BlockId.latest,
      contractAddress: udcAddress,
    );
    if (udcClass !=
        ClassHash.fromHex(
          '0x1b2df6d8861670d4a8ca4670433b2418d78169c2947f46dc614e69f333745c8',
        )) {
      throw StateError('Unexpected UDC class');
    }
    final udc = await Contract.fromAddress(
      address: udcAddress,
      provider: provider,
    );

    // 1. Declare only if the class is missing (RPC error 28).
    try {
      await provider.getClass(
        blockId: BlockId.latest,
        classHash: artifact.classHash,
      );
      print('Counter already declared');
    } on StarknetException catch (error) {
      if (error.kind != FailureKind.rpc || error.rpcCode != 28) rethrow;
      // Each prepare method estimates fees and sets resource bounds.
      final declareDraft = await account.prepareDeclare(
        contractClass: artifact.contractClass,
        compiledClassHash: artifact.compiledClassHash,
      );

      final declareBounds =
          declareDraft.request.transaction.common.resourceBounds;
      print(
        'Max gas units (L1, data, L2): ${declareBounds.l1Gas.maxAmount}, ${declareBounds.l1DataGas.maxAmount}, ${declareBounds.l2Gas.maxAmount}',
      );
      final declareSigned = await engine.sign(
        declareDraft,
        signer: signer,
        signatureEncoder: profile.encodeSignature,
      );
      print('Declaration hash: ${declareSigned.transactionHash}');
      final declareResult = await provider.addDeclareTransaction(
        declareSigned.transaction as BroadcastedDeclareTransactionV3,
      );
      if (declareResult.transactionHash != declareSigned.transactionHash ||
          declareResult.classHash != artifact.classHash) {
        throw StateError(
          'Unexpected Declaration response. Check the hash before retrying.',
        );
      }
      final declareReceipt = await engine
          .track(declareResult.transactionHash)
          .waitForReceipt();
      final declareExecution = declareReceipt.receipt;
      if (declareExecution is! TransactionReceiptDeclare ||
          declareExecution.value.executionResult is! ExecutionResultSucceeded) {
        throw StateError('Declaration did not succeed');
      }
      print('Declaration successful');
    }

    // 2. Invoke the Universal Deployer Contract (UDC).
    final salt = Felt.fromInt(DateTime.now().microsecondsSinceEpoch);
    print('Deployment salt: ${salt.toCanonicalHex()}');
    final constructor = Calldata([]);
    final address = await calculateContractAddress(
      salt: salt,
      classHash: artifact.classHash,
      constructorCalldata: constructor,
    );
    final deploy = await udc.prepareCall(
      'deploy_contract',
      arguments: [artifact.classHash, salt, false, constructor.values],
    );
    final deployDraft = await account.prepareInvoke([deploy]);

    final deployBounds = deployDraft.request.transaction.common.resourceBounds;
    print(
      'Max gas units (L1, data, L2): ${deployBounds.l1Gas.maxAmount}, ${deployBounds.l1DataGas.maxAmount}, ${deployBounds.l2Gas.maxAmount}',
    );
    final deploySigned = await engine.sign(
      deployDraft,
      signer: signer,
      signatureEncoder: profile.encodeSignature,
    );
    print('Deployment hash: ${deploySigned.transactionHash}');
    final deployResult = await provider.addInvokeTransaction(
      deploySigned.transaction as BroadcastedInvokeTransactionV3,
    );
    if (deployResult.transactionHash != deploySigned.transactionHash) {
      throw StateError(
        'Unexpected Deployment response. Check the hash before retrying.',
      );
    }
    final deployReceipt = await engine
        .track(deployResult.transactionHash)
        .waitForReceipt();
    final deployExecution = deployReceipt.receipt;
    if (deployExecution is! TransactionReceiptInvoke ||
        deployExecution.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Deployment did not succeed');
    }
    print('Deployment successful');

    final deployedClass = await provider.getClassHashAt(
      blockId: BlockId.latest,
      contractAddress: address,
    );
    if (deployedClass != artifact.classHash) {
      throw StateError('Wrong Counter class');
    }
    print('Counter address: ${address.toCanonicalHex()}');

    // 3. Read, increment and read again.
    final counter = Contract(
      address: address,
      abi: artifact.abi,
      provider: provider,
    );
    final readCount = await counter.prepareCall('get_current_count');
    final before = await provider.call(
      request: readCount,
      blockId: BlockId.latest,
    );
    print('Initial counter: ${before.single.toBigInt()}');
    final increment = await counter.prepareCall('increment');
    final incrementDraft = await account.prepareInvoke([increment]);

    final incrementBounds =
        incrementDraft.request.transaction.common.resourceBounds;
    print(
      'Max gas units (L1, data, L2): ${incrementBounds.l1Gas.maxAmount}, ${incrementBounds.l1DataGas.maxAmount}, ${incrementBounds.l2Gas.maxAmount}',
    );
    final incrementSigned = await engine.sign(
      incrementDraft,
      signer: signer,
      signatureEncoder: profile.encodeSignature,
    );
    print('Increment hash: ${incrementSigned.transactionHash}');
    final incrementResult = await provider.addInvokeTransaction(
      incrementSigned.transaction as BroadcastedInvokeTransactionV3,
    );
    if (incrementResult.transactionHash != incrementSigned.transactionHash) {
      throw StateError(
        'Unexpected Increment response. Check the hash before retrying.',
      );
    }
    final incrementReceipt = await engine
        .track(incrementResult.transactionHash)
        .waitForReceipt();
    final incrementExecution = incrementReceipt.receipt;
    if (incrementExecution is! TransactionReceiptInvoke ||
        incrementExecution.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Increment did not succeed');
    }
    print('Increment successful');

    final after = await provider.call(
      request: readCount,
      blockId: BlockId.latest,
    );
    print('Final counter: ${after.single.toBigInt()}');
    if (after.single.toBigInt() != before.single.toBigInt() + BigInt.one) {
      throw StateError('Expected a single increment');
    }
  } on StarknetException catch (error) {
    stderr.writeln(
      '${error.operation}: ${error.kind.name}, RPC ${error.rpcCode}, outcome ${error.submissionOutcome}',
    );
    exitCode = 1;
  } on TimeoutException {
    stderr.writeln('Receipt timeout. Check the printed hash before retrying.');
    exitCode = 1;
  } finally {
    await account?.dispose();
    await signer?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

### Expected output (abridged)

```text
Counter class hash: 0x...
Declaration successful
Deployment successful
Counter address: 0x...
Initial counter: 1
Increment successful
Final counter: 2
```

## Example 2 — Deploy a new account

Use a separate, persistent test key. The account address depends on the key, salt and account class. Changing any of them after funding can leave the funds at a different address.

1. Set `NEW_ACCOUNT_KEY` to a dedicated test key you have saved securely and `ACCOUNT_SALT` to a stable hexadecimal value such as `0x1234`. Leave `DEPLOY_ACCOUNT` unset.
2. Save the program as `deploy_account.dart` and run `dart run deploy_account.dart`. It checks that the account class exists, prints the predicted address and exits without submitting.
3. Send test STRK to that address on Sepolia. Set `STRK_ADDRESS` to the verified STRK token contract address on the same network. The example calls its `balanceOf` entry point.
4. Keep the same key and salt, set `DEPLOY_ACCOUNT=yes` and run the program again. It compares the balance with the maximum fee in FRI before signing. Unset `DEPLOY_ACCOUNT` afterwards.

```dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final env = Platform.environment;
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

    // Derive the same address on both runs. Verify the class before funding.
    await provider.getClass(
      blockId: BlockId.latest,
      classHash: profile.classHash,
    );
    final publicKey = await signer.publicKey();
    print('Public key: ${publicKey.bytes.length} bytes');
    account = await Account.undeployed(
      engine: engine,
      profile: profile,
      signer: signer,
      chainId: chain,
      salt: Felt.fromHex(env['ACCOUNT_SALT']!),
    );
    print('Predicted address: ${account.address.toCanonicalHex()}');
    if (await account.isDeployed()) {
      print('Address already deployed. No transaction sent.');
      return;
    }
    if (env['DEPLOY_ACCOUNT'] != 'yes') {
      print('Fund this address with test STRK before continuing.');
      return;
    }

    // Read the STRK balance as a Cairo u256 (low and high 128-bit words).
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
    print('Available balance: $available FRI');
    if (available == BigInt.zero) {
      print('Insufficient funding. No transaction sent.');
      return;
    }

    // Estimate fees before signing. Include any tip in the maximum cost.
    final accountDraft = await account.prepareDeployment();
    final fields = accountDraft.request.transaction.common;
    final bounds = fields.resourceBounds;
    final maximum =
        bounds.l1Gas.maxAmount * bounds.l1Gas.maxPricePerUnit +
        bounds.l1DataGas.maxAmount * bounds.l1DataGas.maxPricePerUnit +
        bounds.l2Gas.maxAmount * (bounds.l2Gas.maxPricePerUnit + fields.tip);
    print('Maximum deployment fee: $maximum FRI');
    if (available < maximum) {
      print('Insufficient funding. No transaction sent.');
      return;
    }

    print(
      'Max gas units (L1, data, L2): ${bounds.l1Gas.maxAmount}, ${bounds.l1DataGas.maxAmount}, ${bounds.l2Gas.maxAmount}',
    );
    final accountSigned = await engine.sign(
      accountDraft,
      signer: signer,
      signatureEncoder: profile.encodeSignature,
    );
    print('Account deployment hash: ${accountSigned.transactionHash}');
    final accountResult = await provider.addDeployAccountTransaction(
      accountSigned.transaction as BroadcastedDeployAccountTransactionV3,
    );
    if (accountResult.transactionHash != accountSigned.transactionHash ||
        accountResult.contractAddress != account.address) {
      throw StateError(
        'Unexpected Account deployment response. Check the hash before retrying.',
      );
    }
    final accountReceipt = await engine
        .track(accountResult.transactionHash)
        .waitForReceipt();
    final accountExecution = accountReceipt.receipt;
    if (accountExecution is! TransactionReceiptDeployAccount ||
        accountExecution.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Account deployment did not succeed');
    }
    print('Account deployment successful');

    connected = await Account.connect(
      engine: engine,
      profile: profile,
      signer: signer,
      chainId: chain,
      address: accountResult.contractAddress,
    );
    print('Account signer verified at ${connected.address.toCanonicalHex()}');
  } on StarknetException catch (error) {
    stderr.writeln(
      '${error.operation}: ${error.kind.name}, RPC ${error.rpcCode}, outcome ${error.submissionOutcome}',
    );
    exitCode = 1;
  } on TimeoutException {
    stderr.writeln('Receipt timeout. Check the printed hash before retrying.');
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

### Expected output (abridged)

First run

```text
Predicted address: 0x...
Fund this address with test STRK before continuing.
```

After funding and opting in

```text
Predicted address: 0x...
Account deployment hash: 0x...
Account deployment successful
Account signer verified at 0x...
```

