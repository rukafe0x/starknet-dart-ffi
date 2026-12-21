# Cryptography

Use these local Starknet primitives without an RPC connection. The signer example uses a development-only scalar.

Use `Felt.fromInt` or `Felt.fromHex` to create field elements and `toBigInt` for exact output. `Uint256.fromBigInt` and `toCalldata` convert between a Dart integer and Cairo limbs.

## Methods

| Method | What it does |
| --- | --- |
| [`pedersen()`](#pedersen) | Hash two field elements with Pedersen. |
| [`pedersenHashMany()`](#pedersenhashmany) | Hash a sequence with Starknet’s Pedersen chaining convention. |
| [`pedersenBatch()`](#pedersenbatch) | Hash independent Pedersen pairs in one call. |
| [`poseidon()`](#poseidon) | Hash two field elements with Poseidon. |
| [`poseidonHashMany()`](#poseidonhashmany) | Hash a sequence using Starknet Poseidon. |
| [`poseidonBatch()`](#poseidonbatch) | Hash independent Poseidon pairs in one call. |
| [`starknetKeccak()`](#starknetkeccak) | Hash bytes to a Starknet field element. |
| [`selectorFromName()`](#selectorfromname) | Calculate an entry-point selector from its name. |
| [`calculateContractAddress()`](#calculatecontractaddress) | Derive an address from a salt, class hash, constructor calldata and optional deployer. |
| [`sierraClassHash()`](#sierraclasshash) | Calculate the class hash from a Sierra artifact. |
| [`compiledClassHash()`](#compiledclasshash) | Calculate a CASM hash using the specified algorithm. |
| [`generate()`](#generate) | Create a development Stark signer. |
| [`importKey()`](#importkey) | Initialize a development signer from a writable private-key buffer. |
| [`publicKey()`](#publickey) | Return the signer’s public key. |
| [`signDigest()`](#signdigest) | Sign a digest using the development signer. |
| [`verifyStarkSignature()`](#verifystarksignature) | Verify a Stark signature against a public key and digest. |
| [`dispose()`](#dispose) | Release the signer’s native resources. |

## Method details

### pedersen

Hash two field elements with Pedersen.

```dart
Future<Felt> pedersen(Felt a, Felt b)
```

### pedersenHashMany

Hash a sequence with Starknet’s Pedersen chaining convention.

```dart
Future<Felt> pedersenHashMany(List<Felt> values)
```

### pedersenBatch

Hash independent Pedersen pairs in one call.

```dart
Future<List<Felt>> pedersenBatch(List<(Felt, Felt)> pairs)
```

### poseidon

Hash two field elements with Poseidon.

```dart
Future<Felt> poseidon(Felt a, Felt b)
```

### poseidonHashMany

Hash a sequence using Starknet Poseidon.

```dart
Future<Felt> poseidonHashMany(List<Felt> values)
```

### poseidonBatch

Hash independent Poseidon pairs in one call.

```dart
Future<List<Felt>> poseidonBatch(List<(Felt, Felt)> pairs)
```

### starknetKeccak

Hash bytes to a Starknet field element.

```dart
Future<Felt> starknetKeccak(Uint8List data)
```

### selectorFromName

Calculate an entry-point selector from its name.

```dart
Future<EntryPointSelector> selectorFromName(String name)
```

### calculateContractAddress

Derive an address from a salt, class hash, constructor calldata and optional deployer.

```dart
Future<ContractAddress> calculateContractAddress({
  required Felt salt,
  required ClassHash classHash,
  required Calldata constructorCalldata,
  ContractAddress? deployer,
})
```

### sierraClassHash

Calculate the class hash from a Sierra artifact.

```dart
Future<ClassHash> sierraClassHash(String artifact)
```

### compiledClassHash

Calculate a CASM hash using the specified algorithm.

```dart
Future<ClassHash> compiledClassHash(
  String artifact, {
  required CompiledClassHashAlgorithm algorithm,
})
```

### generate

Create a development Stark signer.

```dart
static Future<StarkSigner> generate()
```

### importKey

Initialize a development signer from a writable private-key buffer.

```dart
static Future<StarkSigner> importKey(Uint8List bytes)
```

### publicKey

Return the signer’s public key.

```dart
Future<PublicKey> publicKey()
```

### signDigest

Sign a digest using the development signer.

```dart
Future<Signature> sign(SigningRequest request) => signDigest(request.digest)
```

### verifyStarkSignature

Verify a Stark signature against a public key and digest.

```dart
Future<bool> verifyStarkSignature(
  PublicKey key,
  Felt hash,
  Signature signature,
)
```

### dispose

Release the signer’s native resources.

```dart
Future<void> dispose()
```

See [Typed Data](typed-data.md) for signing structured messages.

## Complete example

Follow [Getting Started](quickstart.md) to install the workspace tools. Run from the repository root.

```bash
dart run examples/dart_cli/bin/examples/cryptography.dart
```

{{ dart-example:cryptography }}

### Sample output

```text
Generated key length: 32
Stark signature verified: true
```

