# Cryptography

Run these examples offline in a native Dart project with the SDK installed. Each program has its own `main()`. The first two need no input files. The third uses two compiled Counter files.

- [Hashing and selectors](#example-1-hashing-and-selectors)
- [Signing and verification](#example-2-signing-and-verification)
- [Contract hashes and addresses](#example-3-contract-hashes-and-addresses)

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

Initialize a development signer from a writable 32-byte private-key buffer. `importKey()` clears the supplied buffer, including when the import fails.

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
Future<Signature> signDigest(Felt digest)
```

The [transaction engine](transactions.md) uses `sign(SigningRequest)` when it supplies the digest as part of a prepared transaction.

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

## Example 1 — Hashing and selectors

The example starts with the numbers 10, 20 and 30. It also splits a `Uint256` into two 128-bit words in Cairo calldata order, low word first.

For both Pedersen and Poseidon, choose the operation based on the result you need.

- The two-input function hashes one pair.
- `HashMany` combines the entire sequence into one hash.
- `Batch` returns one hash per pair in input order. Sending all the pairs to Rust in one FFI call reduces calls across the Dart–Rust boundary.

Compare the first batch result with the hash of the first pair. The final two lines also match because the selector for `increment` is the Starknet Keccak hash of its UTF-8 bytes.

Save this program as `hashing.dart` and run `dart run hashing.dart`.

```dart
import 'dart:convert';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final a = Felt.fromInt(10);
  final b = Felt.fromHex('0x14');
  final c = Felt.fromInt(30);
  print('Felt: ${b.toCanonicalHex()} = ${b.toBigInt()}');

  final amount = Uint256.fromBigInt((BigInt.one << 128) + BigInt.from(10));
  final [low, high] = amount.toCalldata();
  print('Uint256 (low, high): ${low.toBigInt()}, ${high.toBigInt()}');

  final values = [a, b, c];
  final pairs = [(a, b), (b, c)];

  final pedersenPair = await pedersen(a, b);
  print('pedersen: ${pedersenPair.toCanonicalHex()}');

  final pedersenSequence = await pedersenHashMany(values);
  print('pedersenHashMany: ${pedersenSequence.toCanonicalHex()}');

  final pedersenResults = await pedersenBatch(pairs);
  for (final (index, hash) in pedersenResults.indexed) {
    print('pedersenBatch[$index]: ${hash.toCanonicalHex()}');
  }

  final poseidonPair = await poseidon(a, b);
  print('poseidon: ${poseidonPair.toCanonicalHex()}');

  final poseidonSequence = await poseidonHashMany(values);
  print('poseidonHashMany: ${poseidonSequence.toCanonicalHex()}');

  final poseidonResults = await poseidonBatch(pairs);
  for (final (index, hash) in poseidonResults.indexed) {
    print('poseidonBatch[$index]: ${hash.toCanonicalHex()}');
  }

  final hash = await starknetKeccak(utf8.encode('increment'));
  print('starknetKeccak: ${hash.toCanonicalHex()}');

  final selector = await selectorFromName('increment');
  print('selectorFromName: ${selector.toCanonicalHex()}');
}
```

### Sample output

```text
Felt: 0x14 = 20
Uint256 (low, high): 10, 1
pedersen: 0x194791558611599fe4ae0fcfa48f095659c90db18e54de86f2d2f547f7369bf
pedersenHashMany: 0x58af5b43f244cd3cd9aebeabd36e7ba907387f4702d7146c3d2ed417ccbb6ce
pedersenBatch[0]: 0x194791558611599fe4ae0fcfa48f095659c90db18e54de86f2d2f547f7369bf
pedersenBatch[1]: 0x77f7ccc609cd08eec5d01b085d97d977eb91160ed091b58d7dbaea25383a3c
poseidon: 0x6feed5eb1e9d1126ef4a0abd9df00d1932f44addb9828d87787d14461e71a2e
poseidonHashMany: 0x619665234324aa699ec47e542adcf6004eacd49594f1e998724add070a97a02
poseidonBatch[0]: 0x6feed5eb1e9d1126ef4a0abd9df00d1932f44addb9828d87787d14461e71a2e
poseidonBatch[1]: 0x3d2dd845e8ab4f8d36ca3c951b88f51f2893aa34f0b485975b67f57ef335565
starknetKeccak: 0x7a44dde9fea32737a5cf3f9683b3235138654aa2d189f6fe44af37a61dc60d
selectorFromName: 0x7a44dde9fea32737a5cf3f9683b3235138654aa2d189f6fe44af37a61dc60d
```

## Example 2 — Signing and verification

> **Security warning:** The demonstration key below is publicly known. Use it only for offline testing. Never use it for an account or funds.

The first signer generates a fresh key. The second imports the demonstration key and signs a Poseidon digest. Changing one input from 20 to 21 produces a different digest, so verification with the original signature fails. Each `finally` block releases its signer even if an operation fails.

Save this program as `signing.dart` and run `dart run signing.dart`.

```dart
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final generated = await StarkSigner.generate();
  try {
    final publicKey = await generated.publicKey();
    print('Public key length: ${publicKey.bytes.length} bytes');
  } finally {
    await generated.dispose();
  }

  // Public demonstration key. Never use it for an account or funds.
  final bytes = Uint8List.fromList(Felt.fromInt(123).bytes);
  final signer = await StarkSigner.importKey(bytes);
  try {
    final key = await signer.publicKey();
    final digest = await poseidon(Felt.fromInt(10), Felt.fromInt(20));
    final signature = await signer.signDigest(digest);
    print('Signature length: ${signature.bytes.length} bytes');

    final valid = await verifyStarkSignature(key, digest, signature);
    print('Original digest verified: $valid');

    // Change one input and check the same signature.
    final modified = await poseidon(Felt.fromInt(10), Felt.fromInt(21));
    final accepted = await verifyStarkSignature(key, modified, signature);
    print('Modified digest verified: $accepted');
  } finally {
    await signer.dispose();
  }
}
```

### Sample output

```text
Public key length: 32 bytes
Signature length: 64 bytes
Original digest verified: true
Modified digest verified: false
```

## Example 3 — Contract hashes and addresses

Download the [Counter Sierra class](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/contract2_Counter.contract_class.json) and [compiled CASM class](https://raw.githubusercontent.com/rukafe0x/starknet-dart-ffi/0b54eeaee287cf4c6fcd9f76a56d2c596d8afc9d/validation/fixtures/cairo-2.6.2/artifacts/contract2_Counter.compiled_contract_class.json) into your working directory. Keep the original filenames. These are the same files used in [Write Methods](write-methods.md#example-1-declare-deploy-and-invoke-counter).

The Sierra hash identifies the contract class. The compiled class hash identifies its compiled code. To predict an instance address, pass the Sierra class hash, a salt and the constructor calldata to `calculateContractAddress()`. Counter takes no constructor arguments, so the calldata is empty.

This calculation uses salt `123` and the default zero deployer. It does not deploy a contract. To reproduce the address on-chain, use the same class, salt, constructor calldata and deployer. The Write Methods example picks a fresh salt on each run, so its address will differ.

Save this program as `address.dart` and run `dart run address.dart`.

```dart
import 'dart:io';

import 'package:starknet/starknet.dart';

Future<void> main() async {
  final sierra = await File('contract2_Counter.contract_class.json')
      .readAsString();
  final casm = await File('contract2_Counter.compiled_contract_class.json')
      .readAsString();

  final classHash = await sierraClassHash(sierra);
  print('Sierra class hash: ${classHash.toCanonicalHex()}');

  final compiledHash = await compiledClassHash(
    casm,
    algorithm: CompiledClassHashAlgorithm.blake2s,
  );
  print('Compiled class hash: ${compiledHash.toCanonicalHex()}');

  final address = await calculateContractAddress(
    salt: Felt.fromInt(123),
    classHash: classHash,
    constructorCalldata: Calldata([]),
  );
  print('Predicted address: ${address.toCanonicalHex()}');
}
```

### Sample output

```text
Sierra class hash: 0x514055409b5c091598fc9059534aca4ff9a8f74b7a684cff6a88058b3cda4fe
Compiled class hash: 0x378921707b614110b18e7a46b37b6aeb6e3258e93c1c6d101e8eb1ee9fc8084
Predicted address: 0x62c61cd733af64a2a8cc960a32e97fd6ca63af640b8cf582fc765bcfe17bbf4
```

