part of '../starknet.dart';

/// OpenZeppelin Cairo Account 1.0.0, as deployed by Devnet 0.12.0.
final class OpenZeppelinAccountProfile
    implements OutsideExecutionAccountProfile {
  const OpenZeppelinAccountProfile();

  @override
  Calldata encodeTypedDataSignature(Signature signature) =>
      Calldata(_signature(signature).values);

  @override
  Future<bool> verifyTypedDataLocally(
    PublicKey key,
    Felt digest,
    Signature signature,
  ) => verifyStarkSignature(key, digest, signature);

  @override
  Future<bool> verifyTypedDataOnChain(
    Account account,
    Felt digest,
    Signature signature,
  ) => account.isValidSignature(hash: digest, signature: signature);

  @override
  ClassHash get classHash => ClassHash.fromHex(
    '0x05b4b537eaa2399e3aa99c4e2e0208ebd6c71bc1467938cd52c798c601e43564',
  );

  @override
  Set<AccountOperation> get supportedOperations => const {
    AccountOperation.invoke,
    AccountOperation.declare,
    AccountOperation.deployAccount,
  };

  @override
  bool requiresQuerySignature(AccountOperation operation) => false;

  @override
  Future<void> verifySigner(Account account) async {
    final key = await account.signer.publicKey();
    if (key.scheme != SignatureScheme.stark ||
        !Felt._equalBytes(key.bytes, (await account.getPublicKey()).bytes)) {
      throw const StarknetException(FailureKind.configuration, 'accountSigner');
    }
  }

  @override
  Future<Calldata> constructorCalldata(PublicKey publicKey) async {
    if (publicKey.scheme != SignatureScheme.stark ||
        publicKey.bytes.length != 32) {
      throw ArgumentError('Expected a Stark public key');
    }
    await StarknetSdk.initialize();
    final key = await _call(
      'ozConstructor',
      () => native.ozConstructor(key: publicKey.bytes),
    );
    return Calldata([Felt._fromWire(key)]);
  }

  @override
  Future<Calldata> encodeCalls(List<FunctionCall> calls) async {
    if (calls.isEmpty) throw ArgumentError('Supply at least one call');
    final wire = [
      for (final call in calls)
        native.WireFunctionCall(
          address: call.contractAddress.bytes,
          selector: call.entryPointSelector.bytes,
          calldata: [for (final word in call.calldata.values) word.bytes],
        ),
    ];
    await StarknetSdk.initialize();
    final bytes = await _call('ozExecute', () => native.ozExecute(calls: wire));
    return Calldata([
      for (int offset = 0; offset < bytes.length; offset += 32)
        Felt._fromWire(Uint8List.sublistView(bytes, offset, offset + 32)),
    ]);
  }

  @override
  TransactionSignature encodeSignature(
    SigningRequest request,
    Signature signature,
  ) => _signature(signature);

  static TransactionSignature _signature(Signature signature) {
    if (signature.scheme != SignatureScheme.stark ||
        signature.bytes.length != 64) {
      throw ArgumentError('Expected a Stark signature');
    }
    try {
      return TransactionSignature(
        native.ozSignature(bytes: signature.bytes).map(Felt._fromWire),
      );
    } on native.NativeError catch (error) {
      throw StarknetException(
        FailureKind.values.byName(error.kind.name),
        error.operation,
      );
    } catch (_) {
      throw const StarknetException(FailureKind.bridge, 'ozSignature');
    }
  }
}

extension OpenZeppelinAccountOperations on Account {
  void _checkConnected() {
    if (profile is! OpenZeppelinAccountProfile || _deployment != null) {
      throw StateError('Expected a connected OpenZeppelin account');
    }
  }

  Future<Felt> _readAccount(
    String name,
    List<Felt> args,
    BlockId blockId,
  ) async {
    final result = await provider.call(
      request: FunctionCall(
        contractAddress: address,
        entryPointSelector: await selectorFromName(name),
        calldata: args,
      ),
      blockId: blockId,
    );
    if (result.length != 1) throw StarknetException(FailureKind.protocol, name);
    return result.single;
  }

  Future<PublicKey> getPublicKey({BlockId blockId = BlockId.latest}) =>
      _run(() async {
        _checkConnected();
        final key = await _readAccount('get_public_key', [], blockId);
        return PublicKey(SignatureScheme.stark, key.bytes);
      });

  /// Checks the deployed account's SRC-6 response through starknet_call.
  Future<bool> isValidSignature({
    required Felt hash,
    required Signature signature,
    BlockId blockId = BlockId.latest,
  }) => _run(() async {
    _checkConnected();
    final fields = OpenZeppelinAccountProfile._signature(signature).values;
    final result = await _readAccount('is_valid_signature', [
      hash,
      Felt.fromInt(fields.length),
      ...fields,
    ], blockId);
    if (result == Felt.fromHex('0x56414c4944')) return true; // Cairo 'VALID'
    if (result == Felt.fromInt(0)) return false;
    throw const StarknetException(FailureKind.protocol, 'is_valid_signature');
  });
}
