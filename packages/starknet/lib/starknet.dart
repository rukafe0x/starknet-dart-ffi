library;

import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:starknet_native/starknet_native.dart' as native;

part 'src/client.dart';
part 'src/stream.dart';
part 'src/rpc/types.dart';
part 'src/rpc/models.dart';
part 'src/rpc/provider.dart';
part 'src/rpc/submissions.dart';
part 'src/crypto.dart';
part 'src/fees.dart';
part 'src/transactions.dart';
part 'src/lifecycle.dart';
part 'src/account_profile.dart';
part 'src/account.dart';
part 'src/openzeppelin_account.dart';
part 'src/key_rotation.dart';
part 'src/contracts.dart';
part 'src/tokens.dart';
part 'src/contract_deployment.dart';
part 'src/typed_data.dart';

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
  invalidParameters,
  dns,
  tls,
  http,
  rateLimited,
  unsupported,
  compatibility,
  decode,
  bridge,
}

enum TraceUnavailableStatus { received, rejected }

final class StarknetException implements Exception {
  final FailureKind kind;
  final String operation;
  final int? rpcCode;
  final int? httpStatus;
  final String? rpcMessage;
  final TraceUnavailableStatus? traceStatus;
  final BigInt? transactionIndex;
  final SubmissionOutcome? submissionOutcome;
  final SubmissionRpcDetails? submissionRpcDetails;
  SubmissionRejection? get submissionRejection =>
      submissionOutcome == SubmissionOutcome.rejected
      ? SubmissionRejection._fromCode(rpcCode)
      : null;
  const StarknetException(
    this.kind,
    this.operation, [
    this.rpcCode,
    this.httpStatus,
    this.rpcMessage,
    this.traceStatus,
    this.transactionIndex,
  ]) : submissionOutcome = null,
       submissionRpcDetails = null;

  const StarknetException._submission(
    this.kind,
    this.operation,
    this.submissionOutcome, {
    this.rpcCode,
    this.httpStatus,
    this.rpcMessage,
    this.submissionRpcDetails,
  }) : traceStatus = null,
       transactionIndex = null;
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
  static final modulus =
      (BigInt.one << 251) + (BigInt.from(17) << 192) + BigInt.one;
  final Uint8List bytes;
  Felt._(Uint8List value)
    : bytes = Uint8List.fromList(value).asUnmodifiableView();
  Felt._fromWire(Uint8List value) : this._(value);
  factory Felt.fromBigInt(BigInt value) => Felt._(_checkedBytes(value));
  factory Felt.fromInt(int value) => Felt.fromBigInt(BigInt.from(value));
  factory Felt.fromHex(String value) => Felt.fromBigInt(_parseHex(value));
  static Uint8List _checkedBytes(BigInt value) {
    if (value.isNegative || value >= modulus) {
      throw RangeError('Felt must be in the Starknet field');
    }
    return _fixedBytes(value, 32);
  }

  BigInt toBigInt() => _unsignedBytes(bytes);
  String toCanonicalHex() => '0x${toBigInt().toRadixString(16)}';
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
  factory ChainId.fromHex(String value) =>
      ChainId._(Felt._checkedBytes(_parseHex(value)));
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
