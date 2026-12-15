@Tags(['integration', 'write'])
library;

import 'dart:convert';

import 'package:starknet/starknet.dart';
import 'package:starknet_cli_example/prepared_transaction.dart';
import 'package:test/test.dart';

import '../support/rpc_fixture.dart';
import '../support/write_fixture.dart';

void main() {
  late RpcFixture fixture;
  late RpcProvider provider;

  setUpAll(() async {
    fixture = await RpcFixture.start(prepareWrites, writes: true);
    addTearDown(fixture.dispose);
    provider = await fixture.open();
    addTearDown(provider.dispose);
  });

  PreparedTransaction input(Json entry, String kind) =>
      PreparedTransaction.parse(jsonEncode(entry[kind]));

  Matcher rejected(int code) => throwsA(
    isA<StarknetException>()
        .having(
          (error) => error.submissionOutcome,
          'outcome',
          SubmissionOutcome.rejected,
        )
        .having((error) => error.rpcCode, 'RPC code', code),
  );

  Future<TransactionReceipt> mined(TransactionHash hash) async {
    final result = await provider.getTransactionReceipt(transactionHash: hash);
    expect(result.block, isA<ReceiptBlockBlock>());
    return result.receipt;
  }

  test('addInvokeTransaction', () async {
    final entry = fixture.data['invoke'] as Json;
    expect(await fixture.count(provider, BlockId.latest), BigInt.one);
    await expectLater(
      provider.addInvokeTransaction(input(entry, 'invalid').invoke()),
      rejected(55),
    );
    expect(await fixture.count(provider, BlockId.latest), BigInt.one);

    final result = await provider.addInvokeTransaction(
      input(entry, 'valid').invoke(),
    );
    expect(
      result.transactionHash,
      TransactionHash.fromHex(entry['hash'] as String),
    );
    final receipt = await mined(result.transactionHash);
    expect(receipt, isA<TransactionReceiptInvoke>());
    final value = (receipt as TransactionReceiptInvoke).value;
    expect(value.transactionHash, result.transactionHash);
    expect(value.finalityStatus, TransactionFinalityStatus.acceptedOnL2);
    expect(value.executionResult, isA<ExecutionResultSucceeded>());
    expect(await fixture.count(provider, BlockId.latest), BigInt.two);
  });

  test('addDeclareTransaction', () async {
    final entry = fixture.data['declare'] as Json;
    await expectLater(
      provider.addDeclareTransaction(input(entry, 'invalid').declare()),
      rejected(60),
    );

    final result = await provider.addDeclareTransaction(
      input(entry, 'valid').declare(),
    );
    expect(
      result.transactionHash,
      TransactionHash.fromHex(entry['hash'] as String),
    );
    expect(result.classHash, ClassHash.fromHex(entry['classHash'] as String));
    final receipt = await mined(result.transactionHash);
    expect(receipt, isA<TransactionReceiptDeclare>());
    final value = (receipt as TransactionReceiptDeclare).value;
    expect(value.transactionHash, result.transactionHash);
    expect(value.finalityStatus, TransactionFinalityStatus.acceptedOnL2);
    expect(value.executionResult, isA<ExecutionResultSucceeded>());
    final contract = await provider.getClass(
      blockId: BlockId.latest,
      classHash: result.classHash,
    );
    expect(contract, isA<ContractClassSierra>());
    expect((contract as ContractClassSierra).value.sierraProgram, isNotEmpty);
  });

  test('addDeployAccountTransaction', () async {
    final entry = fixture.data['deploy'] as Json;
    await expectLater(
      provider.addDeployAccountTransaction(
        input(entry, 'invalid').deployAccount(),
      ),
      rejected(54),
    );

    final result = await provider.addDeployAccountTransaction(
      input(entry, 'valid').deployAccount(),
    );
    expect(
      result.transactionHash,
      TransactionHash.fromHex(entry['hash'] as String),
    );
    expect(
      result.contractAddress,
      ContractAddress.fromHex(entry['address'] as String),
    );
    final receipt = await mined(result.transactionHash);
    expect(receipt, isA<TransactionReceiptDeployAccount>());
    final value = (receipt as TransactionReceiptDeployAccount).value;
    expect(value.transactionHash, result.transactionHash);
    expect(value.contractAddress, result.contractAddress);
    expect(value.finalityStatus, TransactionFinalityStatus.acceptedOnL2);
    expect(value.executionResult, isA<ExecutionResultSucceeded>());
    expect(
      await provider.getClassHashAt(
        blockId: BlockId.latest,
        contractAddress: result.contractAddress,
      ),
      ClassHash.fromHex(entry['accountClass'] as String),
    );
  });
}
