part of '../starknet.dart';

sealed class BroadcastTransactionV3 {
  TransactionVersion get version;
  V3TransactionFields get common;
}

/// Query versions are confined to estimation, simulation and offline hashing.
final class EstimatableTransactionV3 {
  final BroadcastTransactionV3 transaction;
  final bool query;
  const EstimatableTransactionV3(this.transaction, {this.query = true});
  TransactionVersion get version => query
      ? TransactionVersion.fromBigInt((BigInt.one << 128) + BigInt.from(3))
      : transaction.version;
  native.WireEstimationInput _wire() => switch (transaction) {
    BroadcastedInvokeTransactionV3 tx => native.WireEstimationInput(
      invoke: tx._wire(),
      query: query,
    ),
    BroadcastedDeclareTransactionV3 tx => native.WireEstimationInput(
      declare: tx._wire(),
      query: query,
    ),
    BroadcastedDeployAccountTransactionV3 tx => native.WireEstimationInput(
      deploy: tx._wire(),
      query: query,
    ),
  };
}

enum EstimateFeeFlag { skipValidate }

enum SimulationFlag { skipValidate, skipFeeCharge, returnInitialReads }

final class MessageFromL1 {
  final BigInt fromAddress;
  final ContractAddress toAddress;
  final EntryPointSelector selector;
  final Calldata payload;
  MessageFromL1({
    required BigInt fromAddress,
    required this.toAddress,
    required this.selector,
    required this.payload,
  }) : fromAddress = _checkedUnsigned(fromAddress, 160, 'fromAddress');
}

base class FeeEstimate {
  final BigInt l1GasConsumed,
      l1GasPrice,
      l2GasConsumed,
      l2GasPrice,
      l1DataGasConsumed,
      l1DataGasPrice,
      overallFee;
  final PriceUnit unit;
  FeeEstimate._(native.WireFee fee, [this.unit = PriceUnit.fri])
    : l1GasConsumed = fee.l1Gas,
      l2GasConsumed = fee.l2Gas,
      l1DataGasConsumed = fee.l1DataGas,
      l1GasPrice = _unsignedBytes(fee.l1Price),
      l2GasPrice = _unsignedBytes(fee.l2Price),
      l1DataGasPrice = _unsignedBytes(fee.l1DataPrice),
      overallFee = _unsignedBytes(fee.overall);
}

final class MessageFeeEstimate extends FeeEstimate {
  MessageFeeEstimate._(native.WireFee fee) : super._(fee, PriceUnit.wei);
}

final class SimulatedTransaction {
  final TransactionTrace trace;
  final FeeEstimate fee;
  SimulatedTransaction._(native.WireSimulationItem item)
    : trace = TransactionTrace._fromWire(item.trace),
      fee = FeeEstimate._(item.fee);
}

final class SimulationResult {
  final List<SimulatedTransaction> transactions;
  final InitialReads? initialReads;
  SimulationResult._(native.WireSimulation result)
    : transactions = List.unmodifiable(
        result.transactions.map(SimulatedTransaction._),
      ),
      initialReads = result.initialReads == null
          ? null
          : InitialReads._fromWire(result.initialReads!);
}

List<native.WireEstimationInput> _inputs(List<EstimatableTransactionV3> txs) {
  var remaining = 16 * 1024 * 1024;
  for (final item in txs) {
    remaining -= switch (item.transaction) {
      BroadcastedInvokeTransactionV3 tx => tx._inputBytes,
      BroadcastedDeclareTransactionV3 tx => tx._inputBytes,
      BroadcastedDeployAccountTransactionV3 tx => tx._inputBytes,
    };
    if (remaining < 0) {
      throw const StarknetException(FailureKind.overflow, 'estimate');
    }
  }
  return txs.map((t) => t._wire()).toList();
}

extension FeeProvider on RpcProvider {
  Future<List<FeeEstimate>> estimateFee({
    required List<EstimatableTransactionV3> transactions,
    required BlockId blockId,
    Set<EstimateFeeFlag> flags = const {},
  }) => _read('estimateFee', () async {
    final request = _inputs(transactions);
    final response = await _native.estimateFee(
      transactions: request,
      blockId: blockId._wire(),
      skipValidate: flags.contains(EstimateFeeFlag.skipValidate),
    );
    if (response.length != request.length) {
      throw const StarknetException(FailureKind.protocol, 'estimateFee');
    }
    return List.unmodifiable(response.map(FeeEstimate._));
  });
  Future<MessageFeeEstimate> estimateMessageFee({
    required MessageFromL1 message,
    required BlockId blockId,
  }) => _read(
    'estimateMessageFee',
    () async => MessageFeeEstimate._(
      await _native.estimateMessageFee(
        from: _fixedBytes(message.fromAddress, 20),
        message: native.WireFunctionCall(
          address: message.toAddress.bytes,
          selector: message.selector.bytes,
          calldata: message.payload.values.map((f) => f.bytes).toList(),
        ),
        blockId: blockId._wire(),
      ),
    ),
  );
  Future<SimulationResult> simulateTransactions({
    required List<EstimatableTransactionV3> transactions,
    required BlockId blockId,
    Set<SimulationFlag> flags = const {},
  }) => _read('simulateTransactions', () async {
    final request = _inputs(transactions);
    final initial = flags.contains(SimulationFlag.returnInitialReads);
    final response = await _native.simulateTransactions(
      transactions: request,
      blockId: blockId._wire(),
      skipValidate: flags.contains(SimulationFlag.skipValidate),
      skipFeeCharge: flags.contains(SimulationFlag.skipFeeCharge),
      returnInitialReads: initial,
    );
    if (response.transactions.length != request.length ||
        initial != (response.initialReads != null)) {
      throw const StarknetException(
        FailureKind.protocol,
        'simulateTransactions',
      );
    }
    return SimulationResult._(response);
  });
}
