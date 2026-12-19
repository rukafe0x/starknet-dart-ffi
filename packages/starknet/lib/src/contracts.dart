part of '../starknet.dart';

/// A Cairo variant with its payload. Unit variants use an empty list.
final class CairoEnum {
  final String variant;
  final Object? value;
  const CairoEnum(this.variant, [this.value = const <Object?>[]]);
}

Object? _encodeCairo(Object? value) => switch (value) {
  Felt() => value.toHex(),
  Uint256() => [_encodeCairo(value.low), _encodeCairo(value.high)],
  BigInt() => (value.isNegative ? '-0x' : '0x') + value.abs().toRadixString(16),
  int() => _encodeCairo(BigInt.from(value)),
  bool() || Uint8List() => value,
  CairoEnum() => [value.variant, _encodeCairo(value.value)],
  List<Object?>() => value.map(_encodeCairo).toList(),
  Map<String, Object?>() => value.map((k, v) => MapEntry(k, _encodeCairo(v))),
  _ => throw ArgumentError('Unsupported Cairo ABI value'),
};

Map<String, Object?> _abiFields(Object? input) => Map.unmodifiable(
  (input as Map<String, dynamic>).map((k, v) => MapEntry(k, _decodeCairo(v))),
);

Object? _decodeCairo(Object? wire) {
  final fields = wire as List<dynamic>;
  final value = fields[1];
  return switch (fields[0]) {
    'felt252' => Felt.fromHex(value as String),
    'ContractAddress' => ContractAddress.fromHex(value as String),
    'ClassHash' => ClassHash.fromHex(value as String),
    'bool' => value as bool,
    'int' => BigInt.parse(value as String).toInt(),
    'bigint' => BigInt.parse(value as String),
    'u256' => Uint256.fromLimbs(
      low: BigInt.parse((value as List<dynamic>)[0] as String),
      high: BigInt.parse(value[1] as String),
    ),
    'ByteArray' => Uint8List.fromList((value as List<dynamic>).cast<int>()),
    'list' => List<Object?>.unmodifiable(
      (value as List<dynamic>).map(_decodeCairo),
    ),
    'struct' => _abiFields(value),
    'enum' => CairoEnum(value as String, _decodeCairo(fields[2])),
    'event' => ContractEvent._decode(value as Map<String, dynamic>),
    _ => throw const StarknetException(FailureKind.bridge, 'contractAbi'),
  };
}

/// A Cairo 1 ABI parsed and owned by the Rust engine.
final class ContractAbi {
  final native.NativeAbi _native;
  ContractAbi._(this._native);

  static Future<ContractAbi> fromJson(String json) async {
    await StarknetSdk.initialize();
    return ContractAbi._(
      await _call('contractAbi', () => native.parseContractAbi(json: json)),
    );
  }

  static Future<ContractAbi> fromArtifact(String json) => fromJson(json);

  static Future<ContractAbi> fromClass(ContractClass value) {
    if (value is! ContractClassSierra) {
      throw ArgumentError('Cairo 1 Sierra ABI required');
    }
    return fromJson(value.value.abi);
  }

  Future<(EntryPointSelector?, List<Felt>)> _encode(
    String? function,
    List<Object?> arguments,
  ) async {
    final json = await _call(
      'contractAbi',
      () => _native.encode(
        function: function,
        arguments: jsonEncode(arguments.map(_encodeCairo).toList()),
      ),
    );
    final result = jsonDecode(json) as Map<String, dynamic>;
    final selector = result['selector'] as String?;
    return (
      selector == null ? null : EntryPointSelector.fromHex(selector),
      (result['calldata'] as List<dynamic>)
          .cast<String>()
          .map(Felt.fromHex)
          .toList(),
    );
  }

  Future<Calldata> encodeConstructor([
    List<Object?> arguments = const [],
  ]) async => Calldata((await _encode(null, arguments)).$2);

  Future<List<Object?>> decodeResult(
    String function,
    Iterable<Felt> result,
  ) async {
    final json = await _call(
      'contractAbi',
      () => _native.decode(
        function: function,
        calldata: _packFelts(result.toList()),
      ),
    );
    return List.unmodifiable(
      (jsonDecode(json) as List<dynamic>).map(_decodeCairo),
    );
  }
}

final class Contract {
  final ContractAddress address;
  final RpcProvider provider;
  final Account? account;
  final ContractAbi abi;

  Contract({
    required this.address,
    required this.provider,
    required this.abi,
    this.account,
  }) {
    if (account != null && !identical(account!.provider, provider)) {
      throw ArgumentError('Contract and account must use the same provider');
    }
  }

  static Future<Contract> fromAddress({
    required ContractAddress address,
    required RpcProvider provider,
    Account? account,
    BlockId blockId = BlockId.latest,
  }) async => Contract(
    address: address,
    provider: provider,
    account: account,
    abi: await ContractAbi.fromClass(
      await provider.getClassAt(blockId: blockId, contractAddress: address),
    ),
  );

  Future<FunctionCall> prepareCall(
    String function, {
    List<Object?> arguments = const [],
  }) async {
    final (selector, calldata) = await abi._encode(function, arguments);
    return FunctionCall(
      contractAddress: address,
      entryPointSelector: selector!,
      calldata: calldata,
    );
  }

  Future<List<Object?>> call(
    String function, {
    List<Object?> arguments = const [],
    BlockId blockId = BlockId.latest,
  }) async => abi.decodeResult(
    function,
    await provider.call(
      request: await prepareCall(function, arguments: arguments),
      blockId: blockId,
    ),
  );

  Future<SubmittedTransaction> invoke(
    String function, {
    List<Object?> arguments = const [],
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) async {
    final writer = account;
    if (writer == null) {
      throw StateError('Contract invocation requires an account');
    }
    return writer.execute(
      [await prepareCall(function, arguments: arguments)],
      options: options,
      v3Options: v3Options,
      cancellation: cancellation,
    );
  }

  Future<ContractEvent> decodeEvent(Object event) async {
    final (from, keys, data) = _eventParts(event);
    if (from != address) {
      throw ArgumentError('Event belongs to another contract');
    }
    final json = await _call(
      'contractEvent',
      () => abi._native.event(keys: _packFelts(keys), data: _packFelts(data)),
    );
    return ContractEvent._decode(
      jsonDecode(json) as Map<String, dynamic>,
      event,
    );
  }

  Future<List<ContractEvent>> decodeEvents(Iterable<Object> events) async =>
      List.unmodifiable([
        for (final event in events)
          if (_eventParts(event).$1 == address) await decodeEvent(event),
      ]);
}

(ContractAddress, List<Felt>, List<Felt>) _eventParts(Object event) =>
    switch (event) {
      Event() => (event.fromAddress, event.keys, event.data),
      EmittedEvent() => (event.fromAddress, event.keys, event.data),
      _ => throw ArgumentError('Expected a receipt or RPC event'),
    };

final class ContractEvent {
  final String name;
  final Map<String, Object?> fields;
  final Object? source;
  ContractEvent._(this.name, this.fields, this.source);
  factory ContractEvent._decode(Map<String, dynamic> json, [Object? source]) =>
      ContractEvent._(
        json['name'] as String,
        _abiFields(json['fields']),
        source,
      );
}
