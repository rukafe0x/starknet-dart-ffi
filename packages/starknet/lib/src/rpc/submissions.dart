part of '../../starknet.dart';

final _submissionV3 = TransactionVersion.fromBigInt(BigInt.from(3));

BigInt _checkedUnsigned(BigInt value, int bits, String name) {
  if (value.isNegative || value.bitLength > bits) {
    throw RangeError('$name must fit in $bits unsigned bits');
  }
  return value;
}

Uint8List _packFelts(List<Felt> values) {
  final bytes = Uint8List(values.length * 32);
  for (var i = 0; i < values.length; i++) {
    final felt = values[i].bytes;
    if (felt.length != 32) throw const FormatException('Invalid felt width');
    bytes.setRange(i * 32, (i + 1) * 32, felt);
  }
  return bytes;
}

/// Ordered account-specific signature fields supplied by the caller.
final class TransactionSignature {
  final List<Felt> values;
  TransactionSignature(Iterable<Felt> values)
    : values = List.unmodifiable(values);
}

/// Required fields shared by all three v3 submission request types.
final class V3TransactionFields {
  final TransactionSignature signature;
  final Nonce nonce;
  final ResourceBoundsMapping resourceBounds;
  final BigInt tip;
  final List<Felt> paymasterData;
  final DataAvailabilityMode nonceDataAvailabilityMode;
  final DataAvailabilityMode feeDataAvailabilityMode;

  V3TransactionFields({
    required this.signature,
    required this.nonce,
    required this.resourceBounds,
    required BigInt tip,
    required Iterable<Felt> paymasterData,
    required this.nonceDataAvailabilityMode,
    required this.feeDataAvailabilityMode,
  }) : tip = _checkedUnsigned(tip, 64, 'tip'),
       paymasterData = List.unmodifiable(paymasterData);

  int get _inputBytes =>
      (signature.values.length + paymasterData.length + 8) * 32;

  native.WireV3Fields _wire() {
    native.WireResourceBounds bounds(ResourceBounds value) =>
        native.WireResourceBounds(
          maxAmount: value.maxAmount,
          maxPricePerUnit: _fixedBytes(value.maxPricePerUnit, 16),
        );
    return native.WireV3Fields(
      signature: _packFelts(signature.values),
      nonce: nonce.bytes,
      resourceBounds: native.WireResourceBoundsMapping(
        l1Gas: bounds(resourceBounds.l1Gas),
        l1DataGas: bounds(resourceBounds.l1DataGas),
        l2Gas: bounds(resourceBounds.l2Gas),
      ),
      tip: tip,
      paymasterData: _packFelts(paymasterData),
      nonceDataAvailabilityMode: native.WireDataAvailabilityMode.values.byName(
        nonceDataAvailabilityMode.name,
      ),
      feeDataAvailabilityMode: native.WireDataAvailabilityMode.values.byName(
        feeDataAvailabilityMode.name,
      ),
    );
  }
}

/// An externally prepared, signed v3 invoke transaction.
final class BroadcastedInvokeTransactionV3 implements BroadcastTransactionV3 {
  @override
  TransactionVersion get version => _submissionV3;
  @override
  final V3TransactionFields common;
  final ContractAddress senderAddress;
  final Calldata calldata;
  final List<Felt> accountDeploymentData;
  final List<Felt>? proofFacts;
  final String? proof;

  BroadcastedInvokeTransactionV3({
    required this.common,
    required this.senderAddress,
    required this.calldata,
    required Iterable<Felt> accountDeploymentData,
    Iterable<Felt>? proofFacts,
    this.proof,
  }) : accountDeploymentData = List.unmodifiable(accountDeploymentData),
       proofFacts = proofFacts == null ? null : List.unmodifiable(proofFacts);

  int get _inputBytes =>
      common._inputBytes +
      (calldata.values.length +
              accountDeploymentData.length +
              (proofFacts?.length ?? 0) +
              1) *
          32 +
      (proof?.length ?? 0);

  native.WireInvokeV3 _wire() => native.WireInvokeV3(
    common: common._wire(),
    senderAddress: senderAddress.bytes,
    calldata: _packFelts(calldata.values),
    accountDeploymentData: _packFelts(accountDeploymentData),
    proofFacts: switch (proofFacts) {
      final values? => _packFelts(values),
      null => null,
    },
    proof: proof,
  );
}

/// An externally prepared, signed v3 account deployment.
final class BroadcastedDeployAccountTransactionV3
    implements BroadcastTransactionV3 {
  @override
  TransactionVersion get version => _submissionV3;
  @override
  final V3TransactionFields common;
  final ClassHash classHash;
  final Felt contractAddressSalt;
  final Calldata constructorCalldata;

  const BroadcastedDeployAccountTransactionV3({
    required this.common,
    required this.classHash,
    required this.contractAddressSalt,
    required this.constructorCalldata,
  });

  int get _inputBytes =>
      common._inputBytes + (constructorCalldata.values.length + 2) * 32;

  native.WireDeployAccountV3 _wire() => native.WireDeployAccountV3(
    common: common._wire(),
    classHash: classHash.bytes,
    contractAddressSalt: contractAddressSalt.bytes,
    constructorCalldata: _packFelts(constructorCalldata.values),
  );
}

/// The Sierra class supplied as part of a v3 declaration.
final class SierraClassForSubmission {
  final List<Felt> sierraProgram;
  final String contractClassVersion;
  final EntryPointsByType entryPointsByType;

  /// When null, the ABI is omitted. When present, its text is preserved.
  final String? abi;

  SierraClassForSubmission({
    required Iterable<Felt> sierraProgram,
    required this.contractClassVersion,
    required this.entryPointsByType,
    this.abi,
  }) : sierraProgram = List.unmodifiable(sierraProgram);

  /// Flattens a compiler artifact using the canonical Cairo ABI encoding.
  static Future<SierraClassForSubmission> fromArtifact(String artifact) async {
    await StarknetSdk.initialize();
    final wire = await _call(
      'flattenSierra',
      () => native.flattenSierra(input: utf8.encode(artifact)),
    );
    return SierraClassForSubmission.fromRead(
      FlattenedSierraClass._fromWire(wire),
    );
  }

  SierraClassForSubmission.fromRead(FlattenedSierraClass value)
    : sierraProgram = value.sierraProgram,
      contractClassVersion = value.contractClassVersion,
      entryPointsByType = value.entryPointsByType,
      abi = value.abi;

  int get _inputBytes =>
      sierraProgram.length * 32 +
      (entryPointsByType.constructor.length +
              entryPointsByType.external.length +
              entryPointsByType.l1Handler.length) *
          40 +
      contractClassVersion.length +
      (abi?.length ?? 0);

  native.WireSierraClassForSubmission _wire() {
    List<native.WireSierraEntryPoint> entries(List<SierraEntryPoint> values) =>
        [
          for (final value in values)
            native.WireSierraEntryPoint(
              selector: value.selector.bytes,
              functionIdx: value.functionIdx,
            ),
        ];
    return native.WireSierraClassForSubmission(
      sierraProgram: _packFelts(sierraProgram),
      contractClassVersion: contractClassVersion,
      entryPointsByType: native.WireEntryPointsByType(
        constructor: entries(entryPointsByType.constructor),
        external_: entries(entryPointsByType.external),
        l1Handler: entries(entryPointsByType.l1Handler),
      ),
      abi: abi,
    );
  }
}

/// An externally prepared, signed v3 Sierra class declaration.
final class BroadcastedDeclareTransactionV3 implements BroadcastTransactionV3 {
  @override
  TransactionVersion get version => _submissionV3;
  @override
  final V3TransactionFields common;
  final ContractAddress senderAddress;
  final ClassHash compiledClassHash;
  final List<Felt> accountDeploymentData;
  final SierraClassForSubmission contractClass;

  BroadcastedDeclareTransactionV3({
    required this.common,
    required this.senderAddress,
    required this.compiledClassHash,
    required Iterable<Felt> accountDeploymentData,
    required this.contractClass,
  }) : accountDeploymentData = List.unmodifiable(accountDeploymentData);

  int get _inputBytes =>
      common._inputBytes +
      (accountDeploymentData.length + 2) * 32 +
      contractClass._inputBytes;

  native.WireDeclareV3 _wire() => native.WireDeclareV3(
    common: common._wire(),
    senderAddress: senderAddress.bytes,
    compiledClassHash: compiledClassHash.bytes,
    accountDeploymentData: _packFelts(accountDeploymentData),
    contractClass: contractClass._wire(),
  );
}

/// The node's submission acknowledgement. Query status for execution outcome.
final class InvokeTransactionResult {
  final TransactionHash transactionHash;
  const InvokeTransactionResult._(this.transactionHash);
}

/// The node's acknowledgement of a class declaration.
final class DeclareTransactionResult {
  final TransactionHash transactionHash;
  final ClassHash classHash;
  const DeclareTransactionResult._(this.transactionHash, this.classHash);
}

/// The node's acknowledgement of an account deployment.
final class DeployAccountTransactionResult {
  final TransactionHash transactionHash;
  final ContractAddress contractAddress;
  const DeployAccountTransactionResult._(
    this.transactionHash,
    this.contractAddress,
  );
}

/// The disposition of a failed submission attempt.
enum SubmissionOutcome { notSent, rejected, unknown }

/// A correlated rejection defined by the protocol.
enum SubmissionRejection {
  invalidRequest,
  methodNotFound,
  invalidParameters,
  classHashNotFound,
  classAlreadyDeclared,
  invalidNonce,
  insufficientValidationResources,
  insufficientBalance,
  validationFailure,
  compilationFailed,
  classTooLarge,
  nonAccount,
  duplicateTransaction,
  compiledClassHashMismatch,
  unsupportedTransactionVersion,
  unsupportedClassVersion,
  replacementUnderpriced,
  feeBelowMinimum,
  invalidProof;

  static SubmissionRejection? _fromCode(int? code) => switch (code) {
    -32700 || -32600 => invalidRequest,
    -32601 => methodNotFound,
    -32602 => invalidParameters,
    28 => classHashNotFound,
    51 => classAlreadyDeclared,
    52 => invalidNonce,
    53 => insufficientValidationResources,
    54 => insufficientBalance,
    55 => validationFailure,
    56 => compilationFailed,
    57 => classTooLarge,
    58 => nonAccount,
    59 => duplicateTransaction,
    60 => compiledClassHashMismatch,
    61 => unsupportedTransactionVersion,
    62 => unsupportedClassVersion,
    64 => replacementUnderpriced,
    65 => feeBelowMinimum,
    69 => invalidProof,
    _ => null,
  };
}

/// An exact JSON number in a node's diagnostic data.
final class SubmissionRpcNumber {
  final String text;
  const SubmissionRpcNumber._(this.text);
}

/// Bounded diagnostics from a correlated RPC error. Treat the content as untrusted.
final class SubmissionRpcDetails {
  final String message;

  /// JSON null, a bool, a string, [SubmissionRpcNumber], or immutable nested
  /// lists and maps of those values.
  final Object? data;
  final bool hasData;
  final bool redacted;

  const SubmissionRpcDetails._(
    this.message,
    this.data,
    this.hasData,
    this.redacted,
  );
}

SubmissionRpcDetails? _submissionDetails(native.WireRpcDetails? wire) {
  if (wire == null) return null;
  final nodes = wire.data;
  var index = 0;
  Object? value() {
    final node = nodes![index++];
    return switch (node.kind) {
      native.WireRpcDataKind.nullValue => null,
      native.WireRpcDataKind.boolean => node.text == 'true',
      native.WireRpcDataKind.number => SubmissionRpcNumber._(node.text!),
      native.WireRpcDataKind.stringValue => node.text!,
      native.WireRpcDataKind.arrayValue => List<Object?>.unmodifiable(
        List<Object?>.generate(node.children, (_) => value()),
      ),
      native.WireRpcDataKind.objectValue => Map<String, Object?>.unmodifiable({
        for (var i = 0; i < node.children; i++) nodes[index].key!: value(),
      }),
    };
  }

  return SubmissionRpcDetails._(
    wire.message,
    nodes == null ? null : value(),
    nodes != null,
    wire.redacted,
  );
}
