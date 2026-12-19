part of '../starknet.dart';

/// Borrows the engine and signer. Share the engine to coordinate sender nonces.
/// Detached prepare methods leave nonce coordination to the caller.
final class Account {
  final TransactionEngine engine;
  final ContractAddress address;
  final ChainId chainId;
  final AccountProfile profile;
  final Signer signer;
  final DeployAccountV3Builder? _deployment;
  RpcProvider get provider => engine.provider;

  const Account._(
    this.engine,
    this.address,
    this.chainId,
    this.profile,
    this.signer,
    this._deployment,
  );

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
    await _verifyChain(engine, chainId);
    final hash = await engine.provider.getClassHashAt(
      blockId: BlockId.latest,
      contractAddress: address,
    );
    if (hash != profile.classHash) {
      throw const StarknetException(FailureKind.configuration, 'accountClass');
    }
    final account = Account._(engine, address, chainId, profile, signer, null);
    await profile.verifySigner(account);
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

  Future<FinalizedTransaction> _prepare(
    TransactionDraft draft,
    TransactionOptions options,
  ) => engine.prepare(
    draft,
    options: options,
    signer: signer,
    signatureEncoder: profile.encodeSignature,
  );

  Future<SubmittedTransaction> _execute(
    TransactionDraft draft,
    TransactionOptions options,
    TransactionCancellation? cancellation,
  ) => engine.execute(
    draft,
    options: options,
    signer: signer,
    signatureEncoder: profile.encodeSignature,
    cancellation: cancellation,
  );

  Future<FinalizedTransaction> prepareInvoke(
    List<FunctionCall> calls, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
  }) async {
    final resolved = _options(AccountOperation.invoke, options);
    return _prepare(await _invoke(calls, v3Options), resolved);
  }

  Future<SubmittedTransaction> execute(
    List<FunctionCall> calls, {
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) async {
    cancellation?._check();
    final resolved = _options(AccountOperation.invoke, options);
    return _execute(await _invoke(calls, v3Options), resolved, cancellation);
  }

  Future<FinalizedTransaction> prepareDeclare({
    required SierraClassForSubmission contractClass,
    required ClassHash compiledClassHash,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
  }) async {
    final resolved = _options(AccountOperation.declare, options);
    return _prepare(
      _declare(contractClass, compiledClassHash, v3Options),
      resolved,
    );
  }

  Future<SubmittedTransaction> declare({
    required SierraClassForSubmission contractClass,
    required ClassHash compiledClassHash,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) async {
    final resolved = _options(AccountOperation.declare, options);
    return _execute(
      _declare(contractClass, compiledClassHash, v3Options),
      resolved,
      cancellation,
    );
  }

  Future<FinalizedTransaction> prepareDeployment({
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
  }) async {
    final resolved = _options(AccountOperation.deployAccount, options);
    return _prepare(_deploy(v3Options), resolved);
  }

  Future<SubmittedTransaction> deploy({
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) async {
    final resolved = _options(AccountOperation.deployAccount, options);
    return _execute(_deploy(v3Options), resolved, cancellation);
  }
}
