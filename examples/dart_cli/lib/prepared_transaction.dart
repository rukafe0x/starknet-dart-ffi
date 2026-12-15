import 'dart:convert';

import 'package:starknet/starknet.dart';

/// Parses a local fixture and converts it to the public typed SDK models.
/// This example accepts the fields of a prepared Starknet v3 transaction.
final class PreparedTransaction {
  final Map<String, Object?> _fields;
  PreparedTransaction.parse(String text) : _fields = _record(jsonDecode(text)) {
    if (_fields['version'] != '0x3') {
      throw const FormatException(
        'Expected a submission-eligible v3 transaction',
      );
    }
  }

  static bool isLocalEndpoint(Uri uri) =>
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      const {'127.0.0.1', '::1', 'localhost', '10.0.2.2'}.contains(uri.host);

  BroadcastedInvokeTransactionV3 invoke() {
    if (_fields['type'] != 'INVOKE') {
      throw const FormatException('Expected a prepared invoke transaction');
    }
    return BroadcastedInvokeTransactionV3(
      common: _common(),
      senderAddress: ContractAddress.fromHex(_text(_fields['sender_address'])),
      calldata: Calldata(_felts(_fields['calldata'])),
      accountDeploymentData: _felts(_fields['account_deployment_data']),
      proofFacts: _fields.containsKey('proof_facts')
          ? _felts(_fields['proof_facts'])
          : null,
      proof: _fields.containsKey('proof') ? _text(_fields['proof']) : null,
    );
  }

  BroadcastedDeclareTransactionV3 declare() {
    if (_fields['type'] != 'DECLARE') {
      throw const FormatException('Expected a prepared declare transaction');
    }
    final source = _record(_fields['contract_class']);
    final points = _record(source['entry_points_by_type']);
    return BroadcastedDeclareTransactionV3(
      common: _common(),
      senderAddress: ContractAddress.fromHex(_text(_fields['sender_address'])),
      compiledClassHash: ClassHash.fromHex(
        _text(_fields['compiled_class_hash']),
      ),
      accountDeploymentData: _felts(_fields['account_deployment_data']),
      contractClass: SierraClassForSubmission(
        sierraProgram: _felts(source['sierra_program']),
        contractClassVersion: _text(source['contract_class_version']),
        entryPointsByType: EntryPointsByType(
          constructor: _entries(points['CONSTRUCTOR']),
          external: _entries(points['EXTERNAL']),
          l1Handler: _entries(points['L1_HANDLER']),
        ),
        abi: source.containsKey('abi') ? _text(source['abi']) : null,
      ),
    );
  }

  BroadcastedDeployAccountTransactionV3 deployAccount() {
    if (_fields['type'] != 'DEPLOY_ACCOUNT') {
      throw const FormatException(
        'Expected a prepared deploy-account transaction',
      );
    }
    return BroadcastedDeployAccountTransactionV3(
      common: _common(),
      classHash: ClassHash.fromHex(_text(_fields['class_hash'])),
      contractAddressSalt: Felt.fromHex(
        _text(_fields['contract_address_salt']),
      ),
      constructorCalldata: Calldata(_felts(_fields['constructor_calldata'])),
    );
  }

  Future<TransactionHash> submit(RpcProvider provider) async {
    switch (_fields['type']) {
      case 'INVOKE':
        return (await provider.addInvokeTransaction(invoke())).transactionHash;
      case 'DECLARE':
        return (await provider.addDeclareTransaction(declare()))
            .transactionHash;
      case 'DEPLOY_ACCOUNT':
        return (await provider.addDeployAccountTransaction(deployAccount()))
            .transactionHash;
      default:
        throw const FormatException(
          'Expected invoke, declare or deploy account',
        );
    }
  }

  V3TransactionFields _common() {
    final bounds = _record(_fields['resource_bounds']);
    return V3TransactionFields(
      signature: TransactionSignature(_felts(_fields['signature'])),
      nonce: Nonce.fromHex(_text(_fields['nonce'])),
      resourceBounds: ResourceBoundsMapping(
        l1Gas: _bounds(bounds['l1_gas']),
        l1DataGas: _bounds(bounds['l1_data_gas']),
        l2Gas: _bounds(bounds['l2_gas']),
      ),
      tip: _hex(_fields['tip']),
      paymasterData: _felts(_fields['paymaster_data']),
      nonceDataAvailabilityMode: _mode(_fields['nonce_data_availability_mode']),
      feeDataAvailabilityMode: _mode(_fields['fee_data_availability_mode']),
    );
  }

  static ResourceBounds _bounds(Object? value) {
    final entry = _record(value);
    return ResourceBounds(
      maxAmount: _hex(entry['max_amount']),
      maxPricePerUnit: _hex(entry['max_price_per_unit']),
    );
  }

  static Iterable<SierraEntryPoint> _entries(Object? value) => _list(value).map(
    (item) {
      final entry = _record(item);
      final index = switch (entry['function_idx']) {
        final int n => BigInt.from(n),
        // A local prepared fixture can use decimal text for a full-width index.
        final String n => BigInt.parse(n, radix: 10),
        _ => throw const FormatException('Invalid function index'),
      };
      return SierraEntryPoint(
        selector: EntryPointSelector.fromHex(_text(entry['selector'])),
        functionIdx: index,
      );
    },
  );

  static DataAvailabilityMode _mode(Object? value) => switch (value) {
    'L1' => DataAvailabilityMode.l1,
    'L2' => DataAvailabilityMode.l2,
    _ => throw const FormatException('Invalid data availability mode'),
  };

  static Iterable<Felt> _felts(Object? value) =>
      _list(value).map((felt) => Felt.fromHex(_text(felt)));

  static BigInt _hex(Object? value) {
    final text = _text(value);
    if (!RegExp(r'^0x[0-9a-fA-F]+$').hasMatch(text)) {
      throw const FormatException('Expected unsigned hexadecimal text');
    }
    return BigInt.parse(text.substring(2), radix: 16);
  }

  static Map<String, Object?> _record(Object? value) => switch (value) {
    final Map<String, Object?> record => record,
    _ => throw const FormatException('Expected a prepared transaction object'),
  };

  static List<Object?> _list(Object? value) => switch (value) {
    final List<Object?> list => list,
    _ => throw const FormatException('Expected a prepared transaction array'),
  };

  static String _text(Object? value) => switch (value) {
    final String text => text,
    _ => throw const FormatException('Expected a prepared transaction string'),
  };
}
