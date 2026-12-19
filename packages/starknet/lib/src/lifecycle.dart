part of '../starknet.dart';

final class ResourceBoundsPolicy {
  final int amountPercent, pricePercent;
  const ResourceBoundsPolicy({
    this.amountPercent = 120,
    this.pricePercent = 120,
  });
  ResourceBoundsMapping apply(FeeEstimate fee) {
    if (fee.unit != PriceUnit.fri || amountPercent <= 0 || pricePercent <= 0) {
      throw ArgumentError('Expected positive multipliers and FRI');
    }
    BigInt scale(BigInt value, int percent) =>
        (value * BigInt.from(percent) + BigInt.from(99)) ~/ BigInt.from(100);
    ResourceBounds bounds(BigInt amount, BigInt price) => ResourceBounds(
      maxAmount: scale(amount, amountPercent),
      maxPricePerUnit: scale(price, pricePercent),
    );
    return ResourceBoundsMapping(
      l1Gas: bounds(fee.l1GasConsumed, fee.l1GasPrice),
      l2Gas: bounds(fee.l2GasConsumed, fee.l2GasPrice),
      l1DataGas: bounds(fee.l1DataGasConsumed, fee.l1DataGasPrice),
    );
  }
}

final class FeePolicy {
  final ResourceBoundsPolicy margins;
  final BigInt? maxFee;
  final ResourceBoundsMapping? limits;
  const FeePolicy({
    this.margins = const ResourceBoundsPolicy(),
    this.maxFee,
    this.limits,
  });
  void check(ResourceBoundsMapping bounds, BigInt tip) {
    var sum = BigInt.zero;
    void checkResource(ResourceBounds value, ResourceBounds? limit) {
      if (limit != null &&
          (value.maxAmount > limit.maxAmount ||
              value.maxPricePerUnit > limit.maxPricePerUnit)) {
        throw RangeError('Resource limit exceeded');
      }
      sum += value.maxAmount * value.maxPricePerUnit;
    }

    checkResource(bounds.l1Gas, limits?.l1Gas);
    checkResource(bounds.l2Gas, limits?.l2Gas);
    checkResource(bounds.l1DataGas, limits?.l1DataGas);
    if (maxFee != null && sum + tip * bounds.l2Gas.maxAmount > maxFee!) {
      throw RangeError('Fee limit exceeded');
    }
  }
}

final class TransactionOptions {
  final ChainId? chainId;
  final Nonce? nonce;
  final ResourceBoundsMapping? resourceBounds, queryBounds;
  final BlockId blockId;
  final FeePolicy feePolicy;
  final bool signQuery, simulate;
  const TransactionOptions({
    this.chainId,
    this.nonce,
    this.resourceBounds,
    this.queryBounds,
    this.blockId = BlockId.latest,
    this.feePolicy = const FeePolicy(),
    this.signQuery = false,
    this.simulate = false,
  });
}

final class TransactionCancellation {
  final _signal = Completer<void>();
  void cancel() {
    if (!_signal.isCompleted) _signal.complete();
  }

  Future<T> _race<T>(Future<T> Function() start) {
    _check();
    return Future.any([
      start(),
      _signal.future.then<T>((_) => throw const TransactionCancelled()),
    ]);
  }

  void _check() {
    if (_signal.isCompleted) throw const TransactionCancelled();
  }
}

final class TransactionCancelled implements Exception {
  const TransactionCancelled();
}

final class TransactionWaitOptions {
  final Duration timeout, initialInterval, maxInterval;
  final TransactionFinalityStatus finality;
  const TransactionWaitOptions({
    this.timeout = const Duration(seconds: 120),
    this.initialInterval = const Duration(seconds: 1),
    this.maxInterval = const Duration(seconds: 5),
    this.finality = TransactionFinalityStatus.acceptedOnL2,
  });
}

final class UncertainSubmission implements Exception {
  final TransactionHash transactionHash;
  final StarknetException? cause;
  const UncertainSubmission(this.transactionHash, [this.cause]);
}

final class SubmittedTransaction {
  final TransactionHash transactionHash;
  final RpcProvider _provider;
  const SubmittedTransaction._(this.transactionHash, this._provider);
  Future<TransactionStatus> status() =>
      _provider.getTransactionStatus(transactionHash: transactionHash);

  /// The receipt preserves the execution result, including a possible revert.
  Future<TransactionReceiptWithBlockInfo> waitForReceipt({
    TransactionWaitOptions options = const TransactionWaitOptions(),
    TransactionCancellation? cancellation,
  }) async {
    var delay = options.initialInterval;
    if (delay <= Duration.zero ||
        options.maxInterval < delay ||
        options.timeout <= Duration.zero) {
      throw ArgumentError('Invalid polling duration');
    }
    final clock = Stopwatch()..start();
    Future<T> wait<T>(Future<T> work) {
      final remaining = options.timeout - clock.elapsed;
      if (remaining <= Duration.zero) {
        throw TimeoutException('Receipt deadline reached');
      }
      return work.timeout(remaining);
    }

    Future<TransactionReceiptWithBlockInfo> poll() async {
      while (true) {
        cancellation?._check();
        if (clock.elapsed >= options.timeout) {
          throw TimeoutException('Receipt deadline reached');
        }
        try {
          final response = await wait(
            _provider.getTransactionReceipt(transactionHash: transactionHash),
          );
          final (hash, finality) = switch (response.receipt) {
            TransactionReceiptInvoke(:final value) => (
              value.transactionHash,
              value.finalityStatus,
            ),
            TransactionReceiptDeclare(:final value) => (
              value.transactionHash,
              value.finalityStatus,
            ),
            TransactionReceiptDeploy(:final value) => (
              value.transactionHash,
              value.finalityStatus,
            ),
            TransactionReceiptDeployAccount(:final value) => (
              value.transactionHash,
              value.finalityStatus,
            ),
            TransactionReceiptL1Handler(:final value) => (
              value.transactionHash,
              value.finalityStatus,
            ),
          };
          if (hash != transactionHash) {
            throw const StarknetException(FailureKind.protocol, 'receiptHash');
          }
          if (finality.index >= options.finality.index) return response;
        } on StarknetException catch (e) {
          if (e.rpcCode != 29) rethrow;
        }
        await wait(Future<void>.delayed(delay));
        delay = delay * 2;
        if (delay > options.maxInterval) delay = options.maxInterval;
      }
    }

    if (cancellation == null) return poll();
    return Future.any([
      poll(),
      cancellation._signal.future.then<TransactionReceiptWithBlockInfo>(
        (_) => throw const TransactionCancelled(),
      ),
    ]);
  }
}

final _emptyResource = ResourceBounds(
  maxAmount: BigInt.zero,
  maxPricePerUnit: BigInt.zero,
);
final _queryBounds = ResourceBoundsMapping(
  l1Gas: _emptyResource,
  l2Gas: _emptyResource,
  l1DataGas: _emptyResource,
);

/// Borrows the provider and signers. Use execute for coordinated nonce selection.
final class TransactionEngine {
  final RpcProvider provider;
  TransactionEngine({required this.provider});
  late final _coordinator = native.NativeNonceCoordinator.create();
  // Only signer freshness is local. The native lane owns pending writes.
  final _signerEpochs = <(ChainId, ContractAddress), int>{};
  final _preparingRotation = <(ChainId, ContractAddress)>{};
  int _active = 0;
  bool _closed = false;
  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    (await _coordinator).dispose();
  }

  Future<T> _withLane<T>(
    ChainId chain,
    ContractAddress address,
    Future<T> Function(native.NativeNonceLane) work,
  ) async {
    if (_closed) throw const StarknetException(FailureKind.closed, 'engine');
    if (_active >= 32) {
      throw const StarknetException(FailureKind.overflow, 'engine');
    }
    _active++;
    try {
      final coordinator = await _coordinator;
      final lane = await _call(
        'nonce',
        () => coordinator.acquire(chain: chain.bytes, address: address.bytes),
      );
      try {
        if (_closed) {
          throw const StarknetException(FailureKind.closed, 'engine');
        }
        return await work(lane);
      } finally {
        await lane.release();
        lane.dispose();
      }
    } finally {
      _active--;
    }
  }

  Future<Nonce> _nonce(TransactionDraft draft, BlockId block) async =>
      draft is DeployAccountV3Builder
      ? Nonce.fromBigInt(BigInt.zero)
      : provider.getNonce(blockId: block, contractAddress: await draft.address);

  /// A detached preparation does not reserve the nonce across external signing.
  Future<FinalizedTransaction> prepare(
    TransactionDraft draft, {
    TransactionOptions options = const TransactionOptions(),
    Signer? signer,
    SignatureEncoder? signatureEncoder,
  }) async {
    if (_closed) throw const StarknetException(FailureKind.closed, 'engine');
    return _prepare(
      draft,
      options,
      options.chainId ?? await provider.chainId(),
      options.nonce ?? await _nonce(draft, options.blockId),
      signer,
      signatureEncoder,
    );
  }

  Future<FinalizedTransaction> _prepare(
    TransactionDraft draft,
    TransactionOptions options,
    ChainId chain,
    Nonce nonce,
    Signer? signer,
    SignatureEncoder? encoder, [
    TransactionCancellation? cancellation,
  ]) async {
    var bounds = options.resourceBounds;
    if (bounds == null) {
      final query = await draft.prepareQuery(
        chainId: chain,
        nonce: nonce,
        resourceBounds: options.queryBounds ?? _queryBounds,
      );
      TransactionSignature? signature;
      if (options.signQuery) {
        if (signer == null || encoder == null) {
          throw ArgumentError('Query signing requires signer and encoder');
        }
        Future<Signature> request() => signer.sign(query.request);
        final signatureValue =
            await (cancellation?._race(request) ?? request());
        cancellation?._check();
        signature = encoder(query.request, signatureValue);
      }
      cancellation?._check();
      final fees = await provider.estimateFee(
        transactions: [query.forEstimation(signature)],
        blockId: options.blockId,
        flags: options.signQuery ? {} : {EstimateFeeFlag.skipValidate},
      );
      bounds = options.feePolicy.margins.apply(fees.single);
    }
    options.feePolicy.check(bounds, draft.options.tip);
    return draft.finalize(chainId: chain, nonce: nonce, resourceBounds: bounds);
  }

  Future<SignedTransaction> sign(
    FinalizedTransaction prepared, {
    required Signer signer,
    required SignatureEncoder signatureEncoder,
  }) async {
    if (_closed) throw const StarknetException(FailureKind.closed, 'engine');
    return prepared.attach(
      signatureEncoder(prepared.request, await signer.sign(prepared.request)),
    );
  }

  Future<SubmittedTransaction> submit(SignedTransaction signed) async {
    if (_closed) throw const StarknetException(FailureKind.closed, 'engine');
    if (await provider.chainId() != signed.request.chainId) {
      throw const StarknetException(FailureKind.configuration, 'chainId');
    }
    return _send(signed);
  }

  Future<SubmittedTransaction> _send(SignedTransaction signed) async {
    try {
      final hash = switch (signed.transaction) {
        BroadcastedInvokeTransactionV3 tx =>
          (await provider.addInvokeTransaction(tx)).transactionHash,
        BroadcastedDeclareTransactionV3 tx =>
          (await provider.addDeclareTransaction(tx)).transactionHash,
        BroadcastedDeployAccountTransactionV3 tx =>
          (await provider.addDeployAccountTransaction(tx)).transactionHash,
      };
      if (hash != signed.transactionHash) {
        throw UncertainSubmission(signed.transactionHash);
      }
      return track(hash);
    } on StarknetException catch (e) {
      if (e.submissionOutcome == SubmissionOutcome.unknown) {
        throw UncertainSubmission(signed.transactionHash, e);
      }
      rethrow;
    }
  }

  SubmittedTransaction track(TransactionHash hash) =>
      SubmittedTransaction._(hash, provider);

  Future<SubmittedTransaction?> reconcile(TransactionHash hash) async {
    final submission = track(hash);
    try {
      await submission.status();
      return submission;
    } on StarknetException catch (e) {
      if (e.rpcCode == 29) return null;
      rethrow;
    }
  }

  /// Explicit recovery following independent confirmation of the original outcome.
  Future<void> resolvePending(
    ContractAddress address,
    TransactionHash hash, {
    required bool accepted,
  }) async {
    await _withLane(
      await provider.chainId(),
      address,
      (lane) => _call(
        'resolvePending',
        () =>
            lane.finish(hash: hash.bytes, accepted: accepted, reset: !accepted),
      ),
    );
  }

  Future<SubmittedTransaction> execute(
    TransactionDraft draft, {
    required Signer signer,
    required SignatureEncoder signatureEncoder,
    TransactionOptions options = const TransactionOptions(),
    TransactionCancellation? cancellation,
  }) async {
    cancellation?._check();
    final chain = await provider.chainId();
    if (options.chainId != null && chain != options.chainId) {
      throw const StarknetException(FailureKind.configuration, 'chainId');
    }
    return _withLane(chain, await draft.address, (lane) async {
      await _checkLane(lane);
      return _executeInLane(
        lane,
        draft,
        chain,
        signer,
        signatureEncoder,
        options,
        cancellation,
      );
    });
  }

  Future<void> _checkLane(native.NativeNonceLane lane) async {
    final rotation = await lane.rotation();
    if (rotation != null) {
      throw KeyRotationPending(TransactionHash._fromWire(rotation.first));
    }
    final pending = await lane.pending();
    if (pending != null) {
      throw UncertainSubmission(TransactionHash._fromWire(pending));
    }
  }

  Future<SubmittedTransaction> _executeInLane(
    native.NativeNonceLane lane,
    TransactionDraft draft,
    ChainId chain,
    Signer signer,
    SignatureEncoder signatureEncoder,
    TransactionOptions options,
    TransactionCancellation? cancellation, {
    OwnershipAcceptanceRequest? rotation,
  }) async {
    cancellation?._check();
    final nonce =
        options.nonce ??
        Nonce._fromWire(
          await lane.resolve(
            observed: (await _nonce(draft, options.blockId)).bytes,
          ),
        );
    final prepared = await _prepare(
      draft,
      options,
      chain,
      nonce,
      signer,
      signatureEncoder,
      cancellation,
    );
    cancellation?._check();
    Future<SignedTransaction> signFinal() =>
        sign(prepared, signer: signer, signatureEncoder: signatureEncoder);
    final signed = await (cancellation?._race(signFinal) ?? signFinal());
    cancellation?._check();
    if (options.simulate) {
      final simulation = await provider.simulateTransactions(
        transactions: [
          EstimatableTransactionV3(signed.transaction, query: false),
        ],
        blockId: options.blockId,
      );
      final trace = simulation.transactions.single.trace;
      if (trace is TransactionTraceInvoke &&
          trace.value.executeInvocation is ExecuteInvocationReverted) {
        throw const StarknetException(FailureKind.rpc, 'simulationReverted');
      }
    }
    cancellation?._check();
    if (_closed) throw const StarknetException(FailureKind.closed, 'engine');
    final hash = signed.transactionHash.bytes;
    if (rotation == null) {
      await lane.dispatch(nonce: nonce.bytes, hash: hash);
    } else {
      await lane.dispatchRotation(
        nonce: nonce.bytes,
        hash: hash,
        previous: rotation.currentPublicKey.bytes,
        next: rotation.newPublicKey.bytes,
      );
    }
    try {
      cancellation?._check();
      final result = await _send(signed);
      await lane.finish(hash: hash, accepted: true, reset: false);
      return result;
    } on UncertainSubmission catch (e) {
      SubmittedTransaction? found;
      try {
        found = await reconcile(e.transactionHash);
      } on StarknetException {
        throw e;
      }
      if (found == null) rethrow;
      await lane.finish(hash: hash, accepted: true, reset: false);
      return found;
    } on StarknetException catch (e) {
      await lane.finish(
        hash: hash,
        accepted: false,
        reset: e.submissionRejection == SubmissionRejection.invalidNonce,
      );
      rethrow;
    } on TransactionCancelled {
      await lane.finish(hash: hash, accepted: false, reset: false);
      rethrow;
    }
  }
}
