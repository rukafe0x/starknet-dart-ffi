import 'dart:async';
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show ExternalLibrary;

import 'src/rust/api.dart';
import 'src/rust/frb_generated.dart';

@Native<Pointer<Utf8> Function()>(
  symbol: 'sn_probe_module_path',
  assetId: 'package:sn_bridge_probe/src/rust/frb_generated.io.dart',
)
external Pointer<Utf8> _modulePath();

Future<void> _checkPullDelivery(Session session) async {
  var requests = 0;
  Stream<int> pull() async* {
    while (true) {
      final reply = await session.read(value: ++requests);
      yield reply.value;
    }
  }

  final values = StreamIterator(pull());
  try {
    for (var expected = 1; expected <= 2; expected++) {
      if (!await values.moveNext().timeout(const Duration(seconds: 2)) ||
          values.current != expected) {
        throw StateError('Pull stream lost item $expected');
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
      if (requests != expected) throw StateError('Pull ran ahead of demand');
    }
  } finally {
    await values.cancel().timeout(const Duration(seconds: 2));
  }
}

Future<String> runBridgeProbe() async {
  final path = _modulePath();
  if (path == nullptr) throw StateError('Code asset location unavailable');
  await RustLib.init(
    externalLibrary: ExternalLibrary.open(path.toDartString()),
  );
  final version = bridgeVersion();
  if (version != '0.0.1') throw StateError('Unexpected bridge version');
  final session = await Session.open();
  try {
    await session.ensureOpen();
    final values = await Future.wait(
      List.generate(32, (i) => session.read(value: i)),
    );
    for (var i = 0; i < values.length; i++) {
      if (values[i].closed || values[i].value != i) {
        throw StateError('Concurrent request $i was misrouted');
      }
    }
    final received = Completer<int>();
    final events = session.ticks().listen(received.complete);
    try {
      if (await received.future.timeout(const Duration(seconds: 5)) != 1) {
        throw StateError('Unexpected stream item');
      }
    } finally {
      await session.cancelTicks().timeout(const Duration(seconds: 2));
      await events.cancel().timeout(const Duration(seconds: 2));
    }
    if ((await session.read(value: 1)).closed) {
      throw StateError('Stream cancellation closed the session');
    }
    await _checkPullDelivery(session);
    await session.close();
    try {
      await session.ensureOpen();
      throw StateError('Expected a typed session error');
    } on SessionClosed catch (error) {
      if (error.operation != 'ensure_open') rethrow;
    }
    if (!(await session.read(value: 1)).closed) {
      throw StateError('Closed handle accepted a read');
    }
  } finally {
    await session.close();
    session.dispose();
  }
  return 'Bridge $version passed sync, 32 async requests, stream, idle cancellation, typed error and close';
}
