import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge_for_generated.dart'
    show ExternalLibrary;

import 'src/rust/frb_generated.dart';
export 'src/rust/account_api.dart';
export 'src/rust/contract_api.dart';
export 'src/rust/api.dart';
export 'src/rust/http_api.dart';
export 'src/rust/rpc_models.dart';

@Native<Pointer<Utf8> Function()>(
  symbol: 'starknet_native_module_path',
  assetId: 'package:starknet_native/src/rust/frb_generated.io.dart',
)
external Pointer<Utf8> _modulePath();
Future<void>? _loading;
Future<void> initializeNative() => _loading ??= Future.microtask(_load);

Future<void> _load() async {
  try {
    final path = _modulePath();
    if (path == nullptr) throw StateError('Native code asset unavailable');
    await RustLib.init(
      externalLibrary: ExternalLibrary.open(path.toDartString()),
    );
  } catch (_) {
    _loading = null;
    rethrow;
  }
}
