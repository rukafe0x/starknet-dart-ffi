import 'dart:convert';

import 'package:starknet/starknet.dart';
import 'package:starknet_cli_example/prepared_transaction.dart';

import '../../test/support/rpc_fixture.dart';
import '../../test/support/write_fixture.dart';

Future<void> main() async {
  final fixture = await RpcFixture.start(prepareWrites);
  try {
    final provider = await fixture.open();
    try {
      PreparedTransaction vector(String name) => PreparedTransaction.parse(
        jsonEncode((fixture.data[name] as Json)['valid']),
      );
      Future<void> report(TransactionHash hash) async {
        final response = await provider.getTransactionReceipt(
          transactionHash: hash,
        );
        print('Transaction $hash receipt: ${response.receipt.runtimeType}');
      }

      final invoke = await provider.addInvokeTransaction(
        vector('invoke').invoke(),
      );
      await report(invoke.transactionHash);
      print('Counter: ${await fixture.count(provider, BlockId.latest)}');
      final declare = await provider.addDeclareTransaction(
        vector('declare').declare(),
      );
      await report(declare.transactionHash);
      print('Declared class: ${declare.classHash}');
      final deploy = await provider.addDeployAccountTransaction(
        vector('deploy').deployAccount(),
      );
      await report(deploy.transactionHash);
      print('Deployed account: ${deploy.contractAddress}');
    } finally {
      await provider.dispose();
    }
  } finally {
    await fixture.dispose();
  }
}
