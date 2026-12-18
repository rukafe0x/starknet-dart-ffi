part of '../starknet.dart';

Future<T> _call<T>(
  String op,
  Future<T> Function() action, {
  bool submitting = false,
}) async {
  try {
    return await action();
  } on native.NativeError catch (e) {
    final kind = FailureKind.values.byName(e.kind.name);
    final submission = e.submission;
    if (submission != null) {
      throw StarknetException._submission(
        kind,
        e.operation,
        SubmissionOutcome.values.byName(submission.outcome.name),
        rpcCode: int.tryParse(e.code ?? ''),
        httpStatus: e.httpStatus,
        rpcMessage: e.rpcMessage,
        submissionRpcDetails: _submissionDetails(submission.details),
      );
    }
    throw StarknetException(
      kind,
      e.operation,
      int.tryParse(e.code ?? ''),
      e.httpStatus,
      e.rpcMessage,
      switch (e.traceStatus) {
        native.WireTraceUnavailableStatus.received =>
          TraceUnavailableStatus.received,
        native.WireTraceUnavailableStatus.rejected =>
          TraceUnavailableStatus.rejected,
        null => null,
      },
      e.transactionIndex,
    );
  } on StarknetException {
    rethrow;
  } catch (_) {
    if (submitting) {
      throw StarknetException._submission(
        FailureKind.bridge,
        op,
        SubmissionOutcome.unknown,
      );
    }
    throw StarknetException(FailureKind.bridge, op);
  }
}

abstract final class StarknetSdk {
  static Future<void> initialize() =>
      _call('initialize', native.initializeNative);
  static String bridgeVersion() {
    try {
      return native.bridgeVersion();
    } catch (_) {
      throw const StarknetException(FailureKind.bridge, 'bridgeVersion');
    }
  }
}

final class StarknetClient {
  final native.NativeSession _session;
  Future<void>? _closing;
  final Set<Future<void> Function()> _listeners = {};
  StarknetClient._(this._session);
  static Future<StarknetClient> open(ProviderOptions options) async {
    await StarknetSdk.initialize();
    final session = await _call(
      'open',
      () => native.NativeSession.open(
        http: options.httpUrl.toString(),
        ws: options.webSocketUrl.toString(),
        local: options.allowLocalDevnet,
      ),
    );
    return StarknetClient._(session);
  }

  Future<T> _read<T>(String op, Future<T> Function() action) async {
    if (_closing != null) throw StarknetException(FailureKind.closed, op);
    return _call(op, action);
  }

  Future<RpcVersion> specVersion() => _read('specVersion', () async {
    final v = await _session.specVersion();
    return RpcVersion._(v.major, v.minor, v.patch, v.text);
  });
  Future<ChainId> chainId() =>
      _read('chainId', () async => ChainId._(await _session.chainId()));
  Future<BigInt> blockNumber() => _read('blockNumber', _session.blockNumber);
  Stream<BlockHeader> newHeads() => _heads(this);
  Stream<ConnectionState> get connectionStates => _states(this);
  Future<void> disconnectWebSocket() =>
      _read('disconnect', _session.disconnect);
  Future<void> close() => _closing ??= _shutdown();
  Future<void> _shutdown() async {
    try {
      try {
        await Future.wait(_listeners.toList().map((stop) => stop()));
      } finally {
        await _call('close', _session.close);
      }
    } finally {
      _session.dispose();
    }
  }
}
