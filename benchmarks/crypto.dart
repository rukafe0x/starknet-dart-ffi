import 'dart:io';

import 'package:starknet/starknet.dart';

Future<void> measure(String name, Future<Object> Function() run) async {
  for (var i = 0; i < 3; i++) {
    await run();
  }
  final samples = <int>[];
  for (var i = 0; i < 20; i++) {
    final clock = Stopwatch()..start();
    await run();
    samples.add(clock.elapsedMicroseconds);
  }
  samples.sort();
  print('Dart FFI $name median=${samples[9]}us p95=${samples[18]}us');
}

Future<void> main(List<String> args) async {
  final value = Felt.fromHex('01' * 32);
  final signer = await StarkSigner.generate();
  try {
    if (args.isEmpty || args.contains("signer")) {
      final key = await signer.publicKey();
      final signature = await signer.signDigest(value);
      await measure('sign', () => signer.signDigest(value));
      await measure(
        'verify',
        () => verifyStarkSignature(key, value, signature),
      );
    }
    if (args.isEmpty) {
      for (final n in [1, 16, 256, 4096]) {
        final pairs = List.filled(n, (value, value));
        await measure('poseidon/$n', () => poseidonBatch(pairs));
        await measure('pedersen/$n', () => pedersenBatch(pairs));
      }
    }
    if (args.isEmpty || args.contains("transactions")) {
      final bounds = ResourceBounds(
        maxAmount: BigInt.one,
        maxPricePerUnit: BigInt.one,
      );
      final draft = InvokeV3Builder(
        senderAddress: ContractAddress.fromHex('0x1'),
        calldata: Calldata([value]),
      );
      await measure(
        'invoke preparation',
        () => draft.finalize(
          chainId: ChainId.fromHex('1'),
          nonce: Nonce.fromBigInt(BigInt.zero),
          resourceBounds: ResourceBoundsMapping(
            l1Gas: bounds,
            l2Gas: bounds,
            l1DataGas: bounds,
          ),
        ),
      );
    }
    print('Dart peak RSS ${ProcessInfo.maxRss}');
  } finally {
    await signer.dispose();
  }
}
