@Tags(['integration'])
library;

import 'package:test/test.dart';

import '../../tool/devnet/devnet_manager.dart';
import '../../tool/devnet/signed_vectors.dart';
import '../../tool/devnet_contract_smoke.dart';

void main() {
  test('verify fixture contracts, increment Counter and reset to 1', () async {
    final first = await DevnetManager.start();
    try {
      final signed = await loadSignedVectors(first);
      await verifyContracts(
        first.rpc.endpoint,
        first.contracts,
        increment: signed['invoke']['valid'],
      );
    } finally {
      await first.close();
    }

    final restored = await DevnetManager.start();
    try {
      await verifyContracts(restored.rpc.endpoint, restored.contracts);
    } finally {
      await restored.close();
    }
  });
}
