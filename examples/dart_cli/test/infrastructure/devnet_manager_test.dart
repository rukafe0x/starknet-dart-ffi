@Tags(['integration'])
library;

import 'dart:io';

import 'package:test/test.dart';

import '../../tool/devnet/devnet_config.dart';
import '../../tool/devnet/devnet_manager.dart';
import '../../tool/devnet/devnet_rpc.dart';

void main() {
  test('resolve the workspace from package and integration directories', () {
    expect(findRoot(Directory('test/integration')), root);
  });
  test('reject invalid manual ports', () {
    expect(() => DevnetRpc(0), throwsStateError);
    expect(() => DevnetRpc(65536), throwsStateError);
  });
  test(
    'independent nodes release their ports and tolerate repeated cleanup',
    () async {
      final a = await DevnetManager.start();
      addTearDown(a.close);
      final b = await DevnetManager.start();
      addTearDown(b.close);
      expect(a.rpc.endpoint.port, isNot(b.rpc.endpoint.port));
      await a.close();
      await a.close();
      await expectLater(
        a.rpc.call('starknet_specVersion'),
        throwsA(isA<SocketException>()),
      );
      expect(await b.rpc.call('starknet_specVersion'), rpcVersion);
    },
  );
  test('failed startup leaves an occupied port alone', () async {
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(socket.close);
    await expectLater(DevnetManager.start(port: socket.port), throwsStateError);
    expect(socket.port, isPositive);
  });
}
