@Tags(['integration'])
library;

import 'package:test/test.dart';

import '../../tool/devnet/devnet_manager.dart';
import '../../tool/devnet/fixture_signer.dart';
import '../../tool/devnet_contract_smoke.dart';

void main() {
  test('restore four contracts, increment Counter and reset to 1', () async {
    final signer = await FixtureSigner.prepare();
    final first = await DevnetManager.start();
    try {
      final signed = await signer.sign(first.rpc, first.contracts);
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
