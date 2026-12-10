part of '../../starknet.dart';

final class BinaryNode {
  final Felt left;
  final Felt right;
  const BinaryNode._({required this.left, required this.right});
  factory BinaryNode._fromWire(native.WireBinaryNode value) => BinaryNode._(
    left: Felt._fromWire(value.left),
    right: Felt._fromWire(value.right),
  );
}

final class BlockHashAndNumber {
  final BlockHash blockHash;
  final BigInt blockNumber;
  const BlockHashAndNumber._({
    required this.blockHash,
    required this.blockNumber,
  });
  factory BlockHashAndNumber._fromWire(native.WireBlockHashAndNumber value) =>
      BlockHashAndNumber._(
        blockHash: BlockHash._fromWire(value.blockHash),
        blockNumber: value.blockNumber,
      );
}

enum BlockStatus {
  preConfirmed,
  acceptedOnL2,
  acceptedOnL1;

  static BlockStatus _fromWire(native.WireBlockStatus value) =>
      values[value.index];
}

final class BlockWithReceipts {
  final BlockStatus status;
  final BlockHash blockHash;
  final BlockHash parentHash;
  final BigInt blockNumber;
  final Felt newRoot;
  final BigInt timestamp;
  final ContractAddress sequencerAddress;
  final ResourcePrice l1GasPrice;
  final ResourcePrice l2GasPrice;
  final ResourcePrice l1DataGasPrice;
  final L1DataAvailabilityMode l1DaMode;
  final String starknetVersion;
  final Felt eventCommitment;
  final Felt transactionCommitment;
  final Felt receiptCommitment;
  final Felt stateDiffCommitment;
  final BigInt eventCount;
  final BigInt transactionCount;
  final BigInt stateDiffLength;
  final List<TransactionWithReceipt> transactions;
  const BlockWithReceipts._({
    required this.status,
    required this.blockHash,
    required this.parentHash,
    required this.blockNumber,
    required this.newRoot,
    required this.timestamp,
    required this.sequencerAddress,
    required this.l1GasPrice,
    required this.l2GasPrice,
    required this.l1DataGasPrice,
    required this.l1DaMode,
    required this.starknetVersion,
    required this.eventCommitment,
    required this.transactionCommitment,
    required this.receiptCommitment,
    required this.stateDiffCommitment,
    required this.eventCount,
    required this.transactionCount,
    required this.stateDiffLength,
    required this.transactions,
  });
  factory BlockWithReceipts._fromWire(native.WireBlockWithReceipts value) =>
      BlockWithReceipts._(
        status: BlockStatus._fromWire(value.status),
        blockHash: BlockHash._fromWire(value.blockHash),
        parentHash: BlockHash._fromWire(value.parentHash),
        blockNumber: value.blockNumber,
        newRoot: Felt._fromWire(value.newRoot),
        timestamp: value.timestamp,
        sequencerAddress: ContractAddress._fromWire(value.sequencerAddress),
        l1GasPrice: ResourcePrice._fromWire(value.l1GasPrice),
        l2GasPrice: ResourcePrice._fromWire(value.l2GasPrice),
        l1DataGasPrice: ResourcePrice._fromWire(value.l1DataGasPrice),
        l1DaMode: L1DataAvailabilityMode._fromWire(value.l1DaMode),
        starknetVersion: value.starknetVersion,
        eventCommitment: Felt._fromWire(value.eventCommitment),
        transactionCommitment: Felt._fromWire(value.transactionCommitment),
        receiptCommitment: Felt._fromWire(value.receiptCommitment),
        stateDiffCommitment: Felt._fromWire(value.stateDiffCommitment),
        eventCount: value.eventCount,
        transactionCount: value.transactionCount,
        stateDiffLength: value.stateDiffLength,
        transactions: List.unmodifiable(
          value.transactions.map(
            (item) => TransactionWithReceipt._fromWire(item),
          ),
        ),
      );
}

final class BlockWithTxHashes {
  final BlockStatus status;
  final BlockHash blockHash;
  final BlockHash parentHash;
  final BigInt blockNumber;
  final Felt newRoot;
  final BigInt timestamp;
  final ContractAddress sequencerAddress;
  final ResourcePrice l1GasPrice;
  final ResourcePrice l2GasPrice;
  final ResourcePrice l1DataGasPrice;
  final L1DataAvailabilityMode l1DaMode;
  final String starknetVersion;
  final Felt eventCommitment;
  final Felt transactionCommitment;
  final Felt receiptCommitment;
  final Felt stateDiffCommitment;
  final BigInt eventCount;
  final BigInt transactionCount;
  final BigInt stateDiffLength;
  final List<TransactionHash> transactions;
  const BlockWithTxHashes._({
    required this.status,
    required this.blockHash,
    required this.parentHash,
    required this.blockNumber,
    required this.newRoot,
    required this.timestamp,
    required this.sequencerAddress,
    required this.l1GasPrice,
    required this.l2GasPrice,
    required this.l1DataGasPrice,
    required this.l1DaMode,
    required this.starknetVersion,
    required this.eventCommitment,
    required this.transactionCommitment,
    required this.receiptCommitment,
    required this.stateDiffCommitment,
    required this.eventCount,
    required this.transactionCount,
    required this.stateDiffLength,
    required this.transactions,
  });
  factory BlockWithTxHashes._fromWire(native.WireBlockWithTxHashes value) =>
      BlockWithTxHashes._(
        status: BlockStatus._fromWire(value.status),
        blockHash: BlockHash._fromWire(value.blockHash),
        parentHash: BlockHash._fromWire(value.parentHash),
        blockNumber: value.blockNumber,
        newRoot: Felt._fromWire(value.newRoot),
        timestamp: value.timestamp,
        sequencerAddress: ContractAddress._fromWire(value.sequencerAddress),
        l1GasPrice: ResourcePrice._fromWire(value.l1GasPrice),
        l2GasPrice: ResourcePrice._fromWire(value.l2GasPrice),
        l1DataGasPrice: ResourcePrice._fromWire(value.l1DataGasPrice),
        l1DaMode: L1DataAvailabilityMode._fromWire(value.l1DaMode),
        starknetVersion: value.starknetVersion,
        eventCommitment: Felt._fromWire(value.eventCommitment),
        transactionCommitment: Felt._fromWire(value.transactionCommitment),
        receiptCommitment: Felt._fromWire(value.receiptCommitment),
        stateDiffCommitment: Felt._fromWire(value.stateDiffCommitment),
        eventCount: value.eventCount,
        transactionCount: value.transactionCount,
        stateDiffLength: value.stateDiffLength,
        transactions: List.unmodifiable(
          value.transactions.map((item) => TransactionHash._fromWire(item)),
        ),
      );
}

final class BlockWithTxs {
  final BlockStatus status;
  final BlockHash blockHash;
  final BlockHash parentHash;
  final BigInt blockNumber;
  final Felt newRoot;
  final BigInt timestamp;
  final ContractAddress sequencerAddress;
  final ResourcePrice l1GasPrice;
  final ResourcePrice l2GasPrice;
  final ResourcePrice l1DataGasPrice;
  final L1DataAvailabilityMode l1DaMode;
  final String starknetVersion;
  final Felt eventCommitment;
  final Felt transactionCommitment;
  final Felt receiptCommitment;
  final Felt stateDiffCommitment;
  final BigInt eventCount;
  final BigInt transactionCount;
  final BigInt stateDiffLength;
  final List<Transaction> transactions;
  const BlockWithTxs._({
    required this.status,
    required this.blockHash,
    required this.parentHash,
    required this.blockNumber,
    required this.newRoot,
    required this.timestamp,
    required this.sequencerAddress,
    required this.l1GasPrice,
    required this.l2GasPrice,
    required this.l1DataGasPrice,
    required this.l1DaMode,
    required this.starknetVersion,
    required this.eventCommitment,
    required this.transactionCommitment,
    required this.receiptCommitment,
    required this.stateDiffCommitment,
    required this.eventCount,
    required this.transactionCount,
    required this.stateDiffLength,
    required this.transactions,
  });
  factory BlockWithTxs._fromWire(native.WireBlockWithTxs value) =>
      BlockWithTxs._(
        status: BlockStatus._fromWire(value.status),
        blockHash: BlockHash._fromWire(value.blockHash),
        parentHash: BlockHash._fromWire(value.parentHash),
        blockNumber: value.blockNumber,
        newRoot: Felt._fromWire(value.newRoot),
        timestamp: value.timestamp,
        sequencerAddress: ContractAddress._fromWire(value.sequencerAddress),
        l1GasPrice: ResourcePrice._fromWire(value.l1GasPrice),
        l2GasPrice: ResourcePrice._fromWire(value.l2GasPrice),
        l1DataGasPrice: ResourcePrice._fromWire(value.l1DataGasPrice),
        l1DaMode: L1DataAvailabilityMode._fromWire(value.l1DaMode),
        starknetVersion: value.starknetVersion,
        eventCommitment: Felt._fromWire(value.eventCommitment),
        transactionCommitment: Felt._fromWire(value.transactionCommitment),
        receiptCommitment: Felt._fromWire(value.receiptCommitment),
        stateDiffCommitment: Felt._fromWire(value.stateDiffCommitment),
        eventCount: value.eventCount,
        transactionCount: value.transactionCount,
        stateDiffLength: value.stateDiffLength,
        transactions: List.unmodifiable(
          value.transactions.map((item) => Transaction._fromWire(item)),
        ),
      );
}

enum CallType {
  libraryCall,
  call,
  delegate;

  static CallType _fromWire(native.WireCallType value) => values[value.index];
}

final class CompressedLegacyContractClass {
  final Uint8List program;
  final LegacyEntryPointsByType entryPointsByType;
  final List<LegacyContractAbiEntry>? abi;
  const CompressedLegacyContractClass._({
    required this.program,
    required this.entryPointsByType,
    required this.abi,
  });
  factory CompressedLegacyContractClass._fromWire(
    native.WireCompressedLegacyContractClass value,
  ) => CompressedLegacyContractClass._(
    program: Uint8List.fromList(value.program).asUnmodifiableView(),
    entryPointsByType: LegacyEntryPointsByType._fromWire(
      value.entryPointsByType,
    ),
    abi: value.abi == null
        ? null
        : List.unmodifiable(
            value.abi!.map((item) => LegacyContractAbiEntry._fromWire(item)),
          ),
  );
}

sealed class ContractClass {
  const ContractClass();
  factory ContractClass._fromWire(native.WireContractClass value) =>
      switch (value.kind) {
        native.WireContractClassKind.sierra => ContractClassSierra._(
          value: FlattenedSierraClass._fromWire(value.sierra!),
        ),
        native.WireContractClassKind.legacy => ContractClassLegacy._(
          value: CompressedLegacyContractClass._fromWire(value.legacy!),
        ),
      };
}

final class ContractClassSierra extends ContractClass {
  final FlattenedSierraClass value;
  const ContractClassSierra._({required this.value});
}

final class ContractClassLegacy extends ContractClass {
  final CompressedLegacyContractClass value;
  const ContractClassLegacy._({required this.value});
}

final class ContractLeafData {
  final Nonce nonce;
  final ClassHash classHash;
  final Felt? storageRoot;
  const ContractLeafData._({
    required this.nonce,
    required this.classHash,
    required this.storageRoot,
  });
  factory ContractLeafData._fromWire(native.WireContractLeafData value) =>
      ContractLeafData._(
        nonce: Nonce._fromWire(value.nonce),
        classHash: ClassHash._fromWire(value.classHash),
        storageRoot: value.storageRoot == null
            ? null
            : Felt._fromWire(value.storageRoot!),
      );
}

final class ContractsProof {
  final List<MerkleProofNode> nodes;
  final List<ContractLeafData> contractLeavesData;
  const ContractsProof._({
    required this.nodes,
    required this.contractLeavesData,
  });
  factory ContractsProof._fromWire(native.WireContractsProof value) =>
      ContractsProof._(
        nodes: List.unmodifiable(value.nodes.map(MerkleProofNode._fromWire)),
        contractLeavesData: List.unmodifiable(
          value.contractLeavesData.map(
            (item) => ContractLeafData._fromWire(item),
          ),
        ),
      );
}

final class ContractStorageDiffItem {
  final Felt address;
  final List<StorageEntry> storageEntries;
  const ContractStorageDiffItem._({
    required this.address,
    required this.storageEntries,
  });
  factory ContractStorageDiffItem._fromWire(
    native.WireContractStorageDiffItem value,
  ) => ContractStorageDiffItem._(
    address: Felt._fromWire(value.address),
    storageEntries: List.unmodifiable(
      value.storageEntries.map((item) => StorageEntry._fromWire(item)),
    ),
  );
}

enum DataAvailabilityMode {
  l1,
  l2;

  static DataAvailabilityMode _fromWire(
    native.WireDataAvailabilityMode value,
  ) => values[value.index];
}

final class DeclaredClassItem {
  final ClassHash classHash;
  final Felt compiledClassHash;
  const DeclaredClassItem._({
    required this.classHash,
    required this.compiledClassHash,
  });
  factory DeclaredClassItem._fromWire(native.WireDeclaredClassItem value) =>
      DeclaredClassItem._(
        classHash: ClassHash._fromWire(value.classHash),
        compiledClassHash: Felt._fromWire(value.compiledClassHash),
      );
}

sealed class DeclareTransaction {
  const DeclareTransaction();
  factory DeclareTransaction._fromWire(native.WireDeclareTransaction value) =>
      switch (value.kind) {
        native.WireDeclareTransactionKind.v0 => DeclareTransactionV0Variant._(
          value: DeclareTransactionV0._fromWire(value.v0!),
        ),
        native.WireDeclareTransactionKind.v1 => DeclareTransactionV1Variant._(
          value: DeclareTransactionV1._fromWire(value.v1!),
        ),
        native.WireDeclareTransactionKind.v2 => DeclareTransactionV2Variant._(
          value: DeclareTransactionV2._fromWire(value.v2!),
        ),
        native.WireDeclareTransactionKind.v3 => DeclareTransactionV3Variant._(
          value: DeclareTransactionV3._fromWire(value.v3!),
        ),
      };
}

final class DeclareTransactionV0Variant extends DeclareTransaction {
  final DeclareTransactionV0 value;
  const DeclareTransactionV0Variant._({required this.value});
}

final class DeclareTransactionV1Variant extends DeclareTransaction {
  final DeclareTransactionV1 value;
  const DeclareTransactionV1Variant._({required this.value});
}

final class DeclareTransactionV2Variant extends DeclareTransaction {
  final DeclareTransactionV2 value;
  const DeclareTransactionV2Variant._({required this.value});
}

final class DeclareTransactionV3Variant extends DeclareTransaction {
  final DeclareTransactionV3 value;
  const DeclareTransactionV3Variant._({required this.value});
}

sealed class DeclareTransactionContent {
  const DeclareTransactionContent();
  factory DeclareTransactionContent._fromWire(
    native.WireDeclareTransactionContent value,
  ) => switch (value.kind) {
    native.WireDeclareTransactionContentKind.v0 =>
      DeclareTransactionContentV0._(
        value: DeclareTransactionV0Content._fromWire(value.v0!),
      ),
    native.WireDeclareTransactionContentKind.v1 =>
      DeclareTransactionContentV1._(
        value: DeclareTransactionV1Content._fromWire(value.v1!),
      ),
    native.WireDeclareTransactionContentKind.v2 =>
      DeclareTransactionContentV2._(
        value: DeclareTransactionV2Content._fromWire(value.v2!),
      ),
    native.WireDeclareTransactionContentKind.v3 =>
      DeclareTransactionContentV3._(
        value: DeclareTransactionV3Content._fromWire(value.v3!),
      ),
  };
}

final class DeclareTransactionContentV0 extends DeclareTransactionContent {
  final DeclareTransactionV0Content value;
  const DeclareTransactionContentV0._({required this.value});
}

final class DeclareTransactionContentV1 extends DeclareTransactionContent {
  final DeclareTransactionV1Content value;
  const DeclareTransactionContentV1._({required this.value});
}

final class DeclareTransactionContentV2 extends DeclareTransactionContent {
  final DeclareTransactionV2Content value;
  const DeclareTransactionContentV2._({required this.value});
}

final class DeclareTransactionContentV3 extends DeclareTransactionContent {
  final DeclareTransactionV3Content value;
  const DeclareTransactionContentV3._({required this.value});
}

final class DeclareTransactionReceipt {
  final TransactionHash transactionHash;
  final FeePayment actualFee;
  final TransactionFinalityStatus finalityStatus;
  final List<MsgToL1> messagesSent;
  final List<Event> events;
  final ExecutionResources executionResources;
  final ExecutionResult executionResult;
  const DeclareTransactionReceipt._({
    required this.transactionHash,
    required this.actualFee,
    required this.finalityStatus,
    required this.messagesSent,
    required this.events,
    required this.executionResources,
    required this.executionResult,
  });
  factory DeclareTransactionReceipt._fromWire(
    native.WireDeclareTransactionReceipt value,
  ) => DeclareTransactionReceipt._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    actualFee: FeePayment._fromWire(value.actualFee),
    finalityStatus: TransactionFinalityStatus._fromWire(value.finalityStatus),
    messagesSent: List.unmodifiable(
      value.messagesSent.map((item) => MsgToL1._fromWire(item)),
    ),
    events: List.unmodifiable(
      value.events.map((item) => Event._fromWire(item)),
    ),
    executionResources: ExecutionResources._fromWire(value.executionResources),
    executionResult: ExecutionResult._fromWire(value.executionResult),
  );
}

final class DeclareTransactionTrace {
  final FunctionInvocation? validateInvocation;
  final FunctionInvocation? feeTransferInvocation;
  final StateDiff? stateDiff;
  final ExecutionResources executionResources;
  const DeclareTransactionTrace._({
    required this.validateInvocation,
    required this.feeTransferInvocation,
    required this.stateDiff,
    required this.executionResources,
  });
  factory DeclareTransactionTrace._fromWire(
    native.WireDeclareTransactionTrace value,
  ) => DeclareTransactionTrace._(
    validateInvocation: value.validateInvocation == null
        ? null
        : FunctionInvocation._fromWire(value.validateInvocation!),
    feeTransferInvocation: value.feeTransferInvocation == null
        ? null
        : FunctionInvocation._fromWire(value.feeTransferInvocation!),
    stateDiff: value.stateDiff == null
        ? null
        : StateDiff._fromWire(value.stateDiff!),
    executionResources: ExecutionResources._fromWire(value.executionResources),
  );
}

final class DeclareTransactionV0 {
  final TransactionHash transactionHash;
  final ContractAddress senderAddress;
  final Felt maxFee;
  final List<Felt> signature;
  final ClassHash classHash;
  const DeclareTransactionV0._({
    required this.transactionHash,
    required this.senderAddress,
    required this.maxFee,
    required this.signature,
    required this.classHash,
  });
  factory DeclareTransactionV0._fromWire(
    native.WireDeclareTransactionV0 value,
  ) => DeclareTransactionV0._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeclareTransactionV0Content {
  final ContractAddress senderAddress;
  final Felt maxFee;
  final List<Felt> signature;
  final ClassHash classHash;
  const DeclareTransactionV0Content._({
    required this.senderAddress,
    required this.maxFee,
    required this.signature,
    required this.classHash,
  });
  factory DeclareTransactionV0Content._fromWire(
    native.WireDeclareTransactionV0Content value,
  ) => DeclareTransactionV0Content._(
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeclareTransactionV1 {
  final TransactionHash transactionHash;
  final ContractAddress senderAddress;
  final Felt maxFee;
  final List<Felt> signature;
  final Nonce nonce;
  final ClassHash classHash;
  const DeclareTransactionV1._({
    required this.transactionHash,
    required this.senderAddress,
    required this.maxFee,
    required this.signature,
    required this.nonce,
    required this.classHash,
  });
  factory DeclareTransactionV1._fromWire(
    native.WireDeclareTransactionV1 value,
  ) => DeclareTransactionV1._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeclareTransactionV1Content {
  final ContractAddress senderAddress;
  final Felt maxFee;
  final List<Felt> signature;
  final Nonce nonce;
  final ClassHash classHash;
  const DeclareTransactionV1Content._({
    required this.senderAddress,
    required this.maxFee,
    required this.signature,
    required this.nonce,
    required this.classHash,
  });
  factory DeclareTransactionV1Content._fromWire(
    native.WireDeclareTransactionV1Content value,
  ) => DeclareTransactionV1Content._(
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeclareTransactionV2 {
  final TransactionHash transactionHash;
  final ContractAddress senderAddress;
  final Felt compiledClassHash;
  final Felt maxFee;
  final List<Felt> signature;
  final Nonce nonce;
  final ClassHash classHash;
  const DeclareTransactionV2._({
    required this.transactionHash,
    required this.senderAddress,
    required this.compiledClassHash,
    required this.maxFee,
    required this.signature,
    required this.nonce,
    required this.classHash,
  });
  factory DeclareTransactionV2._fromWire(
    native.WireDeclareTransactionV2 value,
  ) => DeclareTransactionV2._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    compiledClassHash: Felt._fromWire(value.compiledClassHash),
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeclareTransactionV2Content {
  final ContractAddress senderAddress;
  final Felt compiledClassHash;
  final Felt maxFee;
  final List<Felt> signature;
  final Nonce nonce;
  final ClassHash classHash;
  const DeclareTransactionV2Content._({
    required this.senderAddress,
    required this.compiledClassHash,
    required this.maxFee,
    required this.signature,
    required this.nonce,
    required this.classHash,
  });
  factory DeclareTransactionV2Content._fromWire(
    native.WireDeclareTransactionV2Content value,
  ) => DeclareTransactionV2Content._(
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    compiledClassHash: Felt._fromWire(value.compiledClassHash),
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeclareTransactionV3 {
  final TransactionHash transactionHash;
  final ContractAddress senderAddress;
  final Felt compiledClassHash;
  final List<Felt> signature;
  final Nonce nonce;
  final ClassHash classHash;
  final ResourceBoundsMapping resourceBounds;
  final BigInt tip;
  final List<Felt> paymasterData;
  final List<Felt> accountDeploymentData;
  final DataAvailabilityMode nonceDataAvailabilityMode;
  final DataAvailabilityMode feeDataAvailabilityMode;
  const DeclareTransactionV3._({
    required this.transactionHash,
    required this.senderAddress,
    required this.compiledClassHash,
    required this.signature,
    required this.nonce,
    required this.classHash,
    required this.resourceBounds,
    required this.tip,
    required this.paymasterData,
    required this.accountDeploymentData,
    required this.nonceDataAvailabilityMode,
    required this.feeDataAvailabilityMode,
  });
  factory DeclareTransactionV3._fromWire(
    native.WireDeclareTransactionV3 value,
  ) => DeclareTransactionV3._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    compiledClassHash: Felt._fromWire(value.compiledClassHash),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    classHash: ClassHash._fromWire(value.classHash),
    resourceBounds: ResourceBoundsMapping._fromWire(value.resourceBounds),
    tip: value.tip,
    paymasterData: List.unmodifiable(
      value.paymasterData.map((item) => Felt._fromWire(item)),
    ),
    accountDeploymentData: List.unmodifiable(
      value.accountDeploymentData.map((item) => Felt._fromWire(item)),
    ),
    nonceDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.nonceDataAvailabilityMode,
    ),
    feeDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.feeDataAvailabilityMode,
    ),
  );
}

final class DeclareTransactionV3Content {
  final ContractAddress senderAddress;
  final Felt compiledClassHash;
  final List<Felt> signature;
  final Nonce nonce;
  final ClassHash classHash;
  final ResourceBoundsMapping resourceBounds;
  final BigInt tip;
  final List<Felt> paymasterData;
  final List<Felt> accountDeploymentData;
  final DataAvailabilityMode nonceDataAvailabilityMode;
  final DataAvailabilityMode feeDataAvailabilityMode;
  const DeclareTransactionV3Content._({
    required this.senderAddress,
    required this.compiledClassHash,
    required this.signature,
    required this.nonce,
    required this.classHash,
    required this.resourceBounds,
    required this.tip,
    required this.paymasterData,
    required this.accountDeploymentData,
    required this.nonceDataAvailabilityMode,
    required this.feeDataAvailabilityMode,
  });
  factory DeclareTransactionV3Content._fromWire(
    native.WireDeclareTransactionV3Content value,
  ) => DeclareTransactionV3Content._(
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    compiledClassHash: Felt._fromWire(value.compiledClassHash),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    classHash: ClassHash._fromWire(value.classHash),
    resourceBounds: ResourceBoundsMapping._fromWire(value.resourceBounds),
    tip: value.tip,
    paymasterData: List.unmodifiable(
      value.paymasterData.map((item) => Felt._fromWire(item)),
    ),
    accountDeploymentData: List.unmodifiable(
      value.accountDeploymentData.map((item) => Felt._fromWire(item)),
    ),
    nonceDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.nonceDataAvailabilityMode,
    ),
    feeDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.feeDataAvailabilityMode,
    ),
  );
}

sealed class DeployAccountTransaction {
  const DeployAccountTransaction();
  factory DeployAccountTransaction._fromWire(
    native.WireDeployAccountTransaction value,
  ) => switch (value.kind) {
    native.WireDeployAccountTransactionKind.v1 =>
      DeployAccountTransactionV1Variant._(
        value: DeployAccountTransactionV1._fromWire(value.v1!),
      ),
    native.WireDeployAccountTransactionKind.v3 =>
      DeployAccountTransactionV3Variant._(
        value: DeployAccountTransactionV3._fromWire(value.v3!),
      ),
  };
}

final class DeployAccountTransactionV1Variant extends DeployAccountTransaction {
  final DeployAccountTransactionV1 value;
  const DeployAccountTransactionV1Variant._({required this.value});
}

final class DeployAccountTransactionV3Variant extends DeployAccountTransaction {
  final DeployAccountTransactionV3 value;
  const DeployAccountTransactionV3Variant._({required this.value});
}

sealed class DeployAccountTransactionContent {
  const DeployAccountTransactionContent();
  factory DeployAccountTransactionContent._fromWire(
    native.WireDeployAccountTransactionContent value,
  ) => switch (value.kind) {
    native.WireDeployAccountTransactionContentKind.v1 =>
      DeployAccountTransactionContentV1._(
        value: DeployAccountTransactionV1Content._fromWire(value.v1!),
      ),
    native.WireDeployAccountTransactionContentKind.v3 =>
      DeployAccountTransactionContentV3._(
        value: DeployAccountTransactionV3Content._fromWire(value.v3!),
      ),
  };
}

final class DeployAccountTransactionContentV1
    extends DeployAccountTransactionContent {
  final DeployAccountTransactionV1Content value;
  const DeployAccountTransactionContentV1._({required this.value});
}

final class DeployAccountTransactionContentV3
    extends DeployAccountTransactionContent {
  final DeployAccountTransactionV3Content value;
  const DeployAccountTransactionContentV3._({required this.value});
}

final class DeployAccountTransactionReceipt {
  final TransactionHash transactionHash;
  final FeePayment actualFee;
  final TransactionFinalityStatus finalityStatus;
  final List<MsgToL1> messagesSent;
  final List<Event> events;
  final ExecutionResources executionResources;
  final ExecutionResult executionResult;
  final ContractAddress contractAddress;
  const DeployAccountTransactionReceipt._({
    required this.transactionHash,
    required this.actualFee,
    required this.finalityStatus,
    required this.messagesSent,
    required this.events,
    required this.executionResources,
    required this.executionResult,
    required this.contractAddress,
  });
  factory DeployAccountTransactionReceipt._fromWire(
    native.WireDeployAccountTransactionReceipt value,
  ) => DeployAccountTransactionReceipt._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    actualFee: FeePayment._fromWire(value.actualFee),
    finalityStatus: TransactionFinalityStatus._fromWire(value.finalityStatus),
    messagesSent: List.unmodifiable(
      value.messagesSent.map((item) => MsgToL1._fromWire(item)),
    ),
    events: List.unmodifiable(
      value.events.map((item) => Event._fromWire(item)),
    ),
    executionResources: ExecutionResources._fromWire(value.executionResources),
    executionResult: ExecutionResult._fromWire(value.executionResult),
    contractAddress: ContractAddress._fromWire(value.contractAddress),
  );
}

final class DeployAccountTransactionTrace {
  final FunctionInvocation? validateInvocation;
  final FunctionInvocation constructorInvocation;
  final FunctionInvocation? feeTransferInvocation;
  final StateDiff? stateDiff;
  final ExecutionResources executionResources;
  const DeployAccountTransactionTrace._({
    required this.validateInvocation,
    required this.constructorInvocation,
    required this.feeTransferInvocation,
    required this.stateDiff,
    required this.executionResources,
  });
  factory DeployAccountTransactionTrace._fromWire(
    native.WireDeployAccountTransactionTrace value,
  ) => DeployAccountTransactionTrace._(
    validateInvocation: value.validateInvocation == null
        ? null
        : FunctionInvocation._fromWire(value.validateInvocation!),
    constructorInvocation: FunctionInvocation._fromWire(
      value.constructorInvocation,
    ),
    feeTransferInvocation: value.feeTransferInvocation == null
        ? null
        : FunctionInvocation._fromWire(value.feeTransferInvocation!),
    stateDiff: value.stateDiff == null
        ? null
        : StateDiff._fromWire(value.stateDiff!),
    executionResources: ExecutionResources._fromWire(value.executionResources),
  );
}

final class DeployAccountTransactionV1 {
  final TransactionHash transactionHash;
  final Felt maxFee;
  final List<Felt> signature;
  final Nonce nonce;
  final Felt contractAddressSalt;
  final List<Felt> constructorCalldata;
  final ClassHash classHash;
  const DeployAccountTransactionV1._({
    required this.transactionHash,
    required this.maxFee,
    required this.signature,
    required this.nonce,
    required this.contractAddressSalt,
    required this.constructorCalldata,
    required this.classHash,
  });
  factory DeployAccountTransactionV1._fromWire(
    native.WireDeployAccountTransactionV1 value,
  ) => DeployAccountTransactionV1._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    contractAddressSalt: Felt._fromWire(value.contractAddressSalt),
    constructorCalldata: List.unmodifiable(
      value.constructorCalldata.map((item) => Felt._fromWire(item)),
    ),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeployAccountTransactionV1Content {
  final Felt maxFee;
  final List<Felt> signature;
  final Nonce nonce;
  final Felt contractAddressSalt;
  final List<Felt> constructorCalldata;
  final ClassHash classHash;
  const DeployAccountTransactionV1Content._({
    required this.maxFee,
    required this.signature,
    required this.nonce,
    required this.contractAddressSalt,
    required this.constructorCalldata,
    required this.classHash,
  });
  factory DeployAccountTransactionV1Content._fromWire(
    native.WireDeployAccountTransactionV1Content value,
  ) => DeployAccountTransactionV1Content._(
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    contractAddressSalt: Felt._fromWire(value.contractAddressSalt),
    constructorCalldata: List.unmodifiable(
      value.constructorCalldata.map((item) => Felt._fromWire(item)),
    ),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeployAccountTransactionV3 {
  final TransactionHash transactionHash;
  final List<Felt> signature;
  final Nonce nonce;
  final Felt contractAddressSalt;
  final List<Felt> constructorCalldata;
  final ClassHash classHash;
  final ResourceBoundsMapping resourceBounds;
  final BigInt tip;
  final List<Felt> paymasterData;
  final DataAvailabilityMode nonceDataAvailabilityMode;
  final DataAvailabilityMode feeDataAvailabilityMode;
  const DeployAccountTransactionV3._({
    required this.transactionHash,
    required this.signature,
    required this.nonce,
    required this.contractAddressSalt,
    required this.constructorCalldata,
    required this.classHash,
    required this.resourceBounds,
    required this.tip,
    required this.paymasterData,
    required this.nonceDataAvailabilityMode,
    required this.feeDataAvailabilityMode,
  });
  factory DeployAccountTransactionV3._fromWire(
    native.WireDeployAccountTransactionV3 value,
  ) => DeployAccountTransactionV3._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    contractAddressSalt: Felt._fromWire(value.contractAddressSalt),
    constructorCalldata: List.unmodifiable(
      value.constructorCalldata.map((item) => Felt._fromWire(item)),
    ),
    classHash: ClassHash._fromWire(value.classHash),
    resourceBounds: ResourceBoundsMapping._fromWire(value.resourceBounds),
    tip: value.tip,
    paymasterData: List.unmodifiable(
      value.paymasterData.map((item) => Felt._fromWire(item)),
    ),
    nonceDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.nonceDataAvailabilityMode,
    ),
    feeDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.feeDataAvailabilityMode,
    ),
  );
}

final class DeployAccountTransactionV3Content {
  final List<Felt> signature;
  final Nonce nonce;
  final Felt contractAddressSalt;
  final List<Felt> constructorCalldata;
  final ClassHash classHash;
  final ResourceBoundsMapping resourceBounds;
  final BigInt tip;
  final List<Felt> paymasterData;
  final DataAvailabilityMode nonceDataAvailabilityMode;
  final DataAvailabilityMode feeDataAvailabilityMode;
  const DeployAccountTransactionV3Content._({
    required this.signature,
    required this.nonce,
    required this.contractAddressSalt,
    required this.constructorCalldata,
    required this.classHash,
    required this.resourceBounds,
    required this.tip,
    required this.paymasterData,
    required this.nonceDataAvailabilityMode,
    required this.feeDataAvailabilityMode,
  });
  factory DeployAccountTransactionV3Content._fromWire(
    native.WireDeployAccountTransactionV3Content value,
  ) => DeployAccountTransactionV3Content._(
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    contractAddressSalt: Felt._fromWire(value.contractAddressSalt),
    constructorCalldata: List.unmodifiable(
      value.constructorCalldata.map((item) => Felt._fromWire(item)),
    ),
    classHash: ClassHash._fromWire(value.classHash),
    resourceBounds: ResourceBoundsMapping._fromWire(value.resourceBounds),
    tip: value.tip,
    paymasterData: List.unmodifiable(
      value.paymasterData.map((item) => Felt._fromWire(item)),
    ),
    nonceDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.nonceDataAvailabilityMode,
    ),
    feeDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.feeDataAvailabilityMode,
    ),
  );
}

final class DeployedContractItem {
  final Felt address;
  final ClassHash classHash;
  const DeployedContractItem._({
    required this.address,
    required this.classHash,
  });
  factory DeployedContractItem._fromWire(
    native.WireDeployedContractItem value,
  ) => DeployedContractItem._(
    address: Felt._fromWire(value.address),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeployTransaction {
  final TransactionHash transactionHash;
  final TransactionVersion version;
  final Felt contractAddressSalt;
  final List<Felt> constructorCalldata;
  final ClassHash classHash;
  const DeployTransaction._({
    required this.transactionHash,
    required this.version,
    required this.contractAddressSalt,
    required this.constructorCalldata,
    required this.classHash,
  });
  factory DeployTransaction._fromWire(native.WireDeployTransaction value) =>
      DeployTransaction._(
        transactionHash: TransactionHash._fromWire(value.transactionHash),
        version: TransactionVersion._fromWire(value.version),
        contractAddressSalt: Felt._fromWire(value.contractAddressSalt),
        constructorCalldata: List.unmodifiable(
          value.constructorCalldata.map((item) => Felt._fromWire(item)),
        ),
        classHash: ClassHash._fromWire(value.classHash),
      );
}

final class DeployTransactionContent {
  final TransactionVersion version;
  final Felt contractAddressSalt;
  final List<Felt> constructorCalldata;
  final ClassHash classHash;
  const DeployTransactionContent._({
    required this.version,
    required this.contractAddressSalt,
    required this.constructorCalldata,
    required this.classHash,
  });
  factory DeployTransactionContent._fromWire(
    native.WireDeployTransactionContent value,
  ) => DeployTransactionContent._(
    version: TransactionVersion._fromWire(value.version),
    contractAddressSalt: Felt._fromWire(value.contractAddressSalt),
    constructorCalldata: List.unmodifiable(
      value.constructorCalldata.map((item) => Felt._fromWire(item)),
    ),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class DeployTransactionReceipt {
  final TransactionHash transactionHash;
  final FeePayment actualFee;
  final TransactionFinalityStatus finalityStatus;
  final List<MsgToL1> messagesSent;
  final List<Event> events;
  final ExecutionResources executionResources;
  final ExecutionResult executionResult;
  final ContractAddress contractAddress;
  const DeployTransactionReceipt._({
    required this.transactionHash,
    required this.actualFee,
    required this.finalityStatus,
    required this.messagesSent,
    required this.events,
    required this.executionResources,
    required this.executionResult,
    required this.contractAddress,
  });
  factory DeployTransactionReceipt._fromWire(
    native.WireDeployTransactionReceipt value,
  ) => DeployTransactionReceipt._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    actualFee: FeePayment._fromWire(value.actualFee),
    finalityStatus: TransactionFinalityStatus._fromWire(value.finalityStatus),
    messagesSent: List.unmodifiable(
      value.messagesSent.map((item) => MsgToL1._fromWire(item)),
    ),
    events: List.unmodifiable(
      value.events.map((item) => Event._fromWire(item)),
    ),
    executionResources: ExecutionResources._fromWire(value.executionResources),
    executionResult: ExecutionResult._fromWire(value.executionResult),
    contractAddress: ContractAddress._fromWire(value.contractAddress),
  );
}

final class EdgeNode {
  final Felt path;
  final BigInt length;
  final Felt child;
  const EdgeNode._({
    required this.path,
    required this.length,
    required this.child,
  });
  factory EdgeNode._fromWire(native.WireEdgeNode value) => EdgeNode._(
    path: Felt._fromWire(value.path),
    length: value.length,
    child: Felt._fromWire(value.child),
  );
}

final class EmittedEvent {
  final ContractAddress fromAddress;
  final List<Felt> keys;
  final List<Felt> data;
  final BlockHash? blockHash;
  final BigInt? blockNumber;
  final TransactionHash transactionHash;
  final BigInt transactionIndex;
  final BigInt eventIndex;
  const EmittedEvent._({
    required this.fromAddress,
    required this.keys,
    required this.data,
    required this.blockHash,
    required this.blockNumber,
    required this.transactionHash,
    required this.transactionIndex,
    required this.eventIndex,
  });
  factory EmittedEvent._fromWire(native.WireEmittedEvent value) =>
      EmittedEvent._(
        fromAddress: ContractAddress._fromWire(value.fromAddress),
        keys: List.unmodifiable(value.keys.map((item) => Felt._fromWire(item))),
        data: List.unmodifiable(value.data.map((item) => Felt._fromWire(item))),
        blockHash: value.blockHash == null
            ? null
            : BlockHash._fromWire(value.blockHash!),
        blockNumber: value.blockNumber,
        transactionHash: TransactionHash._fromWire(value.transactionHash),
        transactionIndex: value.transactionIndex,
        eventIndex: value.eventIndex,
      );
}

final class EntryPointsByType {
  final List<SierraEntryPoint> constructor;
  final List<SierraEntryPoint> external;
  final List<SierraEntryPoint> l1Handler;
  const EntryPointsByType._({
    required this.constructor,
    required this.external,
    required this.l1Handler,
  });
  factory EntryPointsByType({
    required Iterable<SierraEntryPoint> constructor,
    required Iterable<SierraEntryPoint> external,
    required Iterable<SierraEntryPoint> l1Handler,
  }) => EntryPointsByType._(
    constructor: List.unmodifiable(constructor),
    external: List.unmodifiable(external),
    l1Handler: List.unmodifiable(l1Handler),
  );
  factory EntryPointsByType._fromWire(native.WireEntryPointsByType value) =>
      EntryPointsByType._(
        constructor: List.unmodifiable(
          value.constructor.map((item) => SierraEntryPoint._fromWire(item)),
        ),
        external: List.unmodifiable(
          value.external_.map((item) => SierraEntryPoint._fromWire(item)),
        ),
        l1Handler: List.unmodifiable(
          value.l1Handler.map((item) => SierraEntryPoint._fromWire(item)),
        ),
      );
}

enum EntryPointType {
  external,
  l1Handler,
  constructor;

  static EntryPointType _fromWire(native.WireEntryPointType value) =>
      values[value.index];
}

final class Event {
  final ContractAddress fromAddress;
  final List<Felt> keys;
  final List<Felt> data;
  const Event._({
    required this.fromAddress,
    required this.keys,
    required this.data,
  });
  factory Event._fromWire(native.WireEvent value) => Event._(
    fromAddress: ContractAddress._fromWire(value.fromAddress),
    keys: List.unmodifiable(value.keys.map((item) => Felt._fromWire(item))),
    data: List.unmodifiable(value.data.map((item) => Felt._fromWire(item))),
  );
}

final class EventsPage {
  final List<EmittedEvent> events;
  final String? continuationToken;
  const EventsPage._({required this.events, required this.continuationToken});
  factory EventsPage._fromWire(native.WireEventsPage value) => EventsPage._(
    events: List.unmodifiable(
      value.events.map((item) => EmittedEvent._fromWire(item)),
    ),
    continuationToken: value.continuationToken,
  );
}

sealed class ExecuteInvocation {
  const ExecuteInvocation();
  factory ExecuteInvocation._fromWire(native.WireExecuteInvocation value) =>
      switch (value.kind) {
        native.WireExecuteInvocationKind.success => ExecuteInvocationSuccess._(
          value: FunctionInvocation._fromWire(value.success!),
        ),
        native.WireExecuteInvocationKind.reverted =>
          ExecuteInvocationReverted._(
            value: RevertedInvocation._fromWire(value.reverted!),
          ),
      };
}

final class ExecuteInvocationSuccess extends ExecuteInvocation {
  final FunctionInvocation value;
  const ExecuteInvocationSuccess._({required this.value});
}

final class ExecuteInvocationReverted extends ExecuteInvocation {
  final RevertedInvocation value;
  const ExecuteInvocationReverted._({required this.value});
}

final class ExecutionResources {
  final BigInt l1Gas;
  final BigInt l1DataGas;
  final BigInt l2Gas;
  const ExecutionResources._({
    required this.l1Gas,
    required this.l1DataGas,
    required this.l2Gas,
  });
  factory ExecutionResources._fromWire(native.WireExecutionResources value) =>
      ExecutionResources._(
        l1Gas: value.l1Gas,
        l1DataGas: value.l1DataGas,
        l2Gas: value.l2Gas,
      );
}

sealed class ExecutionResult {
  const ExecutionResult();
  factory ExecutionResult._fromWire(native.WireExecutionResult value) =>
      switch (value.kind) {
        native.WireExecutionResultKind.succeeded =>
          const ExecutionResultSucceeded(),
        native.WireExecutionResultKind.reverted => ExecutionResultReverted._(
          reason: value.reverted!.reason,
        ),
      };
}

final class ExecutionResultSucceeded extends ExecutionResult {
  const ExecutionResultSucceeded();
}

final class ExecutionResultReverted extends ExecutionResult {
  final String reason;
  const ExecutionResultReverted._({required this.reason});
}

final class FeePayment {
  final Felt amount;
  final PriceUnit unit;
  const FeePayment._({required this.amount, required this.unit});
  factory FeePayment._fromWire(native.WireFeePayment value) => FeePayment._(
    amount: Felt._fromWire(value.amount),
    unit: PriceUnit._fromWire(value.unit),
  );
}

final class FlattenedSierraClass {
  final List<Felt> sierraProgram;
  final String contractClassVersion;
  final EntryPointsByType entryPointsByType;
  final String abi;
  const FlattenedSierraClass._({
    required this.sierraProgram,
    required this.contractClassVersion,
    required this.entryPointsByType,
    required this.abi,
  });
  factory FlattenedSierraClass._fromWire(
    native.WireFlattenedSierraClass value,
  ) => FlattenedSierraClass._(
    sierraProgram: List.unmodifiable(
      value.sierraProgram.map((item) => Felt._fromWire(item)),
    ),
    contractClassVersion: value.contractClassVersion,
    entryPointsByType: EntryPointsByType._fromWire(value.entryPointsByType),
    abi: value.abi,
  );
}

final class FunctionInvocation {
  final ContractAddress contractAddress;
  final EntryPointSelector entryPointSelector;
  final List<Felt> calldata;
  final ContractAddress callerAddress;
  final ClassHash classHash;
  final EntryPointType entryPointType;
  final CallType callType;
  final List<Felt> result;
  final List<FunctionInvocation> calls;
  final List<OrderedEvent> events;
  final List<OrderedMessage> messages;
  final InnerCallExecutionResources executionResources;
  final bool isReverted;
  const FunctionInvocation._({
    required this.contractAddress,
    required this.entryPointSelector,
    required this.calldata,
    required this.callerAddress,
    required this.classHash,
    required this.entryPointType,
    required this.callType,
    required this.result,
    required this.calls,
    required this.events,
    required this.messages,
    required this.executionResources,
    required this.isReverted,
  });
  factory FunctionInvocation._fromWire(
    native.WireFunctionInvocation value,
  ) => FunctionInvocation._(
    contractAddress: ContractAddress._fromWire(value.contractAddress),
    entryPointSelector: EntryPointSelector._fromWire(value.entryPointSelector),
    calldata: List.unmodifiable(
      value.calldata.map((item) => Felt._fromWire(item)),
    ),
    callerAddress: ContractAddress._fromWire(value.callerAddress),
    classHash: ClassHash._fromWire(value.classHash),
    entryPointType: EntryPointType._fromWire(value.entryPointType),
    callType: CallType._fromWire(value.callType),
    result: List.unmodifiable(value.result.map((item) => Felt._fromWire(item))),
    calls: List.unmodifiable(
      value.calls.map((item) => FunctionInvocation._fromWire(item)),
    ),
    events: List.unmodifiable(
      value.events.map((item) => OrderedEvent._fromWire(item)),
    ),
    messages: List.unmodifiable(
      value.messages.map((item) => OrderedMessage._fromWire(item)),
    ),
    executionResources: InnerCallExecutionResources._fromWire(
      value.executionResources,
    ),
    isReverted: value.isReverted,
  );
}

enum FunctionStateMutability {
  view;

  static FunctionStateMutability _fromWire(
    native.WireFunctionStateMutability value,
  ) => values[value.index];
}

sealed class GetStorageAtResult {
  const GetStorageAtResult();
  factory GetStorageAtResult._fromWire(native.WireGetStorageAtResult value) =>
      switch (value.kind) {
        native.WireGetStorageAtResultKind.value => GetStorageAtResultValue._(
          value: Felt._fromWire(value.value!),
        ),
        native.WireGetStorageAtResultKind.valueWithMetadata =>
          GetStorageAtResultValueWithMetadata._(
            value: StorageResult._fromWire(value.valueWithMetadata!),
          ),
      };
}

final class GetStorageAtResultValue extends GetStorageAtResult {
  final Felt value;
  const GetStorageAtResultValue._({required this.value});
}

final class GetStorageAtResultValueWithMetadata extends GetStorageAtResult {
  final StorageResult value;
  const GetStorageAtResultValueWithMetadata._({required this.value});
}

final class GlobalRoots {
  final Felt contractsTreeRoot;
  final Felt classesTreeRoot;
  final BlockHash blockHash;
  const GlobalRoots._({
    required this.contractsTreeRoot,
    required this.classesTreeRoot,
    required this.blockHash,
  });
  factory GlobalRoots._fromWire(native.WireGlobalRoots value) => GlobalRoots._(
    contractsTreeRoot: Felt._fromWire(value.contractsTreeRoot),
    classesTreeRoot: Felt._fromWire(value.classesTreeRoot),
    blockHash: BlockHash._fromWire(value.blockHash),
  );
}

final class InitialReads {
  final List<InitialReadsStorageEntry>? storage;
  final List<InitialReadsNonceEntry>? nonces;
  final List<InitialReadsClassHashEntry>? classHashes;
  final List<InitialReadsDeclaredContractEntry>? declaredContracts;
  const InitialReads._({
    required this.storage,
    required this.nonces,
    required this.classHashes,
    required this.declaredContracts,
  });
  factory InitialReads._fromWire(native.WireInitialReads value) =>
      InitialReads._(
        storage: value.storage == null
            ? null
            : List.unmodifiable(
                value.storage!.map(
                  (item) => InitialReadsStorageEntry._fromWire(item),
                ),
              ),
        nonces: value.nonces == null
            ? null
            : List.unmodifiable(
                value.nonces!.map(
                  (item) => InitialReadsNonceEntry._fromWire(item),
                ),
              ),
        classHashes: value.classHashes == null
            ? null
            : List.unmodifiable(
                value.classHashes!.map(
                  (item) => InitialReadsClassHashEntry._fromWire(item),
                ),
              ),
        declaredContracts: value.declaredContracts == null
            ? null
            : List.unmodifiable(
                value.declaredContracts!.map(
                  (item) => InitialReadsDeclaredContractEntry._fromWire(item),
                ),
              ),
      );
}

final class InitialReadsClassHashEntry {
  final ContractAddress contractAddress;
  final ClassHash classHash;
  const InitialReadsClassHashEntry._({
    required this.contractAddress,
    required this.classHash,
  });
  factory InitialReadsClassHashEntry._fromWire(
    native.WireInitialReadsClassHashEntry value,
  ) => InitialReadsClassHashEntry._(
    contractAddress: ContractAddress._fromWire(value.contractAddress),
    classHash: ClassHash._fromWire(value.classHash),
  );
}

final class InitialReadsDeclaredContractEntry {
  final ClassHash classHash;
  final bool isDeclared;
  const InitialReadsDeclaredContractEntry._({
    required this.classHash,
    required this.isDeclared,
  });
  factory InitialReadsDeclaredContractEntry._fromWire(
    native.WireInitialReadsDeclaredContractEntry value,
  ) => InitialReadsDeclaredContractEntry._(
    classHash: ClassHash._fromWire(value.classHash),
    isDeclared: value.isDeclared,
  );
}

final class InitialReadsNonceEntry {
  final ContractAddress contractAddress;
  final Nonce nonce;
  const InitialReadsNonceEntry._({
    required this.contractAddress,
    required this.nonce,
  });
  factory InitialReadsNonceEntry._fromWire(
    native.WireInitialReadsNonceEntry value,
  ) => InitialReadsNonceEntry._(
    contractAddress: ContractAddress._fromWire(value.contractAddress),
    nonce: Nonce._fromWire(value.nonce),
  );
}

final class InitialReadsStorageEntry {
  final ContractAddress contractAddress;
  final StorageKey key;
  final Felt value;
  const InitialReadsStorageEntry._({
    required this.contractAddress,
    required this.key,
    required this.value,
  });
  factory InitialReadsStorageEntry._fromWire(
    native.WireInitialReadsStorageEntry value,
  ) => InitialReadsStorageEntry._(
    contractAddress: ContractAddress._fromWire(value.contractAddress),
    key: StorageKey.fromHex(value.key),
    value: Felt._fromWire(value.value),
  );
}

final class InnerCallExecutionResources {
  final BigInt l1Gas;
  final BigInt l2Gas;
  const InnerCallExecutionResources._({
    required this.l1Gas,
    required this.l2Gas,
  });
  factory InnerCallExecutionResources._fromWire(
    native.WireInnerCallExecutionResources value,
  ) => InnerCallExecutionResources._(l1Gas: value.l1Gas, l2Gas: value.l2Gas);
}

sealed class InvokeTransaction {
  const InvokeTransaction();
  factory InvokeTransaction._fromWire(native.WireInvokeTransaction value) =>
      switch (value.kind) {
        native.WireInvokeTransactionKind.v0 => InvokeTransactionV0Variant._(
          value: InvokeTransactionV0._fromWire(value.v0!),
        ),
        native.WireInvokeTransactionKind.v1 => InvokeTransactionV1Variant._(
          value: InvokeTransactionV1._fromWire(value.v1!),
        ),
        native.WireInvokeTransactionKind.v3 => InvokeTransactionV3Variant._(
          value: InvokeTransactionV3._fromWire(value.v3!),
        ),
      };
}

final class InvokeTransactionV0Variant extends InvokeTransaction {
  final InvokeTransactionV0 value;
  const InvokeTransactionV0Variant._({required this.value});
}

final class InvokeTransactionV1Variant extends InvokeTransaction {
  final InvokeTransactionV1 value;
  const InvokeTransactionV1Variant._({required this.value});
}

final class InvokeTransactionV3Variant extends InvokeTransaction {
  final InvokeTransactionV3 value;
  const InvokeTransactionV3Variant._({required this.value});
}

sealed class InvokeTransactionContent {
  const InvokeTransactionContent();
  factory InvokeTransactionContent._fromWire(
    native.WireInvokeTransactionContent value,
  ) => switch (value.kind) {
    native.WireInvokeTransactionContentKind.v0 => InvokeTransactionContentV0._(
      value: InvokeTransactionV0Content._fromWire(value.v0!),
    ),
    native.WireInvokeTransactionContentKind.v1 => InvokeTransactionContentV1._(
      value: InvokeTransactionV1Content._fromWire(value.v1!),
    ),
    native.WireInvokeTransactionContentKind.v3 => InvokeTransactionContentV3._(
      value: InvokeTransactionV3Content._fromWire(value.v3!),
    ),
  };
}

final class InvokeTransactionContentV0 extends InvokeTransactionContent {
  final InvokeTransactionV0Content value;
  const InvokeTransactionContentV0._({required this.value});
}

final class InvokeTransactionContentV1 extends InvokeTransactionContent {
  final InvokeTransactionV1Content value;
  const InvokeTransactionContentV1._({required this.value});
}

final class InvokeTransactionContentV3 extends InvokeTransactionContent {
  final InvokeTransactionV3Content value;
  const InvokeTransactionContentV3._({required this.value});
}

final class InvokeTransactionReceipt {
  final TransactionHash transactionHash;
  final FeePayment actualFee;
  final TransactionFinalityStatus finalityStatus;
  final List<MsgToL1> messagesSent;
  final List<Event> events;
  final ExecutionResources executionResources;
  final ExecutionResult executionResult;
  const InvokeTransactionReceipt._({
    required this.transactionHash,
    required this.actualFee,
    required this.finalityStatus,
    required this.messagesSent,
    required this.events,
    required this.executionResources,
    required this.executionResult,
  });
  factory InvokeTransactionReceipt._fromWire(
    native.WireInvokeTransactionReceipt value,
  ) => InvokeTransactionReceipt._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    actualFee: FeePayment._fromWire(value.actualFee),
    finalityStatus: TransactionFinalityStatus._fromWire(value.finalityStatus),
    messagesSent: List.unmodifiable(
      value.messagesSent.map((item) => MsgToL1._fromWire(item)),
    ),
    events: List.unmodifiable(
      value.events.map((item) => Event._fromWire(item)),
    ),
    executionResources: ExecutionResources._fromWire(value.executionResources),
    executionResult: ExecutionResult._fromWire(value.executionResult),
  );
}

final class InvokeTransactionTrace {
  final FunctionInvocation? validateInvocation;
  final ExecuteInvocation executeInvocation;
  final FunctionInvocation? feeTransferInvocation;
  final StateDiff? stateDiff;
  final ExecutionResources executionResources;
  const InvokeTransactionTrace._({
    required this.validateInvocation,
    required this.executeInvocation,
    required this.feeTransferInvocation,
    required this.stateDiff,
    required this.executionResources,
  });
  factory InvokeTransactionTrace._fromWire(
    native.WireInvokeTransactionTrace value,
  ) => InvokeTransactionTrace._(
    validateInvocation: value.validateInvocation == null
        ? null
        : FunctionInvocation._fromWire(value.validateInvocation!),
    executeInvocation: ExecuteInvocation._fromWire(value.executeInvocation),
    feeTransferInvocation: value.feeTransferInvocation == null
        ? null
        : FunctionInvocation._fromWire(value.feeTransferInvocation!),
    stateDiff: value.stateDiff == null
        ? null
        : StateDiff._fromWire(value.stateDiff!),
    executionResources: ExecutionResources._fromWire(value.executionResources),
  );
}

final class InvokeTransactionV0 {
  final TransactionHash transactionHash;
  final Felt maxFee;
  final List<Felt> signature;
  final ContractAddress contractAddress;
  final EntryPointSelector entryPointSelector;
  final List<Felt> calldata;
  const InvokeTransactionV0._({
    required this.transactionHash,
    required this.maxFee,
    required this.signature,
    required this.contractAddress,
    required this.entryPointSelector,
    required this.calldata,
  });
  factory InvokeTransactionV0._fromWire(native.WireInvokeTransactionV0 value) =>
      InvokeTransactionV0._(
        transactionHash: TransactionHash._fromWire(value.transactionHash),
        maxFee: Felt._fromWire(value.maxFee),
        signature: List.unmodifiable(
          value.signature.map((item) => Felt._fromWire(item)),
        ),
        contractAddress: ContractAddress._fromWire(value.contractAddress),
        entryPointSelector: EntryPointSelector._fromWire(
          value.entryPointSelector,
        ),
        calldata: List.unmodifiable(
          value.calldata.map((item) => Felt._fromWire(item)),
        ),
      );
}

final class InvokeTransactionV0Content {
  final Felt maxFee;
  final List<Felt> signature;
  final ContractAddress contractAddress;
  final EntryPointSelector entryPointSelector;
  final List<Felt> calldata;
  const InvokeTransactionV0Content._({
    required this.maxFee,
    required this.signature,
    required this.contractAddress,
    required this.entryPointSelector,
    required this.calldata,
  });
  factory InvokeTransactionV0Content._fromWire(
    native.WireInvokeTransactionV0Content value,
  ) => InvokeTransactionV0Content._(
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    contractAddress: ContractAddress._fromWire(value.contractAddress),
    entryPointSelector: EntryPointSelector._fromWire(value.entryPointSelector),
    calldata: List.unmodifiable(
      value.calldata.map((item) => Felt._fromWire(item)),
    ),
  );
}

final class InvokeTransactionV1 {
  final TransactionHash transactionHash;
  final ContractAddress senderAddress;
  final List<Felt> calldata;
  final Felt maxFee;
  final List<Felt> signature;
  final Nonce nonce;
  const InvokeTransactionV1._({
    required this.transactionHash,
    required this.senderAddress,
    required this.calldata,
    required this.maxFee,
    required this.signature,
    required this.nonce,
  });
  factory InvokeTransactionV1._fromWire(native.WireInvokeTransactionV1 value) =>
      InvokeTransactionV1._(
        transactionHash: TransactionHash._fromWire(value.transactionHash),
        senderAddress: ContractAddress._fromWire(value.senderAddress),
        calldata: List.unmodifiable(
          value.calldata.map((item) => Felt._fromWire(item)),
        ),
        maxFee: Felt._fromWire(value.maxFee),
        signature: List.unmodifiable(
          value.signature.map((item) => Felt._fromWire(item)),
        ),
        nonce: Nonce._fromWire(value.nonce),
      );
}

final class InvokeTransactionV1Content {
  final ContractAddress senderAddress;
  final List<Felt> calldata;
  final Felt maxFee;
  final List<Felt> signature;
  final Nonce nonce;
  const InvokeTransactionV1Content._({
    required this.senderAddress,
    required this.calldata,
    required this.maxFee,
    required this.signature,
    required this.nonce,
  });
  factory InvokeTransactionV1Content._fromWire(
    native.WireInvokeTransactionV1Content value,
  ) => InvokeTransactionV1Content._(
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    calldata: List.unmodifiable(
      value.calldata.map((item) => Felt._fromWire(item)),
    ),
    maxFee: Felt._fromWire(value.maxFee),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
  );
}

final class InvokeTransactionV3 {
  final TransactionHash transactionHash;
  final ContractAddress senderAddress;
  final List<Felt> calldata;
  final List<Felt> signature;
  final Nonce nonce;
  final ResourceBoundsMapping resourceBounds;
  final BigInt tip;
  final List<Felt> paymasterData;
  final List<Felt> accountDeploymentData;
  final DataAvailabilityMode nonceDataAvailabilityMode;
  final DataAvailabilityMode feeDataAvailabilityMode;
  final List<Felt>? proofFacts;
  const InvokeTransactionV3._({
    required this.transactionHash,
    required this.senderAddress,
    required this.calldata,
    required this.signature,
    required this.nonce,
    required this.resourceBounds,
    required this.tip,
    required this.paymasterData,
    required this.accountDeploymentData,
    required this.nonceDataAvailabilityMode,
    required this.feeDataAvailabilityMode,
    required this.proofFacts,
  });
  factory InvokeTransactionV3._fromWire(native.WireInvokeTransactionV3 value) =>
      InvokeTransactionV3._(
        transactionHash: TransactionHash._fromWire(value.transactionHash),
        senderAddress: ContractAddress._fromWire(value.senderAddress),
        calldata: List.unmodifiable(
          value.calldata.map((item) => Felt._fromWire(item)),
        ),
        signature: List.unmodifiable(
          value.signature.map((item) => Felt._fromWire(item)),
        ),
        nonce: Nonce._fromWire(value.nonce),
        resourceBounds: ResourceBoundsMapping._fromWire(value.resourceBounds),
        tip: value.tip,
        paymasterData: List.unmodifiable(
          value.paymasterData.map((item) => Felt._fromWire(item)),
        ),
        accountDeploymentData: List.unmodifiable(
          value.accountDeploymentData.map((item) => Felt._fromWire(item)),
        ),
        nonceDataAvailabilityMode: DataAvailabilityMode._fromWire(
          value.nonceDataAvailabilityMode,
        ),
        feeDataAvailabilityMode: DataAvailabilityMode._fromWire(
          value.feeDataAvailabilityMode,
        ),
        proofFacts: value.proofFacts == null
            ? null
            : List.unmodifiable(
                value.proofFacts!.map((item) => Felt._fromWire(item)),
              ),
      );
}

final class InvokeTransactionV3Content {
  final ContractAddress senderAddress;
  final List<Felt> calldata;
  final List<Felt> signature;
  final Nonce nonce;
  final ResourceBoundsMapping resourceBounds;
  final BigInt tip;
  final List<Felt> paymasterData;
  final List<Felt> accountDeploymentData;
  final DataAvailabilityMode nonceDataAvailabilityMode;
  final DataAvailabilityMode feeDataAvailabilityMode;
  final List<Felt>? proofFacts;
  const InvokeTransactionV3Content._({
    required this.senderAddress,
    required this.calldata,
    required this.signature,
    required this.nonce,
    required this.resourceBounds,
    required this.tip,
    required this.paymasterData,
    required this.accountDeploymentData,
    required this.nonceDataAvailabilityMode,
    required this.feeDataAvailabilityMode,
    required this.proofFacts,
  });
  factory InvokeTransactionV3Content._fromWire(
    native.WireInvokeTransactionV3Content value,
  ) => InvokeTransactionV3Content._(
    senderAddress: ContractAddress._fromWire(value.senderAddress),
    calldata: List.unmodifiable(
      value.calldata.map((item) => Felt._fromWire(item)),
    ),
    signature: List.unmodifiable(
      value.signature.map((item) => Felt._fromWire(item)),
    ),
    nonce: Nonce._fromWire(value.nonce),
    resourceBounds: ResourceBoundsMapping._fromWire(value.resourceBounds),
    tip: value.tip,
    paymasterData: List.unmodifiable(
      value.paymasterData.map((item) => Felt._fromWire(item)),
    ),
    accountDeploymentData: List.unmodifiable(
      value.accountDeploymentData.map((item) => Felt._fromWire(item)),
    ),
    nonceDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.nonceDataAvailabilityMode,
    ),
    feeDataAvailabilityMode: DataAvailabilityMode._fromWire(
      value.feeDataAvailabilityMode,
    ),
    proofFacts: value.proofFacts == null
        ? null
        : List.unmodifiable(
            value.proofFacts!.map((item) => Felt._fromWire(item)),
          ),
  );
}

enum L1DataAvailabilityMode {
  blob,
  calldata;

  static L1DataAvailabilityMode _fromWire(
    native.WireL1DataAvailabilityMode value,
  ) => values[value.index];
}

final class L1HandlerTransaction {
  final TransactionHash transactionHash;
  final TransactionVersion version;
  final BigInt nonce;
  final ContractAddress contractAddress;
  final EntryPointSelector entryPointSelector;
  final List<Felt> calldata;
  const L1HandlerTransaction._({
    required this.transactionHash,
    required this.version,
    required this.nonce,
    required this.contractAddress,
    required this.entryPointSelector,
    required this.calldata,
  });
  factory L1HandlerTransaction._fromWire(
    native.WireL1HandlerTransaction value,
  ) => L1HandlerTransaction._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    version: TransactionVersion._fromWire(value.version),
    nonce: value.nonce,
    contractAddress: ContractAddress._fromWire(value.contractAddress),
    entryPointSelector: EntryPointSelector._fromWire(value.entryPointSelector),
    calldata: List.unmodifiable(
      value.calldata.map((item) => Felt._fromWire(item)),
    ),
  );
}

final class L1HandlerTransactionContent {
  final TransactionVersion version;
  final BigInt nonce;
  final ContractAddress contractAddress;
  final EntryPointSelector entryPointSelector;
  final List<Felt> calldata;
  const L1HandlerTransactionContent._({
    required this.version,
    required this.nonce,
    required this.contractAddress,
    required this.entryPointSelector,
    required this.calldata,
  });
  factory L1HandlerTransactionContent._fromWire(
    native.WireL1HandlerTransactionContent value,
  ) => L1HandlerTransactionContent._(
    version: TransactionVersion._fromWire(value.version),
    nonce: value.nonce,
    contractAddress: ContractAddress._fromWire(value.contractAddress),
    entryPointSelector: EntryPointSelector._fromWire(value.entryPointSelector),
    calldata: List.unmodifiable(
      value.calldata.map((item) => Felt._fromWire(item)),
    ),
  );
}

final class L1HandlerTransactionReceipt {
  final Uint8List messageHash;
  final TransactionHash transactionHash;
  final FeePayment actualFee;
  final TransactionFinalityStatus finalityStatus;
  final List<MsgToL1> messagesSent;
  final List<Event> events;
  final ExecutionResources executionResources;
  final ExecutionResult executionResult;
  const L1HandlerTransactionReceipt._({
    required this.messageHash,
    required this.transactionHash,
    required this.actualFee,
    required this.finalityStatus,
    required this.messagesSent,
    required this.events,
    required this.executionResources,
    required this.executionResult,
  });
  factory L1HandlerTransactionReceipt._fromWire(
    native.WireL1HandlerTransactionReceipt value,
  ) => L1HandlerTransactionReceipt._(
    messageHash: Uint8List.fromList(value.messageHash).asUnmodifiableView(),
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    actualFee: FeePayment._fromWire(value.actualFee),
    finalityStatus: TransactionFinalityStatus._fromWire(value.finalityStatus),
    messagesSent: List.unmodifiable(
      value.messagesSent.map((item) => MsgToL1._fromWire(item)),
    ),
    events: List.unmodifiable(
      value.events.map((item) => Event._fromWire(item)),
    ),
    executionResources: ExecutionResources._fromWire(value.executionResources),
    executionResult: ExecutionResult._fromWire(value.executionResult),
  );
}

final class L1HandlerTransactionTrace {
  final ExecuteInvocation functionInvocation;
  final StateDiff? stateDiff;
  final ExecutionResources executionResources;
  const L1HandlerTransactionTrace._({
    required this.functionInvocation,
    required this.stateDiff,
    required this.executionResources,
  });
  factory L1HandlerTransactionTrace._fromWire(
    native.WireL1HandlerTransactionTrace value,
  ) => L1HandlerTransactionTrace._(
    functionInvocation: ExecuteInvocation._fromWire(value.functionInvocation),
    stateDiff: value.stateDiff == null
        ? null
        : StateDiff._fromWire(value.stateDiff!),
    executionResources: ExecutionResources._fromWire(value.executionResources),
  );
}

sealed class LegacyContractAbiEntry {
  const LegacyContractAbiEntry();
  factory LegacyContractAbiEntry._fromWire(
    native.WireLegacyContractAbiEntry value,
  ) => switch (value.kind) {
    native.WireLegacyContractAbiEntryKind.function =>
      LegacyContractAbiEntryFunction._(
        value: LegacyFunctionAbiEntry._fromWire(value.function!),
      ),
    native.WireLegacyContractAbiEntryKind.event =>
      LegacyContractAbiEntryEvent._(
        value: LegacyEventAbiEntry._fromWire(value.event!),
      ),
    native.WireLegacyContractAbiEntryKind.struct =>
      LegacyContractAbiEntryStruct._(
        value: LegacyStructAbiEntry._fromWire(value.entryStruct!),
      ),
  };
}

final class LegacyContractAbiEntryFunction extends LegacyContractAbiEntry {
  final LegacyFunctionAbiEntry value;
  const LegacyContractAbiEntryFunction._({required this.value});
}

final class LegacyContractAbiEntryEvent extends LegacyContractAbiEntry {
  final LegacyEventAbiEntry value;
  const LegacyContractAbiEntryEvent._({required this.value});
}

final class LegacyContractAbiEntryStruct extends LegacyContractAbiEntry {
  final LegacyStructAbiEntry value;
  const LegacyContractAbiEntryStruct._({required this.value});
}

final class LegacyContractEntryPoint {
  final BigInt offset;
  final Felt selector;
  const LegacyContractEntryPoint._({
    required this.offset,
    required this.selector,
  });
  factory LegacyContractEntryPoint._fromWire(
    native.WireLegacyContractEntryPoint value,
  ) => LegacyContractEntryPoint._(
    offset: value.offset,
    selector: Felt._fromWire(value.selector),
  );
}

final class LegacyEntryPointsByType {
  final List<LegacyContractEntryPoint> constructor;
  final List<LegacyContractEntryPoint> external;
  final List<LegacyContractEntryPoint> l1Handler;
  const LegacyEntryPointsByType._({
    required this.constructor,
    required this.external,
    required this.l1Handler,
  });
  factory LegacyEntryPointsByType._fromWire(
    native.WireLegacyEntryPointsByType value,
  ) => LegacyEntryPointsByType._(
    constructor: List.unmodifiable(
      value.constructor.map((item) => LegacyContractEntryPoint._fromWire(item)),
    ),
    external: List.unmodifiable(
      value.external_.map((item) => LegacyContractEntryPoint._fromWire(item)),
    ),
    l1Handler: List.unmodifiable(
      value.l1Handler.map((item) => LegacyContractEntryPoint._fromWire(item)),
    ),
  );
}

final class LegacyEventAbiEntry {
  final LegacyEventAbiType abiType;
  final String name;
  final List<LegacyTypedParameter> keys;
  final List<LegacyTypedParameter> data;
  const LegacyEventAbiEntry._({
    required this.abiType,
    required this.name,
    required this.keys,
    required this.data,
  });
  factory LegacyEventAbiEntry._fromWire(native.WireLegacyEventAbiEntry value) =>
      LegacyEventAbiEntry._(
        abiType: LegacyEventAbiType._fromWire(value.abiType),
        name: value.name,
        keys: List.unmodifiable(
          value.keys.map((item) => LegacyTypedParameter._fromWire(item)),
        ),
        data: List.unmodifiable(
          value.data.map((item) => LegacyTypedParameter._fromWire(item)),
        ),
      );
}

enum LegacyEventAbiType {
  event;

  static LegacyEventAbiType _fromWire(native.WireLegacyEventAbiType value) =>
      values[value.index];
}

final class LegacyFunctionAbiEntry {
  final LegacyFunctionAbiType abiType;
  final String name;
  final List<LegacyTypedParameter> inputs;
  final List<LegacyTypedParameter> outputs;
  final FunctionStateMutability? stateMutability;
  const LegacyFunctionAbiEntry._({
    required this.abiType,
    required this.name,
    required this.inputs,
    required this.outputs,
    required this.stateMutability,
  });
  factory LegacyFunctionAbiEntry._fromWire(
    native.WireLegacyFunctionAbiEntry value,
  ) => LegacyFunctionAbiEntry._(
    abiType: LegacyFunctionAbiType._fromWire(value.abiType),
    name: value.name,
    inputs: List.unmodifiable(
      value.inputs.map((item) => LegacyTypedParameter._fromWire(item)),
    ),
    outputs: List.unmodifiable(
      value.outputs.map((item) => LegacyTypedParameter._fromWire(item)),
    ),
    stateMutability: value.stateMutability == null
        ? null
        : FunctionStateMutability._fromWire(value.stateMutability!),
  );
}

enum LegacyFunctionAbiType {
  function,
  l1Handler,
  constructor;

  static LegacyFunctionAbiType _fromWire(
    native.WireLegacyFunctionAbiType value,
  ) => values[value.index];
}

final class LegacyStructAbiEntry {
  final LegacyStructAbiType abiType;
  final String name;
  final BigInt size;
  final List<LegacyStructMember> members;
  const LegacyStructAbiEntry._({
    required this.abiType,
    required this.name,
    required this.size,
    required this.members,
  });
  factory LegacyStructAbiEntry._fromWire(
    native.WireLegacyStructAbiEntry value,
  ) => LegacyStructAbiEntry._(
    abiType: LegacyStructAbiType._fromWire(value.abiType),
    name: value.name,
    size: value.size,
    members: List.unmodifiable(
      value.members.map((item) => LegacyStructMember._fromWire(item)),
    ),
  );
}

enum LegacyStructAbiType {
  struct;

  static LegacyStructAbiType _fromWire(native.WireLegacyStructAbiType value) =>
      values[value.index];
}

final class LegacyStructMember {
  final String name;
  final String abiType;
  final BigInt offset;
  const LegacyStructMember._({
    required this.name,
    required this.abiType,
    required this.offset,
  });
  factory LegacyStructMember._fromWire(native.WireLegacyStructMember value) =>
      LegacyStructMember._(
        name: value.name,
        abiType: value.abiType,
        offset: value.offset,
      );
}

final class LegacyTypedParameter {
  final String name;
  final String abiType;
  const LegacyTypedParameter._({required this.name, required this.abiType});
  factory LegacyTypedParameter._fromWire(
    native.WireLegacyTypedParameter value,
  ) => LegacyTypedParameter._(name: value.name, abiType: value.abiType);
}

sealed class MaybePreConfirmedBlockWithReceipts {
  const MaybePreConfirmedBlockWithReceipts();
  factory MaybePreConfirmedBlockWithReceipts._fromWire(
    native.WireMaybePreConfirmedBlockWithReceipts value,
  ) => switch (value.kind) {
    native.WireMaybePreConfirmedBlockWithReceiptsKind.block =>
      MaybePreConfirmedBlockWithReceiptsBlock._(
        value: BlockWithReceipts._fromWire(value.block!),
      ),
    native.WireMaybePreConfirmedBlockWithReceiptsKind.preConfirmedBlock =>
      MaybePreConfirmedBlockWithReceiptsPreConfirmedBlock._(
        value: PreConfirmedBlockWithReceipts._fromWire(
          value.preConfirmedBlock!,
        ),
      ),
  };
}

final class MaybePreConfirmedBlockWithReceiptsBlock
    extends MaybePreConfirmedBlockWithReceipts {
  final BlockWithReceipts value;
  const MaybePreConfirmedBlockWithReceiptsBlock._({required this.value});
}

final class MaybePreConfirmedBlockWithReceiptsPreConfirmedBlock
    extends MaybePreConfirmedBlockWithReceipts {
  final PreConfirmedBlockWithReceipts value;
  const MaybePreConfirmedBlockWithReceiptsPreConfirmedBlock._({
    required this.value,
  });
}

sealed class MaybePreConfirmedBlockWithTxHashes {
  const MaybePreConfirmedBlockWithTxHashes();
  factory MaybePreConfirmedBlockWithTxHashes._fromWire(
    native.WireMaybePreConfirmedBlockWithTxHashes value,
  ) => switch (value.kind) {
    native.WireMaybePreConfirmedBlockWithTxHashesKind.block =>
      MaybePreConfirmedBlockWithTxHashesBlock._(
        value: BlockWithTxHashes._fromWire(value.block!),
      ),
    native.WireMaybePreConfirmedBlockWithTxHashesKind.preConfirmedBlock =>
      MaybePreConfirmedBlockWithTxHashesPreConfirmedBlock._(
        value: PreConfirmedBlockWithTxHashes._fromWire(
          value.preConfirmedBlock!,
        ),
      ),
  };
}

final class MaybePreConfirmedBlockWithTxHashesBlock
    extends MaybePreConfirmedBlockWithTxHashes {
  final BlockWithTxHashes value;
  const MaybePreConfirmedBlockWithTxHashesBlock._({required this.value});
}

final class MaybePreConfirmedBlockWithTxHashesPreConfirmedBlock
    extends MaybePreConfirmedBlockWithTxHashes {
  final PreConfirmedBlockWithTxHashes value;
  const MaybePreConfirmedBlockWithTxHashesPreConfirmedBlock._({
    required this.value,
  });
}

sealed class MaybePreConfirmedBlockWithTxs {
  const MaybePreConfirmedBlockWithTxs();
  factory MaybePreConfirmedBlockWithTxs._fromWire(
    native.WireMaybePreConfirmedBlockWithTxs value,
  ) => switch (value.kind) {
    native.WireMaybePreConfirmedBlockWithTxsKind.block =>
      MaybePreConfirmedBlockWithTxsBlock._(
        value: BlockWithTxs._fromWire(value.block!),
      ),
    native.WireMaybePreConfirmedBlockWithTxsKind.preConfirmedBlock =>
      MaybePreConfirmedBlockWithTxsPreConfirmedBlock._(
        value: PreConfirmedBlockWithTxs._fromWire(value.preConfirmedBlock!),
      ),
  };
}

final class MaybePreConfirmedBlockWithTxsBlock
    extends MaybePreConfirmedBlockWithTxs {
  final BlockWithTxs value;
  const MaybePreConfirmedBlockWithTxsBlock._({required this.value});
}

final class MaybePreConfirmedBlockWithTxsPreConfirmedBlock
    extends MaybePreConfirmedBlockWithTxs {
  final PreConfirmedBlockWithTxs value;
  const MaybePreConfirmedBlockWithTxsPreConfirmedBlock._({required this.value});
}

sealed class MaybePreConfirmedStateUpdate {
  const MaybePreConfirmedStateUpdate();
  factory MaybePreConfirmedStateUpdate._fromWire(
    native.WireMaybePreConfirmedStateUpdate value,
  ) => switch (value.kind) {
    native.WireMaybePreConfirmedStateUpdateKind.update =>
      MaybePreConfirmedStateUpdateUpdate._(
        value: StateUpdate._fromWire(value.update!),
      ),
    native.WireMaybePreConfirmedStateUpdateKind.preConfirmedUpdate =>
      MaybePreConfirmedStateUpdatePreConfirmedUpdate._(
        value: PreConfirmedStateUpdate._fromWire(value.preConfirmedUpdate!),
      ),
  };
}

final class MaybePreConfirmedStateUpdateUpdate
    extends MaybePreConfirmedStateUpdate {
  final StateUpdate value;
  const MaybePreConfirmedStateUpdateUpdate._({required this.value});
}

final class MaybePreConfirmedStateUpdatePreConfirmedUpdate
    extends MaybePreConfirmedStateUpdate {
  final PreConfirmedStateUpdate value;
  const MaybePreConfirmedStateUpdatePreConfirmedUpdate._({required this.value});
}

sealed class MerkleNode {
  const MerkleNode();
  factory MerkleNode._fromWire(native.WireMerkleNode value) =>
      switch (value.kind) {
        native.WireMerkleNodeKind.binaryNode => MerkleNodeBinaryNode._(
          value: BinaryNode._fromWire(value.binaryNode!),
        ),
        native.WireMerkleNodeKind.edgeNode => MerkleNodeEdgeNode._(
          value: EdgeNode._fromWire(value.edgeNode!),
        ),
      };
}

final class MerkleNodeBinaryNode extends MerkleNode {
  final BinaryNode value;
  const MerkleNodeBinaryNode._({required this.value});
}

final class MerkleNodeEdgeNode extends MerkleNode {
  final EdgeNode value;
  const MerkleNodeEdgeNode._({required this.value});
}

final class MessageStatus {
  final TransactionHash transactionHash;
  final TransactionFinalityStatus finalityStatus;
  final ExecutionResult executionResult;
  const MessageStatus._({
    required this.transactionHash,
    required this.finalityStatus,
    required this.executionResult,
  });
  factory MessageStatus._fromWire(native.WireMessageStatus value) =>
      MessageStatus._(
        transactionHash: TransactionHash._fromWire(value.transactionHash),
        finalityStatus: TransactionFinalityStatus._fromWire(
          value.finalityStatus,
        ),
        executionResult: ExecutionResult._fromWire(value.executionResult),
      );
}

final class MigratedCompiledClassItem {
  final ClassHash classHash;
  final Felt compiledClassHash;
  const MigratedCompiledClassItem._({
    required this.classHash,
    required this.compiledClassHash,
  });
  factory MigratedCompiledClassItem._fromWire(
    native.WireMigratedCompiledClassItem value,
  ) => MigratedCompiledClassItem._(
    classHash: ClassHash._fromWire(value.classHash),
    compiledClassHash: Felt._fromWire(value.compiledClassHash),
  );
}

final class MsgToL1 {
  final ContractAddress fromAddress;
  final Felt toAddress;
  final List<Felt> payload;
  const MsgToL1._({
    required this.fromAddress,
    required this.toAddress,
    required this.payload,
  });
  factory MsgToL1._fromWire(native.WireMsgToL1 value) => MsgToL1._(
    fromAddress: ContractAddress._fromWire(value.fromAddress),
    toAddress: Felt._fromWire(value.toAddress),
    payload: List.unmodifiable(
      value.payload.map((item) => Felt._fromWire(item)),
    ),
  );
}

final class NonceUpdate {
  final ContractAddress contractAddress;
  final Nonce nonce;
  const NonceUpdate._({required this.contractAddress, required this.nonce});
  factory NonceUpdate._fromWire(native.WireNonceUpdate value) => NonceUpdate._(
    contractAddress: ContractAddress._fromWire(value.contractAddress),
    nonce: Nonce._fromWire(value.nonce),
  );
}

final class OrderedEvent {
  final BigInt order;
  final List<Felt> keys;
  final List<Felt> data;
  const OrderedEvent._({
    required this.order,
    required this.keys,
    required this.data,
  });
  factory OrderedEvent._fromWire(native.WireOrderedEvent value) =>
      OrderedEvent._(
        order: value.order,
        keys: List.unmodifiable(value.keys.map((item) => Felt._fromWire(item))),
        data: List.unmodifiable(value.data.map((item) => Felt._fromWire(item))),
      );
}

final class OrderedMessage {
  final BigInt order;
  final ContractAddress fromAddress;
  final Felt toAddress;
  final List<Felt> payload;
  const OrderedMessage._({
    required this.order,
    required this.fromAddress,
    required this.toAddress,
    required this.payload,
  });
  factory OrderedMessage._fromWire(native.WireOrderedMessage value) =>
      OrderedMessage._(
        order: value.order,
        fromAddress: ContractAddress._fromWire(value.fromAddress),
        toAddress: Felt._fromWire(value.toAddress),
        payload: List.unmodifiable(
          value.payload.map((item) => Felt._fromWire(item)),
        ),
      );
}

final class PreConfirmedBlockWithReceipts {
  final List<TransactionWithReceipt> transactions;
  final BigInt blockNumber;
  final BigInt timestamp;
  final ContractAddress sequencerAddress;
  final ResourcePrice l1GasPrice;
  final ResourcePrice l2GasPrice;
  final ResourcePrice l1DataGasPrice;
  final L1DataAvailabilityMode l1DaMode;
  final String starknetVersion;
  const PreConfirmedBlockWithReceipts._({
    required this.transactions,
    required this.blockNumber,
    required this.timestamp,
    required this.sequencerAddress,
    required this.l1GasPrice,
    required this.l2GasPrice,
    required this.l1DataGasPrice,
    required this.l1DaMode,
    required this.starknetVersion,
  });
  factory PreConfirmedBlockWithReceipts._fromWire(
    native.WirePreConfirmedBlockWithReceipts value,
  ) => PreConfirmedBlockWithReceipts._(
    transactions: List.unmodifiable(
      value.transactions.map((item) => TransactionWithReceipt._fromWire(item)),
    ),
    blockNumber: value.blockNumber,
    timestamp: value.timestamp,
    sequencerAddress: ContractAddress._fromWire(value.sequencerAddress),
    l1GasPrice: ResourcePrice._fromWire(value.l1GasPrice),
    l2GasPrice: ResourcePrice._fromWire(value.l2GasPrice),
    l1DataGasPrice: ResourcePrice._fromWire(value.l1DataGasPrice),
    l1DaMode: L1DataAvailabilityMode._fromWire(value.l1DaMode),
    starknetVersion: value.starknetVersion,
  );
}

final class PreConfirmedBlockWithTxHashes {
  final List<TransactionHash> transactions;
  final BigInt blockNumber;
  final BigInt timestamp;
  final ContractAddress sequencerAddress;
  final ResourcePrice l1GasPrice;
  final ResourcePrice l2GasPrice;
  final ResourcePrice l1DataGasPrice;
  final L1DataAvailabilityMode l1DaMode;
  final String starknetVersion;
  const PreConfirmedBlockWithTxHashes._({
    required this.transactions,
    required this.blockNumber,
    required this.timestamp,
    required this.sequencerAddress,
    required this.l1GasPrice,
    required this.l2GasPrice,
    required this.l1DataGasPrice,
    required this.l1DaMode,
    required this.starknetVersion,
  });
  factory PreConfirmedBlockWithTxHashes._fromWire(
    native.WirePreConfirmedBlockWithTxHashes value,
  ) => PreConfirmedBlockWithTxHashes._(
    transactions: List.unmodifiable(
      value.transactions.map((item) => TransactionHash._fromWire(item)),
    ),
    blockNumber: value.blockNumber,
    timestamp: value.timestamp,
    sequencerAddress: ContractAddress._fromWire(value.sequencerAddress),
    l1GasPrice: ResourcePrice._fromWire(value.l1GasPrice),
    l2GasPrice: ResourcePrice._fromWire(value.l2GasPrice),
    l1DataGasPrice: ResourcePrice._fromWire(value.l1DataGasPrice),
    l1DaMode: L1DataAvailabilityMode._fromWire(value.l1DaMode),
    starknetVersion: value.starknetVersion,
  );
}

final class PreConfirmedBlockWithTxs {
  final List<Transaction> transactions;
  final BigInt blockNumber;
  final BigInt timestamp;
  final ContractAddress sequencerAddress;
  final ResourcePrice l1GasPrice;
  final ResourcePrice l2GasPrice;
  final ResourcePrice l1DataGasPrice;
  final L1DataAvailabilityMode l1DaMode;
  final String starknetVersion;
  const PreConfirmedBlockWithTxs._({
    required this.transactions,
    required this.blockNumber,
    required this.timestamp,
    required this.sequencerAddress,
    required this.l1GasPrice,
    required this.l2GasPrice,
    required this.l1DataGasPrice,
    required this.l1DaMode,
    required this.starknetVersion,
  });
  factory PreConfirmedBlockWithTxs._fromWire(
    native.WirePreConfirmedBlockWithTxs value,
  ) => PreConfirmedBlockWithTxs._(
    transactions: List.unmodifiable(
      value.transactions.map((item) => Transaction._fromWire(item)),
    ),
    blockNumber: value.blockNumber,
    timestamp: value.timestamp,
    sequencerAddress: ContractAddress._fromWire(value.sequencerAddress),
    l1GasPrice: ResourcePrice._fromWire(value.l1GasPrice),
    l2GasPrice: ResourcePrice._fromWire(value.l2GasPrice),
    l1DataGasPrice: ResourcePrice._fromWire(value.l1DataGasPrice),
    l1DaMode: L1DataAvailabilityMode._fromWire(value.l1DaMode),
    starknetVersion: value.starknetVersion,
  );
}

final class PreConfirmedStateUpdate {
  final Felt? oldRoot;
  final StateDiff stateDiff;
  const PreConfirmedStateUpdate._({
    required this.oldRoot,
    required this.stateDiff,
  });
  factory PreConfirmedStateUpdate._fromWire(
    native.WirePreConfirmedStateUpdate value,
  ) => PreConfirmedStateUpdate._(
    oldRoot: value.oldRoot == null ? null : Felt._fromWire(value.oldRoot!),
    stateDiff: StateDiff._fromWire(value.stateDiff),
  );
}

enum PriceUnit {
  wei,
  fri;

  static PriceUnit _fromWire(native.WirePriceUnit value) => values[value.index];
}

sealed class ReceiptBlock {
  const ReceiptBlock();
  factory ReceiptBlock._fromWire(native.WireReceiptBlock value) =>
      switch (value.kind) {
        native.WireReceiptBlockKind.preConfirmed => ReceiptBlockPreConfirmed._(
          blockNumber: value.preConfirmed!.blockNumber,
        ),
        native.WireReceiptBlockKind.block => ReceiptBlockBlock._(
          blockHash: BlockHash._fromWire(value.block!.blockHash),
          blockNumber: value.block!.blockNumber,
        ),
      };
}

final class ReceiptBlockPreConfirmed extends ReceiptBlock {
  final BigInt blockNumber;
  const ReceiptBlockPreConfirmed._({required this.blockNumber});
}

final class ReceiptBlockBlock extends ReceiptBlock {
  final BlockHash blockHash;
  final BigInt blockNumber;
  const ReceiptBlockBlock._({
    required this.blockHash,
    required this.blockNumber,
  });
}

final class ReplacedClassItem {
  final ContractAddress contractAddress;
  final ClassHash classHash;
  const ReplacedClassItem._({
    required this.contractAddress,
    required this.classHash,
  });
  factory ReplacedClassItem._fromWire(native.WireReplacedClassItem value) =>
      ReplacedClassItem._(
        contractAddress: ContractAddress._fromWire(value.contractAddress),
        classHash: ClassHash._fromWire(value.classHash),
      );
}

final class ResourceBounds {
  final BigInt maxAmount;
  final BigInt maxPricePerUnit;
  const ResourceBounds._({
    required this.maxAmount,
    required this.maxPricePerUnit,
  });
  factory ResourceBounds({
    required BigInt maxAmount,
    required BigInt maxPricePerUnit,
  }) => ResourceBounds._(
    maxAmount: _checkedUnsigned(maxAmount, 64, 'maxAmount'),
    maxPricePerUnit: _checkedUnsigned(maxPricePerUnit, 128, 'maxPricePerUnit'),
  );
  factory ResourceBounds._fromWire(native.WireResourceBounds value) =>
      ResourceBounds._(
        maxAmount: value.maxAmount,
        maxPricePerUnit: _unsignedBytes(value.maxPricePerUnit),
      );
}

final class ResourceBoundsMapping {
  final ResourceBounds l1Gas;
  final ResourceBounds l1DataGas;
  final ResourceBounds l2Gas;
  const ResourceBoundsMapping._({
    required this.l1Gas,
    required this.l1DataGas,
    required this.l2Gas,
  });
  const ResourceBoundsMapping({
    required this.l1Gas,
    required this.l1DataGas,
    required this.l2Gas,
  });
  factory ResourceBoundsMapping._fromWire(
    native.WireResourceBoundsMapping value,
  ) => ResourceBoundsMapping._(
    l1Gas: ResourceBounds._fromWire(value.l1Gas),
    l1DataGas: ResourceBounds._fromWire(value.l1DataGas),
    l2Gas: ResourceBounds._fromWire(value.l2Gas),
  );
}

final class ResourcePrice {
  final Felt priceInFri;
  final Felt priceInWei;
  const ResourcePrice._({required this.priceInFri, required this.priceInWei});
  factory ResourcePrice._fromWire(native.WireResourcePrice value) =>
      ResourcePrice._(
        priceInFri: Felt._fromWire(value.priceInFri),
        priceInWei: Felt._fromWire(value.priceInWei),
      );
}

final class RevertedInvocation {
  final String revertReason;
  const RevertedInvocation._({required this.revertReason});
  factory RevertedInvocation._fromWire(native.WireRevertedInvocation value) =>
      RevertedInvocation._(revertReason: value.revertReason);
}

final class SierraEntryPoint {
  final Felt selector;
  final BigInt functionIdx;
  const SierraEntryPoint._({required this.selector, required this.functionIdx});
  factory SierraEntryPoint({
    required EntryPointSelector selector,
    required BigInt functionIdx,
  }) => SierraEntryPoint._(
    selector: selector,
    functionIdx: _checkedUnsigned(functionIdx, 64, 'functionIdx'),
  );
  factory SierraEntryPoint._fromWire(native.WireSierraEntryPoint value) =>
      SierraEntryPoint._(
        selector: Felt._fromWire(value.selector),
        functionIdx: value.functionIdx,
      );
}

final class StateDiff {
  final List<ContractStorageDiffItem> storageDiffs;
  final List<Felt> deprecatedDeclaredClasses;
  final List<DeclaredClassItem> declaredClasses;
  final List<MigratedCompiledClassItem>? migratedCompiledClasses;
  final List<DeployedContractItem> deployedContracts;
  final List<ReplacedClassItem> replacedClasses;
  final List<NonceUpdate> nonces;
  const StateDiff._({
    required this.storageDiffs,
    required this.deprecatedDeclaredClasses,
    required this.declaredClasses,
    required this.migratedCompiledClasses,
    required this.deployedContracts,
    required this.replacedClasses,
    required this.nonces,
  });
  factory StateDiff._fromWire(native.WireStateDiff value) => StateDiff._(
    storageDiffs: List.unmodifiable(
      value.storageDiffs.map((item) => ContractStorageDiffItem._fromWire(item)),
    ),
    deprecatedDeclaredClasses: List.unmodifiable(
      value.deprecatedDeclaredClasses.map((item) => Felt._fromWire(item)),
    ),
    declaredClasses: List.unmodifiable(
      value.declaredClasses.map((item) => DeclaredClassItem._fromWire(item)),
    ),
    migratedCompiledClasses: value.migratedCompiledClasses == null
        ? null
        : List.unmodifiable(
            value.migratedCompiledClasses!.map(
              (item) => MigratedCompiledClassItem._fromWire(item),
            ),
          ),
    deployedContracts: List.unmodifiable(
      value.deployedContracts.map(
        (item) => DeployedContractItem._fromWire(item),
      ),
    ),
    replacedClasses: List.unmodifiable(
      value.replacedClasses.map((item) => ReplacedClassItem._fromWire(item)),
    ),
    nonces: List.unmodifiable(
      value.nonces.map((item) => NonceUpdate._fromWire(item)),
    ),
  );
}

final class StateUpdate {
  final BlockHash blockHash;
  final Felt oldRoot;
  final Felt newRoot;
  final StateDiff stateDiff;
  const StateUpdate._({
    required this.blockHash,
    required this.oldRoot,
    required this.newRoot,
    required this.stateDiff,
  });
  factory StateUpdate._fromWire(native.WireStateUpdate value) => StateUpdate._(
    blockHash: BlockHash._fromWire(value.blockHash),
    oldRoot: Felt._fromWire(value.oldRoot),
    newRoot: Felt._fromWire(value.newRoot),
    stateDiff: StateDiff._fromWire(value.stateDiff),
  );
}

final class StorageEntry {
  final Felt key;
  final Felt value;
  const StorageEntry._({required this.key, required this.value});
  factory StorageEntry._fromWire(native.WireStorageEntry value) =>
      StorageEntry._(
        key: Felt._fromWire(value.key),
        value: Felt._fromWire(value.value),
      );
}

final class StorageProof {
  final List<MerkleProofNode> classesProof;
  final ContractsProof contractsProof;
  final List<List<MerkleProofNode>> contractsStorageProofs;
  final GlobalRoots globalRoots;
  const StorageProof._({
    required this.classesProof,
    required this.contractsProof,
    required this.contractsStorageProofs,
    required this.globalRoots,
  });
  factory StorageProof._fromWire(native.WireStorageProof value) =>
      StorageProof._(
        classesProof: List.unmodifiable(
          value.classesProof.map(MerkleProofNode._fromWire),
        ),
        contractsProof: ContractsProof._fromWire(value.contractsProof),
        contractsStorageProofs: List.unmodifiable(
          value.contractsStorageProofs.map(
            (item) => List.unmodifiable(item.map(MerkleProofNode._fromWire)),
          ),
        ),
        globalRoots: GlobalRoots._fromWire(value.globalRoots),
      );
}

final class StorageResult {
  final Felt value;
  final BigInt lastUpdateBlock;
  const StorageResult._({required this.value, required this.lastUpdateBlock});
  factory StorageResult._fromWire(native.WireStorageResult value) =>
      StorageResult._(
        value: Felt._fromWire(value.value),
        lastUpdateBlock: value.lastUpdateBlock,
      );
}

final class SyncStatus {
  final BlockHash startingBlockHash;
  final BigInt startingBlockNum;
  final BlockHash currentBlockHash;
  final BigInt currentBlockNum;
  final BlockHash highestBlockHash;
  final BigInt highestBlockNum;
  const SyncStatus._({
    required this.startingBlockHash,
    required this.startingBlockNum,
    required this.currentBlockHash,
    required this.currentBlockNum,
    required this.highestBlockHash,
    required this.highestBlockNum,
  });
  factory SyncStatus._fromWire(native.WireSyncStatus value) => SyncStatus._(
    startingBlockHash: BlockHash._fromWire(value.startingBlockHash),
    startingBlockNum: value.startingBlockNum,
    currentBlockHash: BlockHash._fromWire(value.currentBlockHash),
    currentBlockNum: value.currentBlockNum,
    highestBlockHash: BlockHash._fromWire(value.highestBlockHash),
    highestBlockNum: value.highestBlockNum,
  );
}

sealed class SyncStatusType {
  const SyncStatusType();
  factory SyncStatusType._fromWire(native.WireSyncStatusType value) =>
      switch (value.kind) {
        native.WireSyncStatusTypeKind.syncing => SyncStatusTypeSyncing._(
          value: SyncStatus._fromWire(value.syncing!),
        ),
        native.WireSyncStatusTypeKind.notSyncing =>
          const SyncStatusTypeNotSyncing(),
      };
}

final class SyncStatusTypeSyncing extends SyncStatusType {
  final SyncStatus value;
  const SyncStatusTypeSyncing._({required this.value});
}

final class SyncStatusTypeNotSyncing extends SyncStatusType {
  const SyncStatusTypeNotSyncing();
}

sealed class TraceBlockTransactionsResult {
  const TraceBlockTransactionsResult();
  factory TraceBlockTransactionsResult._fromWire(
    native.WireTraceBlockTransactionsResult value,
  ) => switch (value.kind) {
    native.WireTraceBlockTransactionsResultKind.traces =>
      TraceBlockTransactionsResultTraces._(
        value: List.unmodifiable(
          value.traces!.map((item) => TransactionTraceWithHash._fromWire(item)),
        ),
      ),
    native.WireTraceBlockTransactionsResultKind.tracesWithInitialReads =>
      TraceBlockTransactionsResultTracesWithInitialReads._(
        traces: List.unmodifiable(
          value.tracesWithInitialReads!.traces.map(
            (item) => TransactionTraceWithHash._fromWire(item),
          ),
        ),
        initialReads: InitialReads._fromWire(
          value.tracesWithInitialReads!.initialReads,
        ),
      ),
  };
}

final class TraceBlockTransactionsResultTraces
    extends TraceBlockTransactionsResult {
  final List<TransactionTraceWithHash> value;
  const TraceBlockTransactionsResultTraces._({required this.value});
}

final class TraceBlockTransactionsResultTracesWithInitialReads
    extends TraceBlockTransactionsResult {
  final List<TransactionTraceWithHash> traces;
  final InitialReads initialReads;
  const TraceBlockTransactionsResultTracesWithInitialReads._({
    required this.traces,
    required this.initialReads,
  });
}

sealed class Transaction {
  const Transaction();
  factory Transaction._fromWire(native.WireTransaction value) =>
      switch (value.kind) {
        native.WireTransactionKind.invoke => TransactionInvoke._(
          value: InvokeTransaction._fromWire(value.invoke!),
        ),
        native.WireTransactionKind.l1Handler => TransactionL1Handler._(
          value: L1HandlerTransaction._fromWire(value.l1Handler!),
        ),
        native.WireTransactionKind.declare => TransactionDeclare._(
          value: DeclareTransaction._fromWire(value.declare!),
        ),
        native.WireTransactionKind.deploy => TransactionDeploy._(
          value: DeployTransaction._fromWire(value.deploy!),
        ),
        native.WireTransactionKind.deployAccount => TransactionDeployAccount._(
          value: DeployAccountTransaction._fromWire(value.deployAccount!),
        ),
      };
}

final class TransactionInvoke extends Transaction {
  final InvokeTransaction value;
  const TransactionInvoke._({required this.value});
}

final class TransactionL1Handler extends Transaction {
  final L1HandlerTransaction value;
  const TransactionL1Handler._({required this.value});
}

final class TransactionDeclare extends Transaction {
  final DeclareTransaction value;
  const TransactionDeclare._({required this.value});
}

final class TransactionDeploy extends Transaction {
  final DeployTransaction value;
  const TransactionDeploy._({required this.value});
}

final class TransactionDeployAccount extends Transaction {
  final DeployAccountTransaction value;
  const TransactionDeployAccount._({required this.value});
}

sealed class TransactionContent {
  const TransactionContent();
  factory TransactionContent._fromWire(
    native.WireTransactionContent value,
  ) => switch (value.kind) {
    native.WireTransactionContentKind.invoke => TransactionContentInvoke._(
      value: InvokeTransactionContent._fromWire(value.invoke!),
    ),
    native.WireTransactionContentKind.l1Handler =>
      TransactionContentL1Handler._(
        value: L1HandlerTransactionContent._fromWire(value.l1Handler!),
      ),
    native.WireTransactionContentKind.declare => TransactionContentDeclare._(
      value: DeclareTransactionContent._fromWire(value.declare!),
    ),
    native.WireTransactionContentKind.deploy => TransactionContentDeploy._(
      value: DeployTransactionContent._fromWire(value.deploy!),
    ),
    native.WireTransactionContentKind.deployAccount =>
      TransactionContentDeployAccount._(
        value: DeployAccountTransactionContent._fromWire(value.deployAccount!),
      ),
  };
}

final class TransactionContentInvoke extends TransactionContent {
  final InvokeTransactionContent value;
  const TransactionContentInvoke._({required this.value});
}

final class TransactionContentL1Handler extends TransactionContent {
  final L1HandlerTransactionContent value;
  const TransactionContentL1Handler._({required this.value});
}

final class TransactionContentDeclare extends TransactionContent {
  final DeclareTransactionContent value;
  const TransactionContentDeclare._({required this.value});
}

final class TransactionContentDeploy extends TransactionContent {
  final DeployTransactionContent value;
  const TransactionContentDeploy._({required this.value});
}

final class TransactionContentDeployAccount extends TransactionContent {
  final DeployAccountTransactionContent value;
  const TransactionContentDeployAccount._({required this.value});
}

enum TransactionFinalityStatus {
  preConfirmed,
  acceptedOnL2,
  acceptedOnL1;

  static TransactionFinalityStatus _fromWire(
    native.WireTransactionFinalityStatus value,
  ) => values[value.index];
}

sealed class TransactionReceipt {
  const TransactionReceipt();
  factory TransactionReceipt._fromWire(
    native.WireTransactionReceipt value,
  ) => switch (value.kind) {
    native.WireTransactionReceiptKind.invoke => TransactionReceiptInvoke._(
      value: InvokeTransactionReceipt._fromWire(value.invoke!),
    ),
    native.WireTransactionReceiptKind.l1Handler =>
      TransactionReceiptL1Handler._(
        value: L1HandlerTransactionReceipt._fromWire(value.l1Handler!),
      ),
    native.WireTransactionReceiptKind.declare => TransactionReceiptDeclare._(
      value: DeclareTransactionReceipt._fromWire(value.declare!),
    ),
    native.WireTransactionReceiptKind.deploy => TransactionReceiptDeploy._(
      value: DeployTransactionReceipt._fromWire(value.deploy!),
    ),
    native.WireTransactionReceiptKind.deployAccount =>
      TransactionReceiptDeployAccount._(
        value: DeployAccountTransactionReceipt._fromWire(value.deployAccount!),
      ),
  };
}

final class TransactionReceiptInvoke extends TransactionReceipt {
  final InvokeTransactionReceipt value;
  const TransactionReceiptInvoke._({required this.value});
}

final class TransactionReceiptL1Handler extends TransactionReceipt {
  final L1HandlerTransactionReceipt value;
  const TransactionReceiptL1Handler._({required this.value});
}

final class TransactionReceiptDeclare extends TransactionReceipt {
  final DeclareTransactionReceipt value;
  const TransactionReceiptDeclare._({required this.value});
}

final class TransactionReceiptDeploy extends TransactionReceipt {
  final DeployTransactionReceipt value;
  const TransactionReceiptDeploy._({required this.value});
}

final class TransactionReceiptDeployAccount extends TransactionReceipt {
  final DeployAccountTransactionReceipt value;
  const TransactionReceiptDeployAccount._({required this.value});
}

final class TransactionReceiptWithBlockInfo {
  final TransactionReceipt receipt;
  final ReceiptBlock block;
  const TransactionReceiptWithBlockInfo._({
    required this.receipt,
    required this.block,
  });
  factory TransactionReceiptWithBlockInfo._fromWire(
    native.WireTransactionReceiptWithBlockInfo value,
  ) => TransactionReceiptWithBlockInfo._(
    receipt: TransactionReceipt._fromWire(value.receipt),
    block: ReceiptBlock._fromWire(value.block),
  );
}

sealed class TransactionStatus {
  const TransactionStatus();
  factory TransactionStatus._fromWire(native.WireTransactionStatus value) =>
      switch (value.kind) {
        native.WireTransactionStatusKind.received =>
          const TransactionStatusReceived(),
        native.WireTransactionStatusKind.candidate =>
          const TransactionStatusCandidate(),
        native.WireTransactionStatusKind.preConfirmed =>
          TransactionStatusPreConfirmed._(
            value: ExecutionResult._fromWire(value.preConfirmed!),
          ),
        native.WireTransactionStatusKind.acceptedOnL2 =>
          TransactionStatusAcceptedOnL2._(
            value: ExecutionResult._fromWire(value.acceptedOnL2!),
          ),
        native.WireTransactionStatusKind.acceptedOnL1 =>
          TransactionStatusAcceptedOnL1._(
            value: ExecutionResult._fromWire(value.acceptedOnL1!),
          ),
      };
}

final class TransactionStatusReceived extends TransactionStatus {
  const TransactionStatusReceived();
}

final class TransactionStatusCandidate extends TransactionStatus {
  const TransactionStatusCandidate();
}

final class TransactionStatusPreConfirmed extends TransactionStatus {
  final ExecutionResult value;
  const TransactionStatusPreConfirmed._({required this.value});
}

final class TransactionStatusAcceptedOnL2 extends TransactionStatus {
  final ExecutionResult value;
  const TransactionStatusAcceptedOnL2._({required this.value});
}

final class TransactionStatusAcceptedOnL1 extends TransactionStatus {
  final ExecutionResult value;
  const TransactionStatusAcceptedOnL1._({required this.value});
}

sealed class TransactionTrace {
  const TransactionTrace();
  factory TransactionTrace._fromWire(
    native.WireTransactionTrace value,
  ) => switch (value.kind) {
    native.WireTransactionTraceKind.invoke => TransactionTraceInvoke._(
      value: InvokeTransactionTrace._fromWire(value.invoke!),
    ),
    native.WireTransactionTraceKind.deployAccount =>
      TransactionTraceDeployAccount._(
        value: DeployAccountTransactionTrace._fromWire(value.deployAccount!),
      ),
    native.WireTransactionTraceKind.l1Handler => TransactionTraceL1Handler._(
      value: L1HandlerTransactionTrace._fromWire(value.l1Handler!),
    ),
    native.WireTransactionTraceKind.declare => TransactionTraceDeclare._(
      value: DeclareTransactionTrace._fromWire(value.declare!),
    ),
  };
}

final class TransactionTraceInvoke extends TransactionTrace {
  final InvokeTransactionTrace value;
  const TransactionTraceInvoke._({required this.value});
}

final class TransactionTraceDeployAccount extends TransactionTrace {
  final DeployAccountTransactionTrace value;
  const TransactionTraceDeployAccount._({required this.value});
}

final class TransactionTraceL1Handler extends TransactionTrace {
  final L1HandlerTransactionTrace value;
  const TransactionTraceL1Handler._({required this.value});
}

final class TransactionTraceDeclare extends TransactionTrace {
  final DeclareTransactionTrace value;
  const TransactionTraceDeclare._({required this.value});
}

final class TransactionTraceWithHash {
  final TransactionHash transactionHash;
  final TransactionTrace traceRoot;
  const TransactionTraceWithHash._({
    required this.transactionHash,
    required this.traceRoot,
  });
  factory TransactionTraceWithHash._fromWire(
    native.WireTransactionTraceWithHash value,
  ) => TransactionTraceWithHash._(
    transactionHash: TransactionHash._fromWire(value.transactionHash),
    traceRoot: TransactionTrace._fromWire(value.traceRoot),
  );
}

final class TransactionWithReceipt {
  final TransactionContent transaction;
  final TransactionReceipt receipt;
  const TransactionWithReceipt._({
    required this.transaction,
    required this.receipt,
  });
  factory TransactionWithReceipt._fromWire(
    native.WireTransactionWithReceipt value,
  ) => TransactionWithReceipt._(
    transaction: TransactionContent._fromWire(value.transaction),
    receipt: TransactionReceipt._fromWire(value.receipt),
  );
}

final class MerkleProofNode {
  final Felt hash;
  final MerkleNode node;
  MerkleProofNode._fromWire(native.WireMerkleProofNode item)
    : hash = Felt._fromWire(item.hash),
      node = MerkleNode._fromWire(item.node);
}
