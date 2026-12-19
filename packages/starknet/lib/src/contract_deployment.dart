part of '../starknet.dart';

final class ContractArtifact {
  final SierraClassForSubmission contractClass;
  final ContractAbi abi;
  final ClassHash classHash;
  final ClassHash compiledClassHash;
  ContractArtifact._(
    this.contractClass,
    this.abi,
    this.classHash,
    this.compiledClassHash,
  );

  static Future<ContractArtifact> fromJson({
    required String sierra,
    required String casm,
    required CompiledClassHashAlgorithm algorithm,
  }) async => ContractArtifact._(
    await SierraClassForSubmission.fromArtifact(sierra),
    await ContractAbi.fromArtifact(sierra),
    await sierraClassHash(sierra),
    await _compiledArtifactHash(casm, algorithm),
  );
}

Future<ClassHash> _compiledArtifactHash(
  String casm,
  CompiledClassHashAlgorithm algorithm,
) => compiledClassHash(casm, algorithm: algorithm);

final _udcAddress = ContractAddress.fromHex(
  '0x02ceed65a4bd731034c01113685c831b01c15d7d432f71afb1cf1634b53a2125',
);
final _udcClass = ClassHash.fromHex(
  '0x1b2df6d8861670d4a8ca4670433b2418d78169c2947f46dc614e69f333745c8',
);

extension ContractDeployment on Account {
  Future<SubmittedContractDeployment> deployContract({
    required ContractArtifact artifact,
    required Felt salt,
    List<Object?> constructorArgs = const [],
    bool notFromZero = false,
    TransactionOptions options = const TransactionOptions(),
    V3Options? v3Options,
    TransactionCancellation? cancellation,
  }) async {
    final deployedClass = await provider.getClassHashAt(
      blockId: BlockId.latest,
      contractAddress: _udcAddress,
    );
    if (deployedClass != _udcClass) {
      throw const StarknetException(FailureKind.protocol, 'deployContract');
    }
    final udc = await Contract.fromAddress(
      address: _udcAddress,
      provider: provider,
    );
    final constructor = await artifact.abi.encodeConstructor(constructorArgs);
    final addressBytes = await _call(
      'udcAddress',
      () => native.udcAddress(
        classHash: artifact.classHash.bytes,
        salt: salt.bytes,
        constructor: _packFelts(constructor.values),
        account: notFromZero ? address.bytes : null,
        udc: _udcAddress.bytes,
      ),
    );
    final predicted = ContractAddress._fromWire(addressBytes);
    final call = await udc.prepareCall(
      'deploy_contract',
      arguments: [artifact.classHash, salt, notFromZero, constructor.values],
    );
    final transaction = await execute(
      [call],
      options: options,
      v3Options: v3Options,
      cancellation: cancellation,
    );
    return SubmittedContractDeployment._(
      transaction,
      predicted,
      artifact,
      this,
      udc,
    );
  }
}

final class SubmittedContractDeployment {
  final SubmittedTransaction transaction;
  final ContractAddress address;
  final ContractArtifact _artifact;
  final Account _account;
  final Contract _udc;
  SubmittedContractDeployment._(
    this.transaction,
    this.address,
    this._artifact,
    this._account,
    this._udc,
  );

  Future<Contract> waitForContract({
    TransactionWaitOptions options = const TransactionWaitOptions(),
    TransactionCancellation? cancellation,
  }) async {
    final result = await transaction.waitForReceipt(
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
    final block = result.block;
    if (block is! ReceiptBlockBlock) {
      throw const StarknetException(FailureKind.protocol, 'deployContract');
    }
    final deployed = await _udc.decodeEvents(
      (result.receipt as TransactionReceiptInvoke).value.events,
    );
    if (!deployed.any(
          (e) =>
              e.name.endsWith('::ContractDeployed') &&
              e.fields['address'] == address &&
              e.fields['class_hash'] == _artifact.classHash,
        ) ||
        await _account.provider.getClassHashAt(
              blockId: BlockId.hash(block.blockHash),
              contractAddress: address,
            ) !=
            _artifact.classHash) {
      throw const StarknetException(FailureKind.protocol, 'deployContract');
    }
    return Contract(
      address: address,
      provider: _account.provider,
      abi: _artifact.abi,
      account: _account,
    );
  }
}
