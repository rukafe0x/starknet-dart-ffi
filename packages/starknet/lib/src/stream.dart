part of '../starknet.dart';

/// Owns one native handle for the lifetime of a single Dart subscription.
Stream<T> _nativeStream<H, T>(
  StarknetClient client,
  String operation,
  Future<H> Function() open,
  Future<void> Function(H, void Function(T), Future<bool> Function()) consume,
  Future<void> Function(H) cancel,
  void Function(H) dispose,
) {
  late StreamController<T> controller;
  late final Future<void> Function() stopListener;
  Future<H>? opening;
  Future<void>? stopping;
  Completer<void>? resume;
  var ended = false;
  T? latest;
  var hasLatest = false;

  Future<void> release() async {
    try {
      final pending = opening;
      if (pending != null) {
        H handle;
        try {
          handle = await pending;
        } catch (_) {
          return;
        }
        try {
          await _call(operation, () => cancel(handle));
        } finally {
          dispose(handle);
        }
      }
    } finally {
      client._listeners.remove(stopListener);
      if (!controller.isClosed) unawaited(controller.close());
    }
  }

  Future<void> stop() {
    ended = true;
    resume?.complete();
    resume = null;
    return stopping ??= release();
  }

  Future<bool> ready() async {
    while (!ended && controller.isPaused) {
      await (resume ??= Completer<void>()).future;
    }
    return !ended;
  }

  void emit(T value) {
    if (ended) return;
    if (controller.isPaused) {
      latest = value;
      hasLatest = true;
    } else {
      controller.add(value);
    }
  }

  Future<void> start() async {
    try {
      final handle = await (opening = client._read(operation, open));
      if (!ended) await _call(operation, () => consume(handle, emit, ready));
    } catch (e, s) {
      if (!ended) controller.addError(e, s);
    } finally {
      if (!ended) {
        try {
          await stop();
        } catch (e, s) {
          if (!controller.isClosed) controller.addError(e, s);
        }
      }
    }
  }

  stopListener = stop;
  controller = StreamController<T>(
    sync: true,
    onListen: () {
      client._listeners.add(stopListener);
      unawaited(start());
    },
    onResume: () {
      if (hasLatest && !ended) {
        hasLatest = false;
        controller.add(latest as T);
        latest = null;
      }
      resume?.complete();
      resume = null;
    },
    onCancel: stop,
  );
  return controller.stream;
}

Stream<BlockHeader> _heads(StarknetClient c) =>
    _nativeStream<native.NativeHeads, BlockHeader>(
      c,
      'newHeads',
      c._session.newHeads,
      (handle, emit, ready) async {
        while (await ready()) {
          final h = await handle.nextHeader();
          if (h == null) return;
          emit(BlockHeader._(h));
        }
      },
      (h) => h.cancel(),
      (h) => h.dispose(),
    );
Stream<ConnectionState> _states(StarknetClient c) =>
    _nativeStream<native.NativeStates, ConnectionState>(
      c,
      'connectionStates',
      c._session.observe,
      (handle, emit, ready) async {
        await for (final state in handle.changes()) {
          emit(ConnectionState.values.byName(state.name));
        }
      },
      (h) => h.cancel(),
      (h) => h.dispose(),
    );
