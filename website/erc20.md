# ERC-20

Use `ERC20` with a compatible fungible token contract. Amounts are `Uint256` in base units.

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

## Usage example

The programs assume a deployed ERC-20 compatible with the SDK wrapper. The code comments list the entry points used in each example. Addresses and output are illustrative. Replace the endpoint and addresses with values from your network.

For online examples, set `STARKNET_SEPOLIA_RPC` to an HTTPS endpoint supporting JSON-RPC 0.10.2. Examples that sign use `ACCOUNT_ADDRESS` and `ACCOUNT_KEY` for a test account matching the SDK’s OpenZeppelin Cairo Account 1.0.0 profile. When a second signer is used, set `SECOND_ACCOUNT_ADDRESS` and `SECOND_ACCOUNT_KEY` too. Use hexadecimal test keys and keep them out of source files and logs. Live Sepolia compatibility remains unverified.

Save each program in a native Dart project with the SDK installed.

### Read token information

The read-only wrapper exposes metadata and balances. A token with 18 decimals represents one whole token as `10^18` base units.

Save as `erc20_1.dart` and run `dart run erc20_1.dart`.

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
    // ERC-20 entry points: name, symbol, decimals, total_supply, balance_of, allowance.
    final token = await ERC20.fromAddress(
      address: ContractAddress.fromHex(env['ERC20_ADDRESS'] ?? '0x1234'),
      provider: provider,
    );
    final owner = ContractAddress.fromHex(env['ACCOUNT_ADDRESS'] ?? '0x5678');
    final spender = ContractAddress.fromHex(
      env['SECOND_ACCOUNT_ADDRESS'] ?? '0x9012',
    );
    final decimals = await token.decimals();
    final unit = BigInt.from(10).pow(decimals);
    print('Name: ${await token.name()}');
    print('Symbol: ${await token.symbol()}');
    print('Decimals: $decimals');
    print('Supply in base units: ${(await token.totalSupply()).toBigInt()}');
    final balance = (await token.balanceOf(owner)).toBigInt();
    print(
      'Balance: ${balance ~/ unit} whole tokens and ${balance % unit} base units',
    );
    print(
      'Allowance in base units: ${(await token.allowance(owner, spender)).toBigInt()}',
    );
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
Name: MyToken
Symbol: MTK
Decimals: 18
Supply in base units: 1000000000000000000000000
Balance: 500 whole tokens and 0 base units
Allowance in base units: 100000000000000000000
```

### Transfer tokens

Inspect the prepared call first. Set `TRANSFER_ERC20=yes` with the sender credentials to send 25 tokens to `SECOND_ACCOUNT_ADDRESS`.

Save as `erc20_2.dart` and run `dart run erc20_2.dart`.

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
    // ERC-20 entry points: decimals, balance_of, transfer.
    if (env['TRANSFER_ERC20'] == 'yes') {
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
    }
    final token = await ERC20.fromAddress(
      address: ContractAddress.fromHex(env['ERC20_ADDRESS'] ?? '0x1234'),
      provider: provider,
      account: owner,
    );
    final sender = ContractAddress.fromHex(env['ACCOUNT_ADDRESS'] ?? '0x5678');
    final recipient = ContractAddress.fromHex(
      env['SECOND_ACCOUNT_ADDRESS'] ?? '0xabcd',
    );
    final unit = BigInt.from(10).pow(await token.decimals());
    final amount = Uint256.fromBigInt(BigInt.from(25) * unit);
    final initial = (await token.balanceOf(sender)).toBigInt();
    final initialRecipient = (await token.balanceOf(recipient)).toBigInt();
    final call = await token.prepareTransfer(recipient, amount);
    print('Transfer calldata: ${call.calldata.values}');
    print('Initial sender whole tokens: ${initial ~/ unit}');
    if (env['TRANSFER_ERC20'] != 'yes') return;
    final submitted = await token.transfer(recipient, amount);
    print('Transaction hash: ${submitted.transactionHash}');
    final submittedReceipt = (await submitted.waitForReceipt()).receipt;
    if (submittedReceipt is! TransactionReceiptInvoke ||
        submittedReceipt.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Transaction did not succeed');
    }
    final updated = (await token.balanceOf(sender)).toBigInt();
    final received = (await token.balanceOf(recipient)).toBigInt();
    print('Final sender whole tokens: ${updated ~/ unit}');
    print(
      'Recipient whole tokens received: ${(received - initialRecipient) ~/ unit}',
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
Initial sender whole tokens: 500
Transaction hash: 0x...
Final sender whole tokens: 475
Recipient whole tokens received: 25
```

### Approve and transfer as a spender

The owner signs the approval. The spender signs `transferFrom()` and receives 30 of the 100 approved tokens. Use a test pair with zero starting allowance and set `EXECUTE_ERC20_ALLOWANCE=yes` to submit. To revoke the remainder, have the owner approve an amount of zero.

Save as `erc20_3.dart` and run `dart run erc20_3.dart`.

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
  Account? other;
  StarkSigner? otherSigner;
  try {
    final chainId = await provider.chainId();
    if (chainId != ChainId.fromHex('0x534e5f5345504f4c4941')) {
      throw StateError('Expected Starknet Sepolia');
    }
    // ERC-20 entry points: decimals, allowance, approve, transfer_from.
    if (env['EXECUTE_ERC20_ALLOWANCE'] == 'yes') {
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
    }
    final token = await ERC20.fromAddress(
      address: ContractAddress.fromHex(env['ERC20_ADDRESS'] ?? '0x1234'),
      provider: provider,
      account: owner,
    );
    final source = ContractAddress.fromHex(env['ACCOUNT_ADDRESS'] ?? '0x5678');
    final spender = ContractAddress.fromHex(
      env['SECOND_ACCOUNT_ADDRESS'] ?? '0x9012',
    );
    final unit = BigInt.from(10).pow(await token.decimals());
    final approval = Uint256.fromBigInt(BigInt.from(100) * unit);
    final amount = Uint256.fromBigInt(BigInt.from(30) * unit);
    final approve = await token.prepareApprove(spender, approval);
    final transfer = await token.prepareTransferFrom(source, spender, amount);
    print('Approval calldata: ${approve.calldata.values}');
    print('Delegated transfer calldata: ${transfer.calldata.values}');
    if (env['EXECUTE_ERC20_ALLOWANCE'] != 'yes') return;
    if ((await token.allowance(source, spender)).toBigInt() != BigInt.zero) {
      throw StateError('Use a test pair with zero starting allowance');
    }
    final delegated = ERC20(
      await Contract.fromAddress(
        address: token.contract.address,
        provider: provider,
        account: other,
      ),
    );
    final approved = await token.approve(spender, approval);
    print('Transaction hash: ${approved.transactionHash}');
    final approvedReceipt = (await approved.waitForReceipt()).receipt;
    if (approvedReceipt is! TransactionReceiptInvoke ||
        approvedReceipt.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Transaction did not succeed');
    }
    print(
      'Approved whole tokens: ${(await token.allowance(source, spender)).toBigInt() ~/ unit}',
    );
    final transferred = await delegated.transferFrom(source, spender, amount);
    print('Transaction hash: ${transferred.transactionHash}');
    final transferredReceipt = (await transferred.waitForReceipt()).receipt;
    if (transferredReceipt is! TransactionReceiptInvoke ||
        transferredReceipt.value.executionResult is! ExecutionResultSucceeded) {
      throw StateError('Transaction did not succeed');
    }
    print(
      'Remaining whole tokens: ${(await token.allowance(source, spender)).toBigInt() ~/ unit}',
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
    await other?.dispose();
    await otherSigner?.dispose();
    await engine.dispose();
    await provider.dispose();
  }
}
```

Illustrative output (abridged)

```text
Approved whole tokens: 100
Transaction hash: 0x...
Remaining whole tokens: 70
```

