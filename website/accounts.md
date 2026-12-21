# Accounts

Use `Account` and `OpenZeppelinAccountProfile` to manage a development account. The main example funds and deploys an account, verifies its key, invokes Counter and declares a class.

The key rotation example cancels the local wait, resumes tracking with the known hash, and verifies the replacement signer.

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

Recover an in-progress rotation by its known transaction hash.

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

## Complete example

Follow [Getting Started](quickstart.md) to install the workspace tools. Run from the repository root.

```bash
dart run examples/dart_cli/bin/examples/accounts.dart
```

{{ dart-example:accounts }}

## Key rotation and recovery

```bash
dart run examples/dart_cli/bin/examples/key_rotation.dart
```

{{ dart-example:key_rotation }}

### Sample output

```text
Local wait cancelled. Recovering using the known hash.
New signer verified after recovery
```

