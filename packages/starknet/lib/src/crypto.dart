part of '../starknet.dart';

final class Uint256 {
  final BigInt low, high;
  Uint256.fromLimbs({required BigInt low, required BigInt high})
    : low = _checkedUnsigned(low, 128, 'low'),
      high = _checkedUnsigned(high, 128, 'high');
  factory Uint256.fromBigInt(BigInt value) {
    _checkedUnsigned(value, 256, 'value');
    return Uint256.fromLimbs(low: value.toUnsigned(128), high: value >> 128);
  }
  BigInt toBigInt() => low | (high << 128);
  List<Felt> toCalldata() =>
      List.unmodifiable([Felt.fromBigInt(low), Felt.fromBigInt(high)]);
  @override
  bool operator ==(Object other) =>
      other is Uint256 && low == other.low && high == other.high;
  @override
  int get hashCode => Object.hash(low, high);
}

Future<Uint8List> _digest(native.WireDigest kind, Uint8List input) async {
  await StarknetSdk.initialize();
  return _call(kind.name, () => native.digest(kind: kind, input: input));
}

Future<Felt> _one(native.WireDigest kind, Uint8List bytes) async =>
    Felt._fromWire(await _digest(kind, bytes));

Future<Felt> pedersen(Felt a, Felt b) =>
    _one(native.WireDigest.pedersen, _packFelts([a, b]));
Future<Felt> poseidon(Felt a, Felt b) =>
    _one(native.WireDigest.poseidon, _packFelts([a, b]));
Future<Felt> pedersenHashMany(List<Felt> values) =>
    _one(native.WireDigest.pedersenMany, _packFelts(values));
Future<Felt> poseidonHashMany(List<Felt> values) =>
    _one(native.WireDigest.poseidonMany, _packFelts(values));
Future<List<Felt>> _batch(
  native.WireDigest kind,
  List<(Felt, Felt)> pairs,
) async {
  if (pairs.length > 4096) throw RangeError('Maximum 4096 pairs');
  final bytes = await _digest(
    kind,
    _packFelts([
      for (final (a, b) in pairs) ...[a, b],
    ]),
  );
  return List.unmodifiable([
    for (var i = 0; i < bytes.length; i += 32)
      Felt._fromWire(Uint8List.sublistView(bytes, i, i + 32)),
  ]);
}

Future<List<Felt>> pedersenBatch(List<(Felt, Felt)> pairs) =>
    _batch(native.WireDigest.pedersen, pairs);
Future<List<Felt>> poseidonBatch(List<(Felt, Felt)> pairs) =>
    _batch(native.WireDigest.poseidon, pairs);
Future<Felt> starknetKeccak(Uint8List data) =>
    _one(native.WireDigest.keccak, Uint8List.fromList(data));
Future<EntryPointSelector> selectorFromName(String name) async =>
    EntryPointSelector._fromWire(
      await _digest(native.WireDigest.selector, utf8.encode(name)),
    );

enum CompiledClassHashAlgorithm { poseidon, blake2s }

Future<ClassHash> sierraClassHash(String artifact) async => ClassHash._fromWire(
  await _digest(native.WireDigest.sierra, utf8.encode(artifact)),
);
Future<ClassHash> compiledClassHash(
  String artifact, {
  required CompiledClassHashAlgorithm algorithm,
}) async => ClassHash._fromWire(
  await _digest(
    algorithm == CompiledClassHashAlgorithm.poseidon
        ? native.WireDigest.casmPoseidon
        : native.WireDigest.casmBlake2S,
    utf8.encode(artifact),
  ),
);

Future<ContractAddress> calculateContractAddress({
  required Felt salt,
  required ClassHash classHash,
  required Calldata constructorCalldata,
  ContractAddress? deployer,
}) async {
  await StarknetSdk.initialize();
  return ContractAddress._fromWire(
    await _call(
      'contractAddress',
      () => native.contractAddress(
        salt: salt.bytes,
        classHash: classHash.bytes,
        args: _packFelts(constructorCalldata.values),
        deployer: deployer?.bytes ?? Uint8List(32),
      ),
    ),
  );
}

extension type const SignatureScheme(String id) {
  static const stark = SignatureScheme('stark-ecdsa-v1');
}

sealed class _Encoded {
  final SignatureScheme scheme;
  final Uint8List bytes;
  _Encoded(this.scheme, Uint8List data)
    : bytes = Uint8List.fromList(data).asUnmodifiableView() {
    if (data.isEmpty || data.length > 65536 || scheme.id.isEmpty) {
      throw ArgumentError('Invalid signature or key encoding');
    }
  }
}

final class Signature extends _Encoded {
  Signature(super.scheme, super.data);
}

final class PublicKey extends _Encoded {
  PublicKey(super.scheme, super.data);
}

enum SigningPurpose { query, transaction }

final class SigningRequest {
  final TransactionHash digest;
  final ChainId chainId;
  final SigningPurpose purpose;
  final BroadcastTransactionV3 transaction;
  const SigningRequest._(
    this.digest,
    this.chainId,
    this.purpose,
    this.transaction,
  );
}

final class SignerCapabilities {
  final bool interactive, canVerifyLocally;
  const SignerCapabilities({
    this.interactive = false,
    this.canVerifyLocally = false,
  });
}

abstract interface class Signer {
  SignerCapabilities get capabilities;
  Future<PublicKey> publicKey();
  Future<Signature> sign(SigningRequest request);
  Future<void> dispose();
}

Future<bool> verifyStarkSignature(
  PublicKey key,
  Felt hash,
  Signature signature,
) async {
  if (key.scheme != SignatureScheme.stark ||
      signature.scheme != SignatureScheme.stark) {
    return false;
  }
  await StarknetSdk.initialize();
  return _call(
    'verify',
    () => native.verifyStark(
      key: key.bytes,
      hash: hash.bytes,
      signature: signature.bytes,
    ),
  );
}

/// Development keys only. Upstream has no constant-time or audit guarantee.
final class StarkSigner implements OwnershipAcceptanceSigner, TypedDataSigner {
  final native.NativeDevelopmentSigner _handle;
  Future<void>? _closing;
  StarkSigner._(this._handle);
  static Future<StarkSigner> generate() => _create(null);

  /// Takes ownership of a writable buffer. Managed runtimes may retain copies.
  static Future<StarkSigner> importKey(Uint8List bytes) async {
    late final Uint8List copy;
    try {
      if (bytes.length != 32) {
        throw ArgumentError('Expected 32 private key bytes');
      }
      copy = Uint8List.fromList(bytes);
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
    try {
      return await _create(copy);
    } finally {
      copy.fillRange(0, copy.length, 0);
    }
  }

  static Future<StarkSigner> _create(Uint8List? secret) async {
    await StarknetSdk.initialize();
    return StarkSigner._(
      await _call(
        'createSigner',
        () => native.NativeDevelopmentSigner.create(secret: secret),
      ),
    );
  }

  @override
  SignerCapabilities get capabilities =>
      const SignerCapabilities(canVerifyLocally: true);
  void _check() {
    if (_closing != null) {
      throw const StarknetException(FailureKind.closed, 'signer');
    }
  }

  @override
  Future<PublicKey> publicKey() async {
    _check();
    return PublicKey(
      SignatureScheme.stark,
      await _call('publicKey', _handle.publicKey),
    );
  }

  @override
  Future<Signature> sign(SigningRequest request) => signDigest(request.digest);
  @override
  Future<Signature> signOwnershipAcceptance(
    OwnershipAcceptanceRequest request,
  ) async {
    final key = await publicKey();
    if (!Felt._equalBytes(key.bytes, request.newPublicKey.bytes)) {
      throw const StarknetException(
        FailureKind.configuration,
        'acceptanceSigner',
      );
    }
    return signDigest(request.digest);
  }

  @override
  Future<Signature> signTypedData(TypedDataSigningRequest request) =>
      signDigest(request.digest);

  Future<Signature> signDigest(Felt digest) async {
    _check();
    return Signature(
      SignatureScheme.stark,
      await _call('sign', () => _handle.sign(hash: digest.bytes)),
    );
  }

  @override
  Future<void> dispose() => _closing ??= _close();
  Future<void> _close() async {
    try {
      await _handle.close();
    } finally {
      _handle.dispose();
    }
  }
}
