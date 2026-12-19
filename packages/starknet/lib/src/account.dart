part of '../starknet.dart';

/// Borrows the engine and signer. Share the engine to coordinate sender nonces.
/// Detached prepare methods leave nonce coordination to the caller.
final class Account {
  final TransactionEngine engine;
  final ContractAddress address;
  final ChainId chainId;
  final AccountProfile profile;
  Signer _signer;
  Signer get signer => _signer;
  (ChainId, ContractAddress) get _id => (chainId, address);
  int _epoch;
  int _active = 0;
  Completer<void>? _closing;
  bool get isDisposed => _closing != null;
  final DeployAccountV3Builder? _deployment;
  RpcProvider get provider => engine.provider;

  Account._(
    this.engine,
    this.address,
    this.chainId,
    this.profile,
    this._signer,
    this._deployment,
  ) : _epoch = engine._signerEpochs[(chainId, address)] ?? 0;

  void _checkOpen() {
    if (isDisposed) {
      throw const StarknetException(FailureKind.closed, 'account');
    }
  }

  Future<T> _run<T>(Future<T> Function() work) async {
    _checkOpen();
    _active++;
    try {
      return await work();
    } finally {
      if (--_active == 0) _closing?.complete();
    }
  }

  /// Stop accepting work and drain admitted calls. All dependencies are borrowed.
  Future<void> dispose() {
    final closing = _closing;
    if (closing != null) return closing.future;
    final done = _closing = Completer<void>();
    if (_active == 0) done.complete();
    return done.future;
  }

  Future<bool> isDeployed({BlockId blockId = BlockId.latest}) => _run(() async {
    try {
      await provider.getClassHashAt(blockId: blockId, contractAddress: address);
      return true;
    } on StarknetException catch (error) {
      if (error.kind == FailureKind.rpc && error.rpcCode == 20) return false;
      rethrow;
    }
  });

  Future<void> _verifyClass() async {
    await _verifyChain(engine, chainId);
    if (await provider.getClassHashAt(
          blockId: BlockId.latest,
          contractAddress: address,
        ) !=
        profile.classHash) {
      throw const StarknetException(FailureKind.configuration, 'accountClass');
    }
  }

  Future<void> verifySigner() => _run(() async {
    if (_deployment != null) {
      throw StateError('Connect to the deployed account first');
    }
    final epoch = engine._signerEpochs[_id] ?? 0;
    await _verifyClass();
    await profile.verifySigner(this);
    _epoch = epoch;
  });

  static Future<void> _verifyChain(
    TransactionEngine engine,
    ChainId chainId,
  ) async {
    if (await engine.provider.chainId() != chainId) {
      throw const StarknetException(FailureKind.configuration, 'chainId');
    }
  }

  static Future<Account> connect({
    required TransactionEngine engine,
    required ContractAddress address,
    required AccountProfile profile,
    required Signer signer,
    required ChainId chainId,
  }) async {
    final account = Account._(engine, address, chainId, profile, signer, null);
    await account.verifySigner();
    return account;
  }

  /// Derive an address for explicit funding. Reconnect after successful deployment.
  static Future<Account> undeployed({
    required TransactionEngine engine,
    required AccountProfile profile,
    required Signer signer,
    required ChainId chainId,
    required Felt salt,
  }) async {
    if (!profile.supportedOperations.contains(AccountOperation.deployAccount)) {
      throw UnsupportedError('Account deployment');
    }
    await _verifyChain(engine, chainId);
    final draft = DeployAccountV3Builder(
      classHash: profile.classHash,
      salt: salt,
      constructorCalldata: await profile.constructorCalldata(
        await signer.publicKey(),
      ),
    );
    return Account._(
      engine,
      await draft.address,
      chainId,
      profile,
      signer,
      draft,
    );
  }

  TransactionOptions _options(
    AccountOperation operation,
    TransactionOptions options,
  ) {
    _checkOpen();
    if (engine._preparingRotation.contains(_id)) {
      throw const KeyRotationPending(null);
    }
    if (!profile.supportedOperations.contains(operation)) {
      throw UnsupportedError(operation.name);
    }
    if ((_deployment != null) !=
        (operation == AccountOperation.deployAccount)) {
      throw StateError(
        'Account deployment state does not allow this operation',
      );
    }
    if (options.chainId != null && options.chainId != chainId) {
      throw const StarknetException(FailureKind.configuration, 'chainId');
    }
    return TransactionOptions(
      chainId: chainId,
      nonce: options.nonce,
      blockId: options.blockId,
      feePolicy: options.feePolicy,
      resourceBounds: options.resourceBounds,
      queryBounds: options.queryBounds,
      simulate: options.simulate,
      signQuery: options.signQuery || profile.requiresQuerySignature(operation),
    );
  }

  Future<InvokeV3Builder> _invoke(
    List<FunctionCall> calls,
    V3Options? v3Options,
  ) async {
    if (calls.isEmpty) throw ArgumentError('Supply at least one call');
    return InvokeV3Builder(
      senderAddress: address,
      calldata: await profile.encodeCalls(List.unmodifiable(calls)),
      options: v3Options,
    );
  }

  DeclareV3Builder _declare(
    SierraClassForSubmission contractClass,
    ClassHash compiledClassHash,
    V3Options? v3Options,
  ) => DeclareV3Builder(
    senderAddress: address,
    contractClass: contractClass,
    compiledClassHash: compiledClassHash,
    options: v3Options,
  );

  DeployAccountV3Builder _deploy(V3Options? v3Options) {
    final draft = _deployment!;
    return DeployAccountV3Builder(
      classHash: draft.classHash,
      salt: draft.salt,
      constructorCalldata: draft.constructorCalldata,
      options: v3Options,
    );
  }

  Future<T> _withAccountLane<T>(
    Future<T> Function(native.NativeNonceLane) work,
  ) => engine._withLane(chainId, address, (lane) async {
    await engine._checkLane(lane);
    if (_epoch != (engine._signerEpochs[_id] ?? 0)) {
      throw const StarknetException(FailureKind.configuration, 'staleSigner');
    }
    return work(lane);
  });

  Future<FinalizedTransaction> _prepare(
    TransactionDraft draft,
    TransactionOptions options,
  ) => _withAccountLane(
    (_) => engine.prepare(
      draft,
      options: options,
      signer: signer,
      signatureEncoder: profile.encodeSignature,
    ),
  );

  Future<SubmittedTransaction> _execute(
    TransactionDraft draft,
    TransactionOptions options,
    TransactionCancellation? cancellation,
  ) => _withAccountLane((lane) async {
    cancellation?._check();
    await _verifyChain(engine, chainId);
    return engine._executeInLane(
      lane,
      draft,
      chainId,
      signer,
      profile.encodeSignature,
      options,
      cancellation,
    );
  });

  Future<FinalizedTransaction> prepareInvoke(
    List<FunctionCall> calls, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
  }) => _run(() async {
    final resolved = _options(AccountOperation.invoke, options);
    return _prepare(await _invoke(calls, v3Options), resolved);
  });

  Future<SubmittedTransaction> execute(
    List<FunctionCall> calls, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => _run(() async {
    cancellation?._check();
    final resolved = _options(AccountOperation.invoke, options);
    return _execute(await _invoke(calls, v3Options), resolved, cancellation);
  });

  Future<FinalizedTransaction> prepareDeclare({
    required SierraClassForSubmission contractClass,
    required ClassHash compiledClassHash,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
  }) => _run(() async {
    final resolved = _options(AccountOperation.declare, options);
    return _prepare(
      _declare(contractClass, compiledClassHash, v3Options),
      resolved,
    );
  });

  Future<SubmittedTransaction> declare({
    required SierraClassForSubmission contractClass,
    required ClassHash compiledClassHash,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => _run(() async {
    final resolved = _options(AccountOperation.declare, options);
    return _execute(
      _declare(contractClass, compiledClassHash, v3Options),
      resolved,
      cancellation,
    );
  });

  Future<FinalizedTransaction> prepareDeployment({
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
  }) => _run(() async {
    final resolved = _options(AccountOperation.deployAccount, options);
    return _prepare(_deploy(v3Options), resolved);
  });

  Future<SubmittedTransaction> deploy({
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) => _run(() async {
    final resolved = _options(AccountOperation.deployAccount, options);
    return _execute(_deploy(v3Options), resolved, cancellation);
  });
}
