import 'dart:typed_data';

import 'package:starknet/starknet.dart';

import 'devnet_config.dart';

Future<StarkSigner> localSigner(Json account) {
  final hex = BigInt.parse(account['private_key'])
      .toRadixString(16)
      .padLeft(64, '0');
  return StarkSigner.importKey(
    Uint8List.fromList([
      for (int i = 0; i < 64; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]),
  );
}

// Devnet account convention only. Production signers return opaque bytes.
TransactionSignature encode(SigningRequest request, Signature signature) {
  require(
    signature.scheme == SignatureScheme.stark && signature.bytes.length == 64,
    'Expected a Stark signature',
  );
  return TransactionSignature([
    for (final start in [0, 32])
      Felt.fromBigInt(
        signature.bytes
            .skip(start)
            .take(32)
            .fold(BigInt.zero, (n, b) => (n << 8) | BigInt.from(b)),
      ),
  ]);
}
