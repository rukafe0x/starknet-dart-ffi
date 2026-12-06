library;

import 'dart:async';
import 'dart:typed_data';

import 'package:starknet_native/starknet_native.dart' as native;

part 'src/client.dart';
part 'src/stream.dart';

final class ProviderOptions {
  final Uri httpUrl;
  final Uri webSocketUrl;
  final bool allowLocalDevnet;
  const ProviderOptions({
    required this.httpUrl,
    required this.webSocketUrl,
    this.allowLocalDevnet = false,
  });
}

enum FailureKind {
  configuration,
  closed,
  deadline,
  transport,
  rpc,
  protocol,
  overflow,
  disconnected,
  bridge,
}

final class StarknetException implements Exception {
  final FailureKind kind;
  final String operation;
  final int? rpcCode;
  const StarknetException(this.kind, this.operation, [this.rpcCode]);
  @override
  String toString() =>
      'StarknetException($operation, ${kind.name}${rpcCode == null ? '' : ', $rpcCode'})';
}

final class RpcVersion {
  final BigInt major, minor, patch;
  final String text;
  const RpcVersion._(this.major, this.minor, this.patch, this.text);
  @override
  String toString() => text;
}

class Felt {
  final Uint8List bytes;
  Felt._(Uint8List value)
    : bytes = Uint8List.fromList(value).asUnmodifiableView();
  String toHex() =>
      '0x${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  @override
  String toString() => toHex();
  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is Felt &&
      bytes.length == other.bytes.length &&
      _equalBytes(bytes, other.bytes);
  static bool _equalBytes(Uint8List a, Uint8List b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(runtimeType, Object.hashAll(bytes));
}

final class ChainId extends Felt {
  ChainId._(super.value) : super._();
}

final class BlockHeader {
  final BigInt number, timestamp;
  final Felt hash, parentHash;
  BlockHeader._(native.WireHeader h)
    : number = h.number,
      timestamp = h.timestamp,
      hash = Felt._(h.hash),
      parentHash = Felt._(h.parent);
}

enum ConnectionState {
  idle,
  connecting,
  connected,
  disconnecting,
  disconnected,
}
