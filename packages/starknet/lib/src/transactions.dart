part of '../starknet.dart';

abstract final class TransactionHasher {
  static Future<TransactionHash> hash(
    BroadcastTransactionV3 transaction, {
    required ChainId chainId,
    bool query = false,
  }) async {
    await StarknetSdk.initialize();
    final input = EstimatableTransactionV3(transaction, query: query);
    return TransactionHash._fromWire(
      await _call(
        'transactionHash',
        () => native.transactionDigest(
          transaction: input._wire(),
          chainId: chainId.bytes,
        ),
      ),
    );
  }
}

typedef SignatureEncoder = TransactionSignature Function(
  SigningRequest request,
  Signature signature,
);

/// Provides the common v3 parameters independently of fee and nonce resolution.
final class V3Options {
  final BigInt tip;
  final List<Felt> paymasterData;
  final DataAvailabilityMode nonceMode, feeMode;
  V3Options({
    BigInt? tip,
    Iterable<Felt> paymasterData = const [],
    this.nonceMode = DataAvailabilityMode.l1,
    this.feeMode = DataAvailabilityMode.l1,
  }) : tip = _checkedUnsigned(tip ?? BigInt.zero, 64, 'tip'),
       paymasterData = List.unmodifiable(paymasterData);
}

sealed class TransactionDraft {
  final V3Options options;
  TransactionDraft(V3Options? options) : options = options ?? V3Options();
  Future<ContractAddress> get address;
  BroadcastTransactionV3 _build(V3TransactionFields fields);
  BroadcastTransactionV3 _transaction(
    Nonce nonce,
    ResourceBoundsMapping bounds,
    TransactionSignature signature,
  ) => _build(
    V3TransactionFields(
      signature: signature,
      nonce: nonce,
      resourceBounds: bounds,
      tip: options.tip,
      paymasterData: options.paymasterData,
      nonceDataAvailabilityMode: options.nonceMode,
      feeDataAvailabilityMode: options.feeMode,
    ),
  );

  Future<SigningRequest> _request(
    ChainId chainId,
    Nonce nonce,
    ResourceBoundsMapping bounds,
    SigningPurpose purpose,
  ) async {
    final transaction = _transaction(nonce, bounds, TransactionSignature([]));
    final digest = await TransactionHasher.hash(
      transaction,
      chainId: chainId,
      query: purpose == SigningPurpose.query,
    );
    return SigningRequest._(digest, chainId, purpose, transaction);
  }

  Future<FinalizedTransaction> finalize({
    required ChainId chainId,
    required Nonce nonce,
    required ResourceBoundsMapping resourceBounds,
  }) async => FinalizedTransaction._(
    this,
    await _request(chainId, nonce, resourceBounds, SigningPurpose.transaction),
  );

  Future<PreparedQueryTransaction> prepareQuery({
    required ChainId chainId,
    required Nonce nonce,
    required ResourceBoundsMapping resourceBounds,
  }) async => PreparedQueryTransaction._(
    this,
    await _request(chainId, nonce, resourceBounds, SigningPurpose.query),
  );
}

final class InvokeV3Builder extends TransactionDraft {
  final ContractAddress senderAddress;
  final Calldata calldata;
  final List<Felt> accountDeploymentData;
  final List<Felt>? proofFacts;
  final String? proof;
  InvokeV3Builder({
    required this.senderAddress,
    required this.calldata,
    Iterable<Felt> accountDeploymentData = const [],
    Iterable<Felt>? proofFacts,
    this.proof,
    V3Options? options,
  }) : accountDeploymentData = List.unmodifiable(accountDeploymentData),
       proofFacts = proofFacts == null ? null : List.unmodifiable(proofFacts),
       super(options);
  @override
  Future<ContractAddress> get address async => senderAddress;
  @override
  BroadcastedInvokeTransactionV3 _build(V3TransactionFields fields) =>
      BroadcastedInvokeTransactionV3(
        common: fields,
        senderAddress: senderAddress,
        calldata: calldata,
        accountDeploymentData: accountDeploymentData,
        proofFacts: proofFacts,
        proof: proof,
      );
}

final class DeclareV3Builder extends TransactionDraft {
  final ContractAddress senderAddress;
  final SierraClassForSubmission contractClass;
  final ClassHash compiledClassHash;
  final List<Felt> accountDeploymentData;
  DeclareV3Builder({
    required this.senderAddress,
    required this.contractClass,
    required this.compiledClassHash,
    Iterable<Felt> accountDeploymentData = const [],
    V3Options? options,
  }) : accountDeploymentData = List.unmodifiable(accountDeploymentData),
       super(options);
  @override
  Future<ContractAddress> get address async => senderAddress;
  @override
  BroadcastedDeclareTransactionV3 _build(V3TransactionFields fields) =>
      BroadcastedDeclareTransactionV3(
        common: fields,
        senderAddress: senderAddress,
        compiledClassHash: compiledClassHash,
        contractClass: contractClass,
        accountDeploymentData: accountDeploymentData,
      );
}

final class DeployAccountV3Builder extends TransactionDraft {
  final ClassHash classHash;
  final Felt salt;
  final Calldata constructorCalldata;
  DeployAccountV3Builder({
    required this.classHash,
    required this.salt,
    required this.constructorCalldata,
    V3Options? options,
  }) : super(options);
  @override
  Future<ContractAddress> get address => calculateContractAddress(
    salt: salt,
    classHash: classHash,
    constructorCalldata: constructorCalldata,
  );
  @override
  BroadcastedDeployAccountTransactionV3 _build(V3TransactionFields fields) =>
      BroadcastedDeployAccountTransactionV3(
        common: fields,
        classHash: classHash,
        contractAddressSalt: salt,
        constructorCalldata: constructorCalldata,
      );
}

sealed class _Preparation {
  final TransactionDraft _draft;
  final SigningRequest request;
  const _Preparation(this._draft, this.request);
  TransactionHash get transactionHash => request.digest;
  BroadcastTransactionV3 _attach(TransactionSignature signature) {
    final fields = request.transaction.common;
    return _draft._transaction(fields.nonce, fields.resourceBounds, signature);
  }
}

final class PreparedQueryTransaction extends _Preparation {
  const PreparedQueryTransaction._(super.draft, super.request);
  EstimatableTransactionV3 forEstimation([TransactionSignature? signature]) =>
      EstimatableTransactionV3(
        signature == null ? request.transaction : _attach(signature),
      );
}

final class FinalizedTransaction extends _Preparation {
  const FinalizedTransaction._(super.draft, super.request);
  SignedTransaction attach(TransactionSignature signature) =>
      SignedTransaction._(request, _attach(signature));
}

final class SignedTransaction {
  final SigningRequest request;
  final BroadcastTransactionV3 transaction;
  TransactionHash get transactionHash => request.digest;
  const SignedTransaction._(this.request, this.transaction);
}
