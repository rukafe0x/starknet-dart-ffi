part of '../../starknet.dart';

BigInt _unsignedBytes(Uint8List bytes) {
  var result = BigInt.zero;
  for (final byte in bytes) {
    result = (result << 8) | BigInt.from(byte);
  }
  return result;
}

Uint8List _fixedBytes(BigInt value, int width) {
  final bytes = Uint8List(width);
  for (var i = width - 1; i >= 0; i--) {
    bytes[i] = (value & BigInt.from(255)).toInt();
    value >>= 8;
  }
  return bytes;
}

final _hex = RegExp(r'^(?:0[xX])?([0-9a-fA-F]{1,64})$');
BigInt _parseHex(String text) {
  final match = _hex.firstMatch(text);
  if (match == null || match.end != text.length) {
    throw const FormatException('Expected unsigned hexadecimal digits');
  }
  return BigInt.parse(match[1]!, radix: 16);
}

final class ContractAddress extends Felt {
  ContractAddress._fromWire(super.value) : super._();
  factory ContractAddress.fromHex(String value) =>
      ContractAddress.fromBigInt(_parseHex(value));
  factory ContractAddress.fromBigInt(BigInt value) {
    return ContractAddress._fromWire(Felt._checkedBytes(value));
  }
}

final class ClassHash extends Felt {
  ClassHash._fromWire(super.value) : super._();
  factory ClassHash.fromHex(String value) =>
      ClassHash.fromBigInt(_parseHex(value));
  factory ClassHash.fromBigInt(BigInt value) {
    return ClassHash._fromWire(Felt._checkedBytes(value));
  }
}

final class TransactionHash extends Felt {
  TransactionHash._fromWire(super.value) : super._();
  factory TransactionHash.fromHex(String value) =>
      TransactionHash.fromBigInt(_parseHex(value));
  factory TransactionHash.fromBigInt(BigInt value) {
    return TransactionHash._fromWire(Felt._checkedBytes(value));
  }
}

final class BlockHash extends Felt {
  BlockHash._fromWire(super.value) : super._();
  factory BlockHash.fromHex(String value) =>
      BlockHash.fromBigInt(_parseHex(value));
  factory BlockHash.fromBigInt(BigInt value) {
    return BlockHash._fromWire(Felt._checkedBytes(value));
  }
}

final class Nonce extends Felt {
  Nonce._fromWire(super.value) : super._();
  factory Nonce.fromHex(String value) => Nonce.fromBigInt(_parseHex(value));
  factory Nonce.fromBigInt(BigInt value) {
    return Nonce._fromWire(Felt._checkedBytes(value));
  }
}

final class StorageKey extends Felt {
  StorageKey._fromWire(super.value) : super._();
  factory StorageKey.fromHex(String value) =>
      StorageKey.fromBigInt(_parseHex(value));
  factory StorageKey.fromBigInt(BigInt value) {
    if (value.isNegative || value.bitLength > 251) {
      throw RangeError('Storage key must fit in 251 bits');
    }
    return StorageKey._fromWire(Felt._checkedBytes(value));
  }
}

final class EntryPointSelector extends Felt {
  EntryPointSelector._fromWire(super.value) : super._();
  factory EntryPointSelector.fromHex(String value) =>
      EntryPointSelector.fromBigInt(_parseHex(value));
  factory EntryPointSelector.fromBigInt(BigInt value) {
    return EntryPointSelector._fromWire(Felt._checkedBytes(value));
  }
}

final class TransactionVersion extends Felt {
  TransactionVersion._fromWire(super.value) : super._();
  factory TransactionVersion.fromHex(String value) =>
      TransactionVersion.fromBigInt(_parseHex(value));
  factory TransactionVersion.fromBigInt(BigInt value) {
    return TransactionVersion._fromWire(Felt._checkedBytes(value));
  }
}

final class L1TransactionHash {
  final Uint8List bytes;

  L1TransactionHash._(Uint8List value) : bytes = value.asUnmodifiableView();

  factory L1TransactionHash.fromHex(String value) =>
      L1TransactionHash._(_fixedBytes(_parseHex(value), 32));

  String toHex() =>
      '0x${_unsignedBytes(bytes).toRadixString(16).padLeft(64, '0')}';

  @override
  bool operator ==(Object other) =>
      other is L1TransactionHash && Felt._equalBytes(bytes, other.bytes);

  @override
  int get hashCode => Object.hashAll(bytes);
}

final class BlockNumber {
  final BigInt value;
  BlockNumber(this.value) {
    if (value.isNegative || value.bitLength > 64) {
      throw RangeError('Block number must fit in 64 unsigned bits');
    }
  }
  BlockNumber.fromInt(int value) : this(BigInt.from(value));
  @override
  bool operator ==(Object other) =>
      other is BlockNumber && value == other.value;
  @override
  int get hashCode => value.hashCode;
  @override
  String toString() => value.toString();
}

enum BlockTag { latest, l1Accepted, preConfirmed }

sealed class BlockId {
  const BlockId();

  static const latest = TaggedBlockId(BlockTag.latest);
  static const l1Accepted = TaggedBlockId(BlockTag.l1Accepted);
  static const preConfirmed = TaggedBlockId(BlockTag.preConfirmed);
  static BlockId number(int value) =>
      NumberedBlockId(BlockNumber.fromInt(value));
  static BlockId hash(BlockHash value) => HashedBlockId(value);

  native.WireBlockId _wire() => switch (this) {
    TaggedBlockId(:final tag) => native.WireBlockId(
      kind: switch (tag) {
        BlockTag.latest => native.WireBlockKind.latest,
        BlockTag.l1Accepted => native.WireBlockKind.l1Accepted,
        BlockTag.preConfirmed => native.WireBlockKind.preConfirmed,
      },
    ),
    NumberedBlockId(:final number) => native.WireBlockId(
      kind: native.WireBlockKind.number,
      number: number.value,
    ),
    HashedBlockId(:final hash) => native.WireBlockId(
      kind: native.WireBlockKind.hash,
      hash: hash.bytes,
    ),
  };
}

final class TaggedBlockId extends BlockId {
  final BlockTag tag;
  const TaggedBlockId(this.tag);
  @override
  bool operator ==(Object other) => other is TaggedBlockId && tag == other.tag;
  @override
  int get hashCode => tag.hashCode;
}

final class NumberedBlockId extends BlockId {
  final BlockNumber number;
  const NumberedBlockId(this.number);
  @override
  bool operator ==(Object other) =>
      other is NumberedBlockId && number == other.number;
  @override
  int get hashCode => number.hashCode;
}

final class HashedBlockId extends BlockId {
  final BlockHash hash;
  const HashedBlockId(this.hash);
  @override
  bool operator ==(Object other) =>
      other is HashedBlockId && hash == other.hash;
  @override
  int get hashCode => hash.hashCode;
}

final class Calldata {
  final List<Felt> values;
  Calldata(Iterable<Felt> values) : values = List.unmodifiable(values);
}

final class FunctionCall {
  final ContractAddress contractAddress;
  final EntryPointSelector entryPointSelector;
  final Calldata calldata;
  FunctionCall({
    required this.contractAddress,
    required this.entryPointSelector,
    Iterable<Felt> calldata = const [],
  }) : calldata = Calldata(calldata);
}

final class EventFilter {
  final BlockId? fromBlock, toBlock;
  final List<ContractAddress>? addresses;
  final List<List<Felt>>? keys;
  EventFilter({
    this.fromBlock,
    this.toBlock,
    Iterable<ContractAddress>? addresses,
    Iterable<Iterable<Felt>>? keys,
  }) : addresses = addresses == null ? null : List.unmodifiable(addresses),
       keys = keys == null
           ? null
           : List.unmodifiable(keys.map(List<Felt>.unmodifiable));
}

final class ContractStorageKeys {
  final ContractAddress address;
  final List<StorageKey> keys;
  ContractStorageKeys(this.address, Iterable<StorageKey> keys)
    : keys = List.unmodifiable(keys);
}
