# Typed Data (SNIP-12)

Create and sign typed messages with revision 0 or 1. The domain binds the chain and other context. Large JSON integers should use strings.

The example validates the original payload locally and on-chain, then verifies that changing the payload invalidates the signature locally.

## Methods

| Method | What it does |
| --- | --- |
| [`fromJson()`](#fromjson) | Load and validate an existing SNIP-12 JSON document. |
| [`create()`](#create) | Build typed data from a domain, field definitions and message values. |
| [`toJson()`](#tojson) | Return the original typed-data JSON. |
| [`typeHash()`](#typehash) | Hash the encoding of a named type. |
| [`domainHash()`](#domainhash) | Hash the domain fields. |
| [`structHash()`](#structhash) | Hash the primary message structure. |
| [`messageHash()`](#messagehash) | Calculate the final digest bound to an account address. |
| [`signTypedData()`](#signtypeddata) | Ask the account’s compatible signer to sign the message digest. |
| [`verifyTypedData()`](#verifytypeddata) | Verify locally or through the deployed account. |

## Method details

### fromJson

Load and validate an existing SNIP-12 JSON document.

```dart
static Future<TypedData> fromJson(String json)
```

### create

Build typed data from a domain, field definitions and message values.

```dart
static Future<TypedData> create({
    required TypedDataDomain domain,
    required Map<String, List<TypedDataField>> types,
    required String primaryType,
    required Map<String, Object?> message,
  })
```

### toJson

Return the original typed-data JSON.

```dart
String toJson()
```

### typeHash

Hash the encoding of a named type.

```dart
Future<Felt> typeHash(String name)
```

### domainHash

Hash the domain fields.

```dart
Future<Felt> domainHash()
```

### structHash

Hash the primary message structure.

```dart
Future<Felt> structHash()
```

### messageHash

Calculate the final digest bound to an account address.

```dart
Future<Felt> messageHash(ContractAddress account)
```

### signTypedData

Ask the account’s compatible signer to sign the message digest.

```dart
Future<Signature> signTypedData(TypedData data)
```

### verifyTypedData

Verify locally or through the deployed account.

```dart
Future<bool> verifyTypedData(
    TypedData data,
    Signature signature, {
    bool onChain = true,
  })
```

See [Accounts](accounts.md) for signer setup and [Outside Execution](outside-execution.md) for a typed authorization flow.

## Usage example

The first program runs offline. The second uses an existing account for signing and verification.

For online examples, set `STARKNET_SEPOLIA_RPC` to an HTTPS endpoint supporting JSON-RPC 0.10.2. Examples that sign use `ACCOUNT_ADDRESS` and `ACCOUNT_KEY` for a test account matching the SDK’s OpenZeppelin Cairo Account 1.0.0 profile. When a second signer is used, set `SECOND_ACCOUNT_ADDRESS` and `SECOND_ACCOUNT_KEY` too. Use hexadecimal test keys and keep them out of source files and logs. Live Sepolia compatibility remains unverified.

Save each program in a native Dart project with the SDK installed.

### Create and hash typed data

Build the same `Note` in revision 0 and revision 1. The domain identifies the application and chain. The message digest also binds the account address.

Save as `typed_data_1.dart` and run `dart run typed_data_1.dart`.

```dart
import 'package:starknet/starknet.dart';

Future<void> main() async {
  final chainId = ChainId.fromHex('0x534e5f5345504f4c4941');
  final account = ContractAddress.fromHex('0x1234');
  for (final revision in TypedDataRevision.values) {
    final data = await TypedData.create(
      domain: TypedDataDomain(
        name: 'Demo',
        version: '1',
        chainId: chainId,
        revision: revision,
      ),
      types: const {
        'Note': [TypedDataField('value', 'felt')],
      },
      primaryType: 'Note',
      message: {'value': '42'},
    );
    final parsed = await TypedData.fromJson(data.toJson());
    final digest = await parsed.messageHash(account);
    print('Revision: ${revision.name}');
    print('Type hash: ${await parsed.typeHash('Note')}');
    print('Domain hash: ${await parsed.domainHash()}');
    print('Struct hash: ${await parsed.structHash()}');
    print('Message hash: $digest');
    print('Round trip matches: ${digest == await data.messageHash(account)}');
  }
}
```

Illustrative output (abridged)

```text
Revision: legacy
Round trip matches: true
Revision: active
Round trip matches: true
```

### Sign and verify a message

Use a deployed account with a matching test signer. The example signs a demonstration message, then checks it locally and through a read-only account call.

Save as `typed_data_2.dart` and run `dart run typed_data_2.dart`.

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
    const revision = TypedDataRevision.active;
    final data = await TypedData.create(
      domain: TypedDataDomain(
        name: 'Demo',
        version: '1',
        chainId: chainId,
        revision: revision,
      ),
      types: const {
        'Note': [TypedDataField('value', 'felt')],
      },
      primaryType: 'Note',
      message: {'value': '42'},
    );
    final signature = await owner.signTypedData(data);
    print('Signature length: ${signature.bytes.length} bytes');
    print(
      'Local verification: ${await owner.verifyTypedData(data, signature, onChain: false)}',
    );
    print(
      'On-chain verification: ${await owner.verifyTypedData(data, signature, onChain: true)}',
    );
    final modified = await TypedData.fromJson(
      data.toJson().replaceFirst('"42"', '"43"'),
    );
    print(
      'Modified message accepted: ${await owner.verifyTypedData(modified, signature, onChain: false)}',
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
Signature length: 64 bytes
Local verification: true
On-chain verification: true
Modified message accepted: false
```

