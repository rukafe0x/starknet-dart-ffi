import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

void main() {
  test('concurrent initialization and typed configuration errors', () async {
    await Future.wait(List.generate(8, (_) => StarknetSdk.initialize()));
    expect(StarknetSdk.bridgeVersion(), '0.1.0');
    await expectLater(
      StarknetClient.open(
        ProviderOptions(
          httpUrl: Uri.parse('http://example.com'),
          webSocketUrl: Uri.parse('ws://example.com'),
        ),
      ),
      throwsA(
        isA<StarknetException>().having(
          (e) => e.kind,
          'kind',
          FailureKind.configuration,
        ),
      ),
    );
  });
  test('idle session states and idempotent close', () async {
    final c = await StarknetClient.open(
      ProviderOptions(
        httpUrl: Uri.parse('http://localhost:1'),
        webSocketUrl: Uri.parse('ws://localhost:1'),
        allowLocalDevnet: true,
      ),
    );
    expect(
      await c.connectionStates.first.timeout(const Duration(seconds: 5)),
      ConnectionState.idle,
    );
    await Future.wait([c.close(), c.close()]);
    await expectLater(
      c.blockNumber(),
      throwsA(
        isA<StarknetException>().having(
          (e) => e.kind,
          'kind',
          FailureKind.closed,
        ),
      ),
    );
  });
}
