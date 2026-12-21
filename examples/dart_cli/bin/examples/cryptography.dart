import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';

import '../../tool/devnet/devnet_config.dart';

Future<void> main() async {
  final a = Felt.fromInt(1);
  final b = Felt.fromHex('0x2');
  print('Felt: ${a.toBigInt()}');
  print('Uint256 limbs: ${Uint256.fromBigInt(BigInt.one << 128).toCalldata()}');
  print('Pedersen: ${await pedersen(a, b)}');
  print('Pedersen sequence: ${await pedersenHashMany([a, b])}');
  print('Pedersen batch: ${await pedersenBatch([(a, b), (b, a)])}');
  print('Poseidon: ${await poseidon(a, b)}');
  print('Poseidon sequence: ${await poseidonHashMany([a, b])}');
  print('Poseidon batch: ${await poseidonBatch([(a, b), (b, a)])}');
  print(
    'Keccak: ${await starknetKeccak(Uint8List.fromList(utf8.encode('increment')))}',
  );
  print('Selector: ${await selectorFromName('increment')}');
  final artifact = '$cairo/artifacts/contract2_Counter';
  final classHash = await sierraClassHash(
    File('$artifact.contract_class.json').readAsStringSync(),
  );
  print('Sierra hash: $classHash');
  print(
    'Compiled hash: ${await compiledClassHash(File('$artifact.compiled_contract_class.json').readAsStringSync(), algorithm: CompiledClassHashAlgorithm.blake2s)}',
  );
  print(
    'Contract address: ${await calculateContractAddress(salt: a, classHash: classHash, constructorCalldata: Calldata([]))}',
  );
  final generated = await StarkSigner.generate();
  try {
    print(
      'Generated key length: ${(await generated.publicKey()).bytes.length}',
    );
  } finally {
    await generated.dispose();
  }
  // A public throwaway scalar for this offline demonstration.
  final signer = await StarkSigner.importKey(
    Uint8List.fromList(Felt.fromInt(123).bytes),
  );
  try {
    final key = await signer.publicKey();
    final signature = await signer.signDigest(a);
    final valid = await verifyStarkSignature(key, a, signature);
    if (!valid) throw StateError('Signature verification failed');
    print('Stark signature verified: $valid');
  } finally {
    await signer.dispose();
  }
}
