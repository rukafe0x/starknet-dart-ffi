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
Future<Signature> signTypedData(TypedDataSigningRequest request)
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

## Complete example

Follow [Getting Started](quickstart.md) to install the workspace tools. Run from the repository root.

```bash
dart run examples/dart_cli/bin/examples/typed_data.dart
```

{{ dart-example:typed_data }}

### Sample output

```text
Signature bytes: 64
Local verification passed
On-chain verification passed
Modified message rejected
```

