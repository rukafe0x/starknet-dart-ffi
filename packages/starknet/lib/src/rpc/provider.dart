part of '../../starknet.dart';

/// Configuration for an HTTP or HTTPS connection.
final class RpcProviderOptions {
  final Uri url;
  final bool allowLocalHttp;
  final Duration requestTimeout;
  final Duration connectTimeout;
  final Map<String, String> headers;
  final String userAgent;

  /// Maximum attempts for eligible reads. Each write is attempted once.
  final int maxAttempts;
  final int maxResponseBytes;
  final bool verifyRpcVersion;

  RpcProviderOptions({
    required this.url,
    this.allowLocalHttp = false,
    this.requestTimeout = const Duration(seconds: 10),
    this.connectTimeout = const Duration(seconds: 5),
    Map<String, String> headers = const {},
    this.userAgent = 'starknet-dart-ffi/0.1.0',
    this.maxAttempts = 1,
    this.maxResponseBytes = 16 * 1024 * 1024,
    this.verifyRpcVersion = false,
  }) : headers = Map.unmodifiable(headers);

  native.WireHttpOptions _wire() {
    if (requestTimeout.inMilliseconds < 1 ||
        requestTimeout > const Duration(minutes: 5) ||
        connectTimeout.inMilliseconds < 1 ||
        connectTimeout > requestTimeout ||
        maxAttempts < 1 ||
        maxAttempts > 5 ||
        maxResponseBytes < 1 ||
        maxResponseBytes > 64 * 1024 * 1024) {
      throw const StarknetException(FailureKind.configuration, 'open');
    }
    return native.WireHttpOptions(
      endpoint: url.toString(),
      allowLocalHttp: allowLocalHttp,
      requestTimeoutMs: requestTimeout.inMilliseconds,
      connectTimeoutMs: connectTimeout.inMilliseconds,
      maxResponseBytes: maxResponseBytes,
      maxAttempts: maxAttempts,
      headers: [
        for (final item in headers.entries)
          native.WireHttpHeader(name: item.key, value: item.value),
      ],
      userAgent: userAgent,
      verifyVersion: verifyRpcVersion,
    );
  }
}

/// A reusable Starknet provider for HTTP and HTTPS.
final class RpcProvider {
  final native.NativeHttpProvider _native;
  Future<void>? _closing;
  int _writes = 0;
  RpcProvider._(this._native);

  static Future<RpcProvider> open(RpcProviderOptions options) async {
    final wire = options._wire();
    await StarknetSdk.initialize();
    return RpcProvider._(
      await _call('open', () => native.NativeHttpProvider.open(options: wire)),
    );
  }

  Future<T> _read<T>(String operation, Future<T> Function() action) async {
    if (_closing != null) {
      throw StarknetException(FailureKind.closed, operation);
    }
    return _call(operation, action);
  }

  /// Cancels pending requests and releases the native provider. Safe to repeat.
  Future<void> dispose() => _closing ??= _shutdown();
  Future<void> _shutdown() async {
    try {
      await _call('dispose', _native.close);
    } finally {
      _native.dispose();
    }
  }

  /// Submits an externally prepared v3 invoke transaction.
  Future<InvokeTransactionResult> addInvokeTransaction(
    BroadcastedInvokeTransactionV3 transaction,
  ) => _submit(
    'addInvokeTransaction',
    transaction._inputBytes,
    transaction._wire,
    (tx) async {
      final result = await _native.addInvokeTransaction(tx: tx);
      return InvokeTransactionResult._(
        TransactionHash._fromWire(result.transactionHash),
      );
    },
  );

  /// Submits an externally prepared v3 Sierra class declaration.
  Future<DeclareTransactionResult> addDeclareTransaction(
    BroadcastedDeclareTransactionV3 transaction,
  ) => _submit(
    'addDeclareTransaction',
    transaction._inputBytes,
    transaction._wire,
    (tx) async {
      final result = await _native.addDeclareTransaction(tx: tx);
      return DeclareTransactionResult._(
        TransactionHash._fromWire(result.transactionHash),
        ClassHash._fromWire(result.classHash),
      );
    },
  );

  /// Submits an externally prepared v3 account deployment.
  Future<DeployAccountTransactionResult> addDeployAccountTransaction(
    BroadcastedDeployAccountTransactionV3 transaction,
  ) => _submit(
    'addDeployAccountTransaction',
    transaction._inputBytes,
    transaction._wire,
    (tx) async {
      final result = await _native.addDeployAccountTransaction(tx: tx);
      return DeployAccountTransactionResult._(
        TransactionHash._fromWire(result.transactionHash),
        ContractAddress._fromWire(result.contractAddress),
      );
    },
  );

  Future<T> _submit<W, T>(
    String operation,
    int inputBytes,
    W Function() pack,
    Future<T> Function(W) send,
  ) async {
    StarknetException notSent(FailureKind kind) =>
        StarknetException._submission(
          kind,
          operation,
          SubmissionOutcome.notSent,
        );
    if (_closing != null) throw notSent(FailureKind.closed);
    if (_writes >= 2 || inputBytes > 16 * 1024 * 1024) {
      throw notSent(FailureKind.overflow);
    }
    _writes++;
    try {
      final W wire;
      try {
        wire = inputBytes >= 128 * 1024 ? await Isolate.run(pack) : pack();
      } catch (_) {
        throw notSent(FailureKind.bridge);
      }
      if (_closing != null) throw notSent(FailureKind.closed);
      return await _call(operation, () => send(wire), submitting: true);
    } finally {
      _writes--;
    }
  }

  Future<RpcVersion> specVersion() => _read('specVersion', () async {
    final v = await _native.specVersion();
    return RpcVersion._(v.major, v.minor, v.patch, v.text);
  });
  Future<ChainId> chainId() =>
      _read('chainId', () async => ChainId._(await _native.chainId()));
  Future<BigInt> blockNumber() => _read('blockNumber', _native.blockNumber);
  Future<BlockHashAndNumber> blockHashAndNumber() => _read(
    'blockHashAndNumber',
    () async =>
        BlockHashAndNumber._fromWire(await _native.blockHashAndNumber()),
  );
  Future<SyncStatusType> syncing() => _read(
    'syncing',
    () async => SyncStatusType._fromWire(await _native.syncing()),
  );

  Future<MaybePreConfirmedBlockWithTxHashes> getBlockWithTxHashes({
    required BlockId blockId,
  }) => _read(
    'getBlockWithTxHashes',
    () async => MaybePreConfirmedBlockWithTxHashes._fromWire(
      await _native.getBlockWithTxHashes(id: blockId._wire()),
    ),
  );
  Future<MaybePreConfirmedBlockWithTxs> getBlockWithTxs({
    required BlockId blockId,
    bool includeProofFacts = false,
  }) => _read(
    'getBlockWithTxs',
    () async => MaybePreConfirmedBlockWithTxs._fromWire(
      await _native.getBlockWithTxs(
        id: blockId._wire(),
        proofFacts: includeProofFacts,
      ),
    ),
  );
  Future<MaybePreConfirmedBlockWithReceipts> getBlockWithReceipts({
    required BlockId blockId,
    bool includeProofFacts = false,
  }) => _read(
    'getBlockWithReceipts',
    () async => MaybePreConfirmedBlockWithReceipts._fromWire(
      await _native.getBlockWithReceipts(
        id: blockId._wire(),
        proofFacts: includeProofFacts,
      ),
    ),
  );
  Future<BigInt> getBlockTransactionCount({required BlockId blockId}) => _read(
    'getBlockTransactionCount',
    () => _native.getBlockTransactionCount(id: blockId._wire()),
  );
  Future<MaybePreConfirmedStateUpdate> getStateUpdate({
    required BlockId blockId,
    List<ContractAddress>? contractAddresses,
  }) => _read(
    'getStateUpdate',
    () async => MaybePreConfirmedStateUpdate._fromWire(
      await _native.getStateUpdate(
        id: blockId._wire(),
        addresses: contractAddresses?.map((item) => item.bytes).toList(),
      ),
    ),
  );

  Future<Transaction> getTransactionByHash({
    required TransactionHash transactionHash,
    bool includeProofFacts = false,
  }) => _read(
    'getTransactionByHash',
    () async => Transaction._fromWire(
      await _native.getTransactionByHash(
        hash: transactionHash.bytes,
        proofFacts: includeProofFacts,
      ),
    ),
  );
  Future<Transaction> getTransactionByBlockIdAndIndex({
    required BlockId blockId,
    required int index,
    bool includeProofFacts = false,
  }) => _read('getTransactionByBlockIdAndIndex', () async {
    if (index < 0) {
      throw const StarknetException(
        FailureKind.invalidParameters,
        'getTransactionByBlockIdAndIndex',
      );
    }
    return Transaction._fromWire(
      await _native.getTransactionByBlockIdAndIndex(
        id: blockId._wire(),
        index: BigInt.from(index),
        proofFacts: includeProofFacts,
      ),
    );
  });
  Future<TransactionReceiptWithBlockInfo> getTransactionReceipt({
    required TransactionHash transactionHash,
  }) => _read(
    'getTransactionReceipt',
    () async => TransactionReceiptWithBlockInfo._fromWire(
      await _native.getTransactionReceipt(hash: transactionHash.bytes),
    ),
  );
  Future<TransactionStatus> getTransactionStatus({
    required TransactionHash transactionHash,
  }) => _read(
    'getTransactionStatus',
    () async => TransactionStatus._fromWire(
      await _native.getTransactionStatus(hash: transactionHash.bytes),
    ),
  );
  Future<List<MessageStatus>> getMessagesStatus({
    required L1TransactionHash transactionHash,
  }) => _read(
    'getMessagesStatus',
    () async => List.unmodifiable(
      (await _native.getMessagesStatus(l1Hash: transactionHash.bytes))
          .map(MessageStatus._fromWire),
    ),
  );

  Future<GetStorageAtResult> getStorageAt({
    required ContractAddress contractAddress,
    required StorageKey key,
    required BlockId blockId,
    bool includeLastUpdateBlock = false,
  }) => _read(
    'getStorageAt',
    () async => GetStorageAtResult._fromWire(
      await _native.getStorageAt(
        address: contractAddress.bytes,
        storageKey: key.bytes,
        id: blockId._wire(),
        includeLastUpdate: includeLastUpdateBlock,
      ),
    ),
  );
  Future<ContractClass> getClass({
    required BlockId blockId,
    required ClassHash classHash,
  }) => _read(
    'getClass',
    () async => ContractClass._fromWire(
      await _native.getClass(id: blockId._wire(), hash: classHash.bytes),
    ),
  );
  Future<ClassHash> getClassHashAt({
    required BlockId blockId,
    required ContractAddress contractAddress,
  }) => _read(
    'getClassHashAt',
    () async => ClassHash._fromWire(
      await _native.getClassHashAt(
        id: blockId._wire(),
        address: contractAddress.bytes,
      ),
    ),
  );
  Future<ContractClass> getClassAt({
    required BlockId blockId,
    required ContractAddress contractAddress,
  }) => _read(
    'getClassAt',
    () async => ContractClass._fromWire(
      await _native.getClassAt(
        id: blockId._wire(),
        address: contractAddress.bytes,
      ),
    ),
  );
  Future<Nonce> getNonce({
    required BlockId blockId,
    required ContractAddress contractAddress,
  }) => _read(
    'getNonce',
    () async => Nonce._fromWire(
      await _native.getNonce(
        id: blockId._wire(),
        address: contractAddress.bytes,
      ),
    ),
  );
  Future<List<Felt>> call({
    required FunctionCall request,
    required BlockId blockId,
  }) => _read(
    'call',
    () async => List.unmodifiable(
      (await _native.call(
        request: native.WireFunctionCall(
          address: request.contractAddress.bytes,
          selector: request.entryPointSelector.bytes,
          calldata: request.calldata.values.map((item) => item.bytes).toList(),
        ),
        id: blockId._wire(),
      )).map(Felt._fromWire),
    ),
  );

  /// Pass the returned continuation token verbatim to request the next page.
  Future<EventsPage> getEvents({
    required EventFilter filter,
    required int chunkSize,
    String? continuationToken,
  }) => _read('getEvents', () async {
    if (chunkSize < 1 || chunkSize > 0xffffffff) {
      throw const StarknetException(FailureKind.invalidParameters, 'getEvents');
    }
    return EventsPage._fromWire(
      await _native.getEvents(
        query: native.WireEventQuery(
          fromBlock: filter.fromBlock?._wire(),
          toBlock: filter.toBlock?._wire(),
          addresses: filter.addresses?.map((item) => item.bytes).toList(),
          keys: filter.keys
              ?.map((group) => group.map((item) => item.bytes).toList())
              .toList(),
          chunkSize: chunkSize,
          continuationToken: continuationToken,
        ),
      ),
    );
  });
  Future<StorageProof> getStorageProof({
    required BlockId blockId,
    List<ClassHash> classHashes = const [],
    List<ContractAddress> addresses = const [],
    List<ContractStorageKeys> storageKeys = const [],
  }) => _read(
    'getStorageProof',
    () async => StorageProof._fromWire(
      await _native.getStorageProof(
        id: blockId._wire(),
        classHashes: classHashes.map((item) => item.bytes).toList(),
        addresses: addresses.map((item) => item.bytes).toList(),
        groups: storageKeys
            .map(
              (group) => native.WireProofStorageKeys(
                address: group.address.bytes,
                keys: group.keys.map((key) => key.bytes).toList(),
              ),
            )
            .toList(),
      ),
    ),
  );

  Future<TransactionTrace> traceTransaction({
    required TransactionHash transactionHash,
  }) => _read(
    'traceTransaction',
    () async => TransactionTrace._fromWire(
      await _native.traceTransaction(hash: transactionHash.bytes),
    ),
  );
  Future<TraceBlockTransactionsResult> traceBlockTransactions({
    required BlockId blockId,
    bool includeInitialReads = false,
  }) => _read(
    'traceBlockTransactions',
    () async => TraceBlockTransactionsResult._fromWire(
      await _native.traceBlockTransactions(
        id: blockId._wire(),
        initialReads: includeInitialReads,
      ),
    ),
  );
}
