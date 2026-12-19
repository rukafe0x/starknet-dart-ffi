import 'dart:convert';
import 'dart:io';

import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

void main() {
  test(
    'matches pinned upstream SNIP-12 revision 0 and 1 reference vectors',
    () async {
      // starknet-rust-core 0.20.1, src/types/typed_data/mod.rs.
      final source = await File('test/fixtures/snip12.json').readAsString();
      final vectors = (jsonDecode(source) as List<dynamic>)
          .cast<Map<String, dynamic>>();
      for (final vector in vectors) {
        final raw = vector['data'] as Map<String, dynamic>;
        final data = await TypedData.fromJson(jsonEncode(raw));
        expect(data.domain.chainId.toCanonicalHex(), '0x534e5f4d41494e');
        expect(
          await data.messageHash(
            ContractAddress.fromHex(vector['account'] as String),
          ),
          Felt.fromHex(vector['hash'] as String),
        );
        expect(await data.typeHash(raw['primaryType'] as String), isA<Felt>());
        expect(await data.structHash(), isA<Felt>());
        expect(await data.domainHash(), isA<Felt>());
      }
    },
  );
}
