part of '../starknet.dart';

/// Optional authorization capability for the incoming owner.
abstract interface class OwnershipAcceptanceSigner implements Signer {
  Future<Signature> signOwnershipAcceptance(OwnershipAcceptanceRequest request);
}

/// Chain and class identify the requested action for external signers. Only
/// the address and previous key enter the OpenZeppelin 1.0.0 message.
final class OwnershipAcceptanceRequest {
  final ChainId chainId;
  final ContractAddress accountAddress;
  final ClassHash accountClassHash;
  final PublicKey currentPublicKey, newPublicKey;
  final Felt digest;

  const OwnershipAcceptanceRequest._(
    this.chainId,
    this.accountAddress,
    this.accountClassHash,
    this.currentPublicKey,
    this.newPublicKey,
    this.digest,
  );
}

final class KeyRotationPending implements Exception {
  final TransactionHash? transactionHash;
  const KeyRotationPending(this.transactionHash);
}

/// Track the transaction even if the owning account has been disposed.
/// Only a verified successful receipt can change the account's signer.
final class KeyRotation {
  final Account _account;
  final SubmittedTransaction _submitted;
  final OwnershipAcceptanceSigner _replacement;
  final PublicKey previousPublicKey, newPublicKey;
  bool _completed = false;

  KeyRotation._(
    this._account,
    this._submitted,
    this._replacement,
    this.previousPublicKey,
    this.newPublicKey,
  );

  TransactionHash get transactionHash => _submitted.transactionHash;
  Future<TransactionStatus> status() => _submitted.status();

  Future<TransactionReceiptWithBlockInfo> waitForReceipt({
    TransactionWaitOptions options = const TransactionWaitOptions(),
    TransactionCancellation? cancellation,
  }) async {
    final receipt = await _submitted.waitForReceipt(
      options: TransactionWaitOptions(
        timeout: options.timeout,
        initialInterval: options.initialInterval,
        maxInterval: options.maxInterval,
        finality: options.finality == TransactionFinalityStatus.preConfirmed
            ? TransactionFinalityStatus.acceptedOnL2
            : options.finality,
      ),
      cancellation: cancellation,
    );
    if (!_completed && !_account.isDisposed) {
      await _account._run(
        () => _account.engine._withLane(
          _account.chainId,
          _account.address,
          (lane) => _confirm(lane, receipt, cancellation),
        ),
      );
    }
    return receipt;
  }

  Future<void> _confirm(
    native.NativeNonceLane lane,
    TransactionReceiptWithBlockInfo receipt,
    TransactionCancellation? cancellation,
  ) async {
    if (_completed) return;
    cancellation?._check();
    final marker = await lane.rotation();
    if (marker == null ||
        !Felt._equalBytes(marker.first, transactionHash.bytes)) {
      // Another handle already resolved this rotation. Never replay it.
      _completed = true;
      return;
    }
    final block = receipt.block;
    final tx = receipt.receipt;
    if (block is! ReceiptBlockBlock || tx is! TransactionReceiptInvoke) {
      throw const StarknetException(FailureKind.protocol, 'rotationReceipt');
    }
    final succeeded = tx.value.executionResult is ExecutionResultSucceeded;
    final expected = succeeded ? newPublicKey : previousPublicKey;
    await _account._verifyClass();
    final atBlock = await _account.getPublicKey(
      blockId: BlockId.hash(block.blockHash),
    );
    final latest = await _account.getPublicKey();
    if (!_sameKey(atBlock, expected) || !_sameKey(latest, expected)) {
      throw const StarknetException(
        FailureKind.configuration,
        'rotationKeyMismatch',
      );
    }
    if (succeeded && !_sameKey(await _replacement.publicKey(), newPublicKey)) {
      throw const StarknetException(
        FailureKind.configuration,
        'replacementSigner',
      );
    }
    cancellation?._check();
    _account._checkOpen();
    await _call(
      'confirmRotation',
      () => lane.confirmRotation(hash: transactionHash.bytes),
    );
    if (succeeded) {
      final epoch = (_account.engine._signerEpochs[_account._id] ?? 0) + 1;
      _account.engine._signerEpochs[_account._id] = epoch;
      if (!_account.isDisposed) {
        _account._signer = _replacement;
        _account._epoch = epoch;
      }
    }
    _completed = true;
  }
}

bool _sameKey(PublicKey a, PublicKey b) =>
    a.scheme == b.scheme && Felt._equalBytes(a.bytes, b.bytes);

extension OpenZeppelinKeyRotation on Account {
  /// Submit a self-call authorized by the current owner. Await the returned
  /// handle's receipt to install the new signer. Both signers are borrowed.
  Future<KeyRotation> rotateKey({
    required OwnershipAcceptanceSigner newSigner,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => _run(() async {
    _checkConnected();
    cancellation?._check();
    final resolved = _options(AccountOperation.invoke, options);
    return _withAccountLane((lane) async {
      engine._preparingRotation.add(_id);
      try {
        cancellation?._check();
        await _verifyClass();
        final current = await getPublicKey();
        if (!_sameKey(current, await signer.publicKey())) {
          throw const StarknetException(
            FailureKind.configuration,
            'accountSigner',
          );
        }
        Future<PublicKey> readKey() => newSigner.publicKey();
        final next = await (cancellation?._race(readKey) ?? readKey());
        await profile.constructorCalldata(next);
        if (_sameKey(current, next)) {
          throw ArgumentError('Choose a different owner');
        }
        final digest = Felt._fromWire(
          await _call(
            'ownershipDigest',
            () => native.ozOwnershipDigest(
              address: address.bytes,
              current: current.bytes,
            ),
          ),
        );
        final request = OwnershipAcceptanceRequest._(
          chainId,
          address,
          profile.classHash,
          current,
          next,
          digest,
        );
        Future<Signature> accept() =>
            newSigner.signOwnershipAcceptance(request);
        final signature = await (cancellation?._race(accept) ?? accept());
        cancellation?._check();
        if (!await verifyStarkSignature(next, digest, signature)) {
          throw const StarknetException(
            FailureKind.invalidParameters,
            'ownershipAcceptance',
          );
        }
        final args = await _call(
          'rotationCalldata',
          () => native.ozRotation(key: next.bytes, acceptance: signature.bytes),
        );
        final call = FunctionCall(
          contractAddress: address,
          entryPointSelector: await selectorFromName('set_public_key'),
          calldata: args.map(Felt._fromWire),
        );
        final draft = await _invoke([call], v3Options);
        _checkOpen();
        final submitted = await engine._executeInLane(
          lane,
          draft,
          chainId,
          signer,
          profile.encodeSignature,
          resolved,
          cancellation,
          rotation: request,
        );
        return KeyRotation._(this, submitted, newSigner, current, next);
      } finally {
        engine._preparingRotation.remove(_id);
      }
    });
  });

  /// Recover a pending submission on this engine. A missing transaction is
  /// inconclusive. After restarting, check the receipt and reconnect explicitly.
  Future<KeyRotation?> reconcileKeyRotation({
    required TransactionHash transactionHash,
    required OwnershipAcceptanceSigner newSigner,
    TransactionCancellation? cancellation,
  }) => _run(() async {
    _checkConnected();
    cancellation?._check();
    await _verifyClass();
    final marker = await engine._withLane(
      chainId,
      address,
      (lane) => lane.rotation(),
    );
    if (marker == null ||
        !Felt._equalBytes(marker.first, transactionHash.bytes)) {
      throw const StarknetException(
        FailureKind.configuration,
        'pendingRotation',
      );
    }
    final next = PublicKey(SignatureScheme.stark, marker[2]);
    if (!_sameKey(next, await newSigner.publicKey())) {
      throw const StarknetException(
        FailureKind.configuration,
        'replacementSigner',
      );
    }
    Future<KeyRotation?> recover() async {
      final submitted = await engine.reconcile(transactionHash);
      if (submitted == null) return null;
      final Transaction transaction;
      try {
        transaction = await provider.getTransactionByHash(
          transactionHash: transactionHash,
        );
      } on StarknetException catch (error) {
        if (error.rpcCode == 29) return null;
        rethrow;
      }
      if (transaction case TransactionInvoke(
        value: InvokeTransactionV3Variant(:final value),
      )) {
        final data = value.calldata;
        final selector = await selectorFromName('set_public_key');
        if (value.transactionHash == transactionHash &&
            value.senderAddress == address &&
            data.length == 8 &&
            data[0] == Felt.fromInt(1) &&
            Felt._equalBytes(data[1].bytes, address.bytes) &&
            Felt._equalBytes(data[2].bytes, selector.bytes) &&
            data[3] == Felt.fromInt(4) &&
            Felt._equalBytes(data[4].bytes, next.bytes) &&
            data[5] == Felt.fromInt(2)) {
          return KeyRotation._(
            this,
            submitted,
            newSigner,
            PublicKey(SignatureScheme.stark, marker[1]),
            next,
          );
        }
      }
      throw const StarknetException(
        FailureKind.protocol,
        'rotationTransaction',
      );
    }

    return cancellation?._race(recover) ?? recover();
  });
}
