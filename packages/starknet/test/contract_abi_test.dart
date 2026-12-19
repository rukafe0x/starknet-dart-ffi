import 'dart:convert';
import 'dart:typed_data';

import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

void main() {
  test('Cairo ABI nested enum, signed integer, u256 and ByteArray', () async {
    const type =
        '(app::Choice, core::integer::u256, core::byte_array::ByteArray, core::integer::i64)';
    final abi = await ContractAbi.fromJson(
      jsonEncode([
        {
          'type': 'enum',
          'name': 'app::Choice',
          'variants': [
            {'name': 'Empty', 'type': '()'},
            {'name': 'Flags', 'type': 'core::array::Span::<core::bool>'},
          ],
        },
        {
          'type': 'constructor',
          'name': 'constructor',
          'inputs': [
            {'name': 'value', 'type': type},
          ],
        },
        {
          'type': 'function',
          'name': 'get',
          'state_mutability': 'view',
          'inputs': [],
          'outputs': [
            {'type': type},
          ],
        },
      ]),
    );
    final n = Uint256.fromLimbs(low: BigInt.from(12), high: BigInt.one << 127);
    final bytes = Uint8List.fromList(List.generate(34, (i) => i + 1));
    final args = [
      CairoEnum('Flags', [true, false]),
      n,
      bytes,
      -BigInt.one,
    ];
    final words = (await abi.encodeConstructor([args])).values;
    expect(words.take(5), [1, 2, 1, 0, 12].map(Felt.fromInt));
    expect(words[5], Felt.fromBigInt(n.high));
    expect(words[6], Felt.fromInt(1));
    expect(words[8], Felt.fromHex('202122'));
    expect(words[9], Felt.fromInt(3));
    final decoded =
        (await abi.decodeResult('get', words)).single as List<Object?>;
    expect((decoded[0] as CairoEnum).variant, 'Flags');
    expect((decoded[0] as CairoEnum).value, [true, false]);
    expect(decoded[1], n);
    expect(decoded[2], bytes);
    expect(decoded[3], -BigInt.one);
    await expectLater(
      abi.decodeResult('get', [...words, Felt.fromInt(0)]),
      throwsA(isA<StarknetException>()),
    );
    await expectLater(
      abi.decodeResult('get', words.take(8)),
      throwsA(isA<StarknetException>()),
    );
    await expectLater(
      abi.encodeConstructor([
        [...args.take(3), BigInt.one << 63],
      ]),
      throwsA(isA<StarknetException>()),
    );
  });
}
