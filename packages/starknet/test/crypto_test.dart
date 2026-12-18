import 'dart:typed_data';

import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

void main() {
  test('Uint256 preserves low and high Cairo limbs', () {
    final max = (BigInt.one << 128) - BigInt.one;
    final n = Uint256.fromLimbs(low: max, high: BigInt.one);
    expect(n.toCalldata(), [Felt.fromBigInt(max), Felt.fromInt(1)]);
    expect(n, Uint256.fromBigInt((BigInt.one << 129) - BigInt.one));
    expect(Uint256.fromBigInt((BigInt.one << 256) - BigInt.one).high, max);
    expect(() => Uint256.fromBigInt(BigInt.one << 256), throwsRangeError);
    expect(
      () => Uint256.fromLimbs(low: BigInt.zero, high: max + BigInt.one),
      throwsRangeError,
    );
    expect(() => Uint256.fromBigInt(-BigInt.one), throwsRangeError);
    expect(Uint256.fromBigInt(BigInt.zero).toBigInt(), BigInt.zero);
  }, tags: 'types');

  // Upstream starknet-rust-crypto 0.20.1 pair vectors (including cairo-lang 0.11).
  test(
    'Pedersen and Poseidon pairs, packed batches and sequence domain',
    () async {
      final p = Felt.fromHex(
        '03d937c035c878245caf64531a5756109c53068da139362728feb561405371cb',
      );
      final q = Felt.fromHex(
        '0208a0a10250e382e1e4bbe2880906c2791bf6275695e02fbbc6aeff9cd8b31a',
      );
      final expected = Felt.fromHex(
        '030e480bed5fe53fa909cc0f8c4d99b8f9f2c016be4c41e13a4848797979c662',
      );
      expect(await pedersen(p, q), expected);
      expect(await pedersenBatch([(p, q), (p, q)]), [expected, expected]);
      expect(
        await pedersenHashMany([]),
        await pedersen(Felt.fromInt(0), Felt.fromInt(0)),
      );
      final a = Felt.fromHex(
        'b662f9017fa7956fd70e26129b1833e10ad000fd37b4d9f4e0ce6884b7bbe',
      );
      final b = Felt.fromHex(
        '1fe356bf76102cdae1bfbdc173602ead228b12904c00dad9cf16e035468bea',
      );
      final result = Felt.fromHex(
        '75540825a6ecc5dc7d7c2f5f868164182742227f1367d66c43ee51ec7937a81',
      );
      expect(await poseidon(a, b), result);
      expect(await poseidonBatch([(a, b)]), [result]);
      expect(await poseidonHashMany([a, b]), isNot(result));
    },
    tags: 'vectors',
  );
  test(
    'selector and address match starknet-rust-core 0.20.1 utilities vectors',
    () async {
      final selector = await selectorFromName('execute');
      expect(
        selector.toBigInt(),
        (await starknetKeccak(Uint8List.fromList('execute'.codeUnits)))
            .toBigInt(),
      );
      expect(
        selector,
        EntryPointSelector.fromHex(
          '0240060cdb34fcc260f41eac7474ee1d7c80b7e3607daff9ac67c7ea2ebb1c44',
        ),
      );
      expect(
        await calculateContractAddress(
          salt: Felt.fromHex(
            '18a7a329d1d85b621350f2b5fc9c64b2e57dfe708525f0aff2c90de1e5b9c8',
          ),
          classHash: ClassHash.fromHex(
            '750cd490a7cd1572411169eaa8be292325990d33c5d4733655fe6b926985062',
          ),
          constructorCalldata: Calldata([Felt.fromInt(1)]),
        ),
        ContractAddress.fromHex(
          'da27ef7c3869c3a6cc6a0f7bf07a51c3e590825adba8a51cae27d815839eec',
        ),
      );
    },
    tags: 'vectors',
  );
  test('signer import rejects invalid scalars and clears the input', () async {
    final invalid = Uint8List(32)..fillRange(0, 32, 255);
    await expectLater(
      StarkSigner.importKey(invalid),
      throwsA(isA<StarknetException>()),
    );
    expect(invalid, everyElement(0));
    await expectLater(
      StarkSigner.importKey(Uint8List(32)),
      throwsA(isA<StarknetException>()),
    );
  }, tags: 'signer');
  test(
    'opaque signing, tampering, concurrent use and idempotent disposal',
    () async {
      final signer = await StarkSigner.generate();
      addTearDown(signer.dispose);
      final key = await signer.publicKey();
      final message = Felt.fromInt(42);
      final signatures = await Future.wait([
        signer.signDigest(message),
        signer.signDigest(message),
      ]);
      expect(signatures.first.bytes, signatures.last.bytes);
      expect(
        await verifyStarkSignature(key, message, signatures.first),
        isTrue,
      );
      expect(
        await verifyStarkSignature(key, Felt.fromInt(43), signatures.first),
        isFalse,
      );
      await expectLater(
        signer.signDigest(Felt.fromBigInt(Felt.modulus - BigInt.one)),
        throwsA(isA<StarknetException>()),
      );
      await signer.dispose();
      await signer.dispose();
      await expectLater(
        signer.signDigest(message),
        throwsA(isA<StarknetException>()),
      );
    },
    tags: 'signer',
  );
}
