@Tags(['integration', 'read'])
library;

import 'package:starknet/starknet.dart';
import 'package:test/test.dart';

import '../support/read_fixture.dart';
import '../support/rpc_fixture.dart';

void main() {
  late RpcFixture fixture;
  late RpcProvider provider;
  late BlockId baseline;
  late BlockHash incrementBlockHash;
  late BlockId incrementBlock;
  late TransactionHash incrementHash;
  late Json head;
  late ClassHash counterClass;
  late StorageKey countSlot;

  setUpAll(() async {
    fixture = await RpcFixture.start(prepareReads);
    addTearDown(fixture.dispose);
    baseline = BlockId.hash(
      BlockHash.fromHex(fixture.data['baseline'] as String),
    );
    final increment = fixture.data['increment'] as Json;
    incrementBlockHash = BlockHash.fromHex(increment['block'] as String);
    incrementBlock = BlockId.hash(incrementBlockHash);
    incrementHash = TransactionHash.fromHex(increment['hash'] as String);
    head = fixture.data['head'] as Json;
    counterClass = ClassHash.fromHex(fixture.counter['classHash'] as String);
    countSlot = StorageKey.fromHex(fixture.counter['storageKey'] as String);
    provider = await fixture.open();
    addTearDown(provider.dispose);
  });

  void expectIncrement(Transaction transaction) {
    expect(transaction, isA<TransactionInvoke>());
    final invoke = (transaction as TransactionInvoke).value;
    expect(invoke, isA<InvokeTransactionV3Variant>());
    final value = (invoke as InvokeTransactionV3Variant).value;
    expect(value.transactionHash, incrementHash);
    expect(
      value.senderAddress,
      ContractAddress.fromHex(fixture.data['owner'] as String),
    );
  }

  void expectCounterClass(ContractClass contract) {
    expect(contract, isA<ContractClassSierra>());
    final sierra = (contract as ContractClassSierra).value;
    expect(sierra.sierraProgram, isNotEmpty);
    expect(
      sierra.entryPointsByType.external.map(
        (entry) => entry.selector.toBigInt(),
      ),
      containsAll([
        fixture.selector('get_current_count').toBigInt(),
        fixture.selector('increment').toBigInt(),
      ]),
    );
  }

  void expectIncrementTrace(TransactionTrace trace) {
    expect(trace, isA<TransactionTraceInvoke>());
    final execution = (trace as TransactionTraceInvoke).value.executeInvocation;
    expect(execution, isA<ExecuteInvocationSuccess>());
    final calls = (execution as ExecuteInvocationSuccess).value.calls;
    expect(
      calls.any(
        (call) =>
            call.contractAddress == fixture.counterAddress &&
            call.entryPointSelector == fixture.selector('increment') &&
            !call.isReverted,
      ),
      isTrue,
    );
  }

  test('specVersion', () async {
    expect((await provider.specVersion()).text, '0.10.2');
  });

  test('chainId', () async {
    expect(
      await provider.chainId(),
      ChainId.fromHex(fixture.data['chainId'] as String),
    );
  });

  test('blockNumber', () async {
    expect(
      await provider.blockNumber(),
      BigInt.from(head['block_number'] as int),
    );
  });

  test('blockHashAndNumber', () async {
    final latest = await provider.blockHashAndNumber();
    expect(latest.blockNumber, BigInt.from(head['block_number'] as int));
    expect(latest.blockHash, BlockHash.fromHex(head['block_hash'] as String));
  });

  test('syncing', () async {
    expect(await provider.syncing(), isA<SyncStatusTypeNotSyncing>());
  });

  test('getBlockWithTxHashes', () async {
    final confirmed = await provider.getBlockWithTxHashes(
      blockId: incrementBlock,
    );
    expect(confirmed, isA<MaybePreConfirmedBlockWithTxHashesBlock>());
    final block = (confirmed as MaybePreConfirmedBlockWithTxHashesBlock).value;
    expect(block.blockHash, incrementBlockHash);
    expect(block.transactions, [incrementHash]);
    expect(
      await provider.getBlockWithTxHashes(blockId: BlockId.preConfirmed),
      isA<MaybePreConfirmedBlockWithTxHashesPreConfirmedBlock>(),
    );
  });

  test('getBlockWithTxs', () async {
    final block = await provider.getBlockWithTxs(blockId: incrementBlock);
    expect(block, isA<MaybePreConfirmedBlockWithTxsBlock>());
    final value = (block as MaybePreConfirmedBlockWithTxsBlock).value;
    expect(value.blockHash, incrementBlockHash);
    expectIncrement(value.transactions.single);
  });

  test('getBlockWithReceipts', () async {
    final block = await provider.getBlockWithReceipts(blockId: incrementBlock);
    expect(block, isA<MaybePreConfirmedBlockWithReceiptsBlock>());
    final value = (block as MaybePreConfirmedBlockWithReceiptsBlock).value;
    expect(value.blockHash, incrementBlockHash);
    final receipt = value.transactions.single.receipt;
    expect(receipt, isA<TransactionReceiptInvoke>());
    expect(
      (receipt as TransactionReceiptInvoke).value.transactionHash,
      incrementHash,
    );
  });

  test('getBlockTransactionCount', () async {
    expect(
      await provider.getBlockTransactionCount(blockId: incrementBlock),
      BigInt.one,
    );
  });

  test('getStateUpdate', () async {
    final update = await provider.getStateUpdate(blockId: incrementBlock);
    expect(update, isA<MaybePreConfirmedStateUpdateUpdate>());
    final value = (update as MaybePreConfirmedStateUpdateUpdate).value;
    expect(value.blockHash, incrementBlockHash);
    final diff = value.stateDiff.storageDiffs.singleWhere(
      (contract) =>
          contract.address.toBigInt() == fixture.counterAddress.toBigInt(),
    );
    final entry = diff.storageEntries.singleWhere(
      (entry) => entry.key.toBigInt() == countSlot.toBigInt(),
    );
    expect(entry.value.toBigInt(), BigInt.two);
  });

  test('getTransactionByHash', () async {
    expectIncrement(
      await provider.getTransactionByHash(transactionHash: incrementHash),
    );
  });

  test('getTransactionByBlockIdAndIndex', () async {
    expectIncrement(
      await provider.getTransactionByBlockIdAndIndex(
        blockId: incrementBlock,
        index: 0,
      ),
    );
  });

  test('getTransactionReceipt', () async {
    final result = await provider.getTransactionReceipt(
      transactionHash: incrementHash,
    );
    expect(result.block, isA<ReceiptBlockBlock>());
    expect((result.block as ReceiptBlockBlock).blockHash, incrementBlockHash);
    expect(result.receipt, isA<TransactionReceiptInvoke>());
    final receipt = (result.receipt as TransactionReceiptInvoke).value;
    expect(receipt.transactionHash, incrementHash);
    expect(receipt.finalityStatus, TransactionFinalityStatus.acceptedOnL2);
    expect(receipt.executionResult, isA<ExecutionResultSucceeded>());
  });

  test('getTransactionStatus', () async {
    final status = await provider.getTransactionStatus(
      transactionHash: incrementHash,
    );
    expect(status, isA<TransactionStatusAcceptedOnL2>());
    expect(
      (status as TransactionStatusAcceptedOnL2).value,
      isA<ExecutionResultSucceeded>(),
    );
  });

  test('getMessagesStatus', () async {
    await expectLater(
      provider.getMessagesStatus(
        transactionHash: L1TransactionHash.fromHex('0x1'),
      ),
      throwsA(
        isA<StarknetException>().having(
          (error) => error.rpcCode,
          'RPC code',
          29,
        ),
      ),
    );
  });

  test('getStorageAt', () async {
    for (final (block, count) in [
      (baseline, BigInt.one),
      (incrementBlock, BigInt.two),
    ]) {
      final result = await provider.getStorageAt(
        contractAddress: fixture.counterAddress,
        key: countSlot,
        blockId: block,
      );
      expect(result, isA<GetStorageAtResultValue>());
      expect((result as GetStorageAtResultValue).value.toBigInt(), count);
    }
  });

  test('getClass', () async {
    expectCounterClass(
      await provider.getClass(blockId: baseline, classHash: counterClass),
    );
  });

  test('getClassHashAt', () async {
    expect(
      await provider.getClassHashAt(
        blockId: baseline,
        contractAddress: fixture.counterAddress,
      ),
      counterClass,
    );
  });

  test('getClassAt', () async {
    expectCounterClass(
      await provider.getClassAt(
        blockId: baseline,
        contractAddress: fixture.counterAddress,
      ),
    );
  });

  test('getNonce', () async {
    final sender = ContractAddress.fromHex(fixture.data['owner'] as String);
    final initial = Nonce.fromHex(fixture.data['initialNonce'] as String)
        .toBigInt();
    expect(
      (await provider.getNonce(
        blockId: baseline,
        contractAddress: sender,
      )).toBigInt(),
      initial,
    );
    expect(
      (await provider.getNonce(
        blockId: incrementBlock,
        contractAddress: sender,
      )).toBigInt(),
      initial + BigInt.one,
    );
  });

  test('call', () async {
    expect(await fixture.count(provider, baseline), BigInt.one);
    expect(await fixture.count(provider, incrementBlock), BigInt.two);
  });

  test('getEvents', () async {
    final mint = fixture.data['mintEvent'] as Json;
    final blockHash = BlockHash.fromHex(mint['block'] as String);
    final transactionHash = TransactionHash.fromHex(mint['hash'] as String);
    final block = BlockId.hash(blockHash);
    final filter = EventFilter(fromBlock: block, toBlock: block);
    final first = await provider.getEvents(filter: filter, chunkSize: 1);
    final firstEvent = first.events.single;
    expect(firstEvent.transactionHash, transactionHash);
    expect(firstEvent.blockHash, blockHash);
    expect(first.continuationToken, isNotNull);
    final second = await provider.getEvents(
      filter: filter,
      chunkSize: 1,
      continuationToken: first.continuationToken,
    );
    expect(second.events.single.transactionHash, transactionHash);
    expect(second.events.single.eventIndex, isNot(firstEvent.eventIndex));
  });

  test('getStorageProof', () async {
    await expectLater(
      provider.getStorageProof(
        blockId: incrementBlock,
        classHashes: [counterClass],
      ),
      throwsA(
        isA<StarknetException>().having(
          (error) => error.rpcCode,
          'RPC code',
          42,
        ),
      ),
    );
  });

  test('traceTransaction', () async {
    expectIncrementTrace(
      await provider.traceTransaction(transactionHash: incrementHash),
    );
  });

  test('traceBlockTransactions', () async {
    final result = await provider.traceBlockTransactions(
      blockId: incrementBlock,
    );
    expect(result, isA<TraceBlockTransactionsResultTraces>());
    final trace = (result as TraceBlockTransactionsResultTraces).value.single;
    expect(trace.transactionHash, incrementHash);
    expectIncrementTrace(trace.traceRoot);
  });
}
