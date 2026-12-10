import 'dart:convert';
import 'dart:io';

import 'package:starknet/starknet.dart';
import 'package:starknet_cli_example/prepared_transaction.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

BigInt u256(List<Felt> value) {
  check(value.length == 2, 'Expected a two-limb ERC20 result');
  return value[0].toBigInt() + (value[1].toBigInt() << 128);
}

Future<void> main(List<String> args) async {
  if (args.length < 2 || args.length > 3) {
    throw ArgumentError('Expected an RPC URL, manifest and optional invoke');
  }
  final endpoint = Uri.parse(args[0]);
  check(
    RegExp(r'^http://127\.0\.0\.1:\d+/rpc$').hasMatch(endpoint.toString()),
    'Expected a loopback RPC URL',
  );
  final manifest =
      jsonDecode(await File(args[1]).readAsString()) as Map<String, dynamic>;
  final contracts = manifest['contracts'] as Map<String, dynamic>;
  final provider = await RpcProvider.open(
    RpcProviderOptions(
      url: endpoint,
      allowLocalHttp: true,
      verifyRpcVersion: true,
    ),
  );
  try {
    Future<List<Felt>> call(
      String contract,
      String entryPoint, [
      List<Felt> calldata = const [],
    ]) {
      final fixture = contracts[contract] as Map<String, dynamic>;
      final selectors = fixture['selectors'] as Map<String, dynamic>;
      return provider.call(
        blockId: BlockId.latest,
        request: FunctionCall(
          contractAddress: ContractAddress.fromHex(
            fixture['address'] as String,
          ),
          entryPointSelector: EntryPointSelector.fromHex(
            selectors[entryPoint] as String,
          ),
          calldata: calldata,
        ),
      );
    }

    for (final name in ['counter', 'hello', 'myToken', 'l2Receiver']) {
      final fixture = contracts[name] as Map<String, dynamic>;
      final observed = await provider.getClassHashAt(
        blockId: BlockId.latest,
        contractAddress: ContractAddress.fromHex(fixture['address'] as String),
      );
      check(
        observed == ClassHash.fromHex(fixture['classHash'] as String),
        '$name class hash mismatch',
      );
    }

    Future<BigInt> counter() async =>
        (await call('counter', 'get_current_count')).single.toBigInt();

    check(await counter() == BigInt.one, 'Counter should start at 1');
    check(
      (await call('hello', 'get_name')).single ==
          Felt.fromHex('0x49276d2068657265'),
      'Unexpected hello name',
    );
    check(
      (await call('hello', 'sum', [
            Felt.fromHex('0x2'),
            Felt.fromHex('0x3'),
          ])).single ==
          Felt.fromHex('0x5'),
      'Unexpected hello sum',
    );
    final supply = BigInt.from(10).pow(27);
    check(
      u256(await call('myToken', 'total_supply')) == supply,
      'Unexpected MyToken total supply',
    );
    check(
      u256(
            await call('myToken', 'balance_of', [
              Felt.fromHex(manifest['owner'] as String),
            ]),
          ) ==
          supply,
      'Unexpected MyToken owner balance',
    );
    check(
      (await call('l2Receiver', 'get_count')).single.toBigInt() == BigInt.zero,
      'L2 receiver should start at 0',
    );
    stdout.writeln('Restored all four contract classes and seeded values');

    if (args.length == 3) {
      final tx = PreparedTransaction.parse(await File(args[2]).readAsString());
      final submitted = await provider.addInvokeTransaction(tx.invoke());
      final result = await provider.getTransactionReceipt(
        transactionHash: submitted.transactionHash,
      );
      final receipt = result.receipt;
      check(
        result.block is ReceiptBlockBlock &&
            receipt is TransactionReceiptInvoke &&
            receipt.value.transactionHash == submitted.transactionHash &&
            receipt.value.finalityStatus ==
                TransactionFinalityStatus.acceptedOnL2 &&
            receipt.value.executionResult is ExecutionResultSucceeded,
        'Counter increment should have a successful mined invoke receipt',
      );
      check(
        await counter() == BigInt.two,
        'Counter should reach 2 after increment',
      );
      stdout.writeln(
        'Submitted Counter increment through Dart and verified 1 → 2',
      );
    }
  } finally {
    await provider.dispose();
  }
}
