import 'package:starknet/starknet.dart';

import '../../test/support/read_fixture.dart';
import '../../test/support/rpc_fixture.dart';

Future<void> main() async {
  final fixture = await RpcFixture.start(prepareReads);
  try {
    final rpc = await fixture.open();
    try {
      final increment = fixture.data['increment'] as Json;
      final block = BlockId.hash(
        BlockHash.fromHex(increment['block'] as String),
      );
      final hash = TransactionHash.fromHex(increment['hash'] as String);
      final address = fixture.counterAddress;
      final classHash = ClassHash.fromHex(
        fixture.counter['classHash'] as String,
      );
      final key = StorageKey.fromHex(fixture.counter['storageKey'] as String);
      print('specVersion: ${(await rpc.specVersion()).text}');
      print('chainId: ${await rpc.chainId()}');
      print('syncing: ${(await rpc.syncing()).runtimeType}');
      print('blockNumber: ${await rpc.blockNumber()}');
      final head = await rpc.blockHashAndNumber();
      print('blockHashAndNumber: ${head.blockHash} at ${head.blockNumber}');
      final hashes = await rpc.getBlockWithTxHashes(
        blockId: block,
      ) as MaybePreConfirmedBlockWithTxHashesBlock;
      print('getBlockWithTxHashes: ${hashes.value.transactions}');
      final txs = await rpc.getBlockWithTxs(
        blockId: block,
      ) as MaybePreConfirmedBlockWithTxsBlock;
      print('getBlockWithTxs: ${txs.value.transactions.length} transaction(s)');
      final receipts = await rpc.getBlockWithReceipts(
        blockId: block,
      ) as MaybePreConfirmedBlockWithReceiptsBlock;
      print(
        'getBlockWithReceipts: ${receipts.value.transactions.length} receipt(s)',
      );
      print(
        'getBlockTransactionCount: ${await rpc.getBlockTransactionCount(blockId: block)}',
      );
      final update = await rpc.getStateUpdate(
        blockId: block,
      ) as MaybePreConfirmedStateUpdateUpdate;
      print(
        'getStateUpdate: ${update.value.stateDiff.storageDiffs.length} storage diff(s)',
      );
      print(
        'getTransactionByHash: ${(await rpc.getTransactionByHash(transactionHash: hash)).runtimeType}',
      );
      print(
        'getTransactionByBlockIdAndIndex: ${(await rpc.getTransactionByBlockIdAndIndex(blockId: block, index: 0)).runtimeType}',
      );
      final receipt = await rpc.getTransactionReceipt(transactionHash: hash);
      print(
        'getTransactionReceipt: ${(receipt.receipt as TransactionReceiptInvoke).value.finalityStatus.name}',
      );
      print(
        'getTransactionStatus: ${(await rpc.getTransactionStatus(transactionHash: hash)).runtimeType}',
      );
      final storage = await rpc.getStorageAt(
        contractAddress: address,
        key: key,
        blockId: block,
      );
      print('getStorageAt: ${(storage as GetStorageAtResultValue).value}');
      final byHash = await rpc.getClass(
        blockId: block,
        classHash: classHash,
      ) as ContractClassSierra;
      print('getClass: ${byHash.value.sierraProgram.length} Sierra words');
      print(
        'getClassHashAt: ${await rpc.getClassHashAt(blockId: block, contractAddress: address)}',
      );
      final byAddress = await rpc.getClassAt(
        blockId: block,
        contractAddress: address,
      ) as ContractClassSierra;
      print('getClassAt: ${byAddress.value.sierraProgram.length} Sierra words');
      final owner = ContractAddress.fromHex(fixture.data['owner'] as String);
      print(
        'getNonce: ${await rpc.getNonce(blockId: block, contractAddress: owner)}',
      );
      final words = await rpc.call(
        blockId: block,
        request: FunctionCall(
          contractAddress: address,
          entryPointSelector: fixture.selector('get_current_count'),
        ),
      );
      print('call: ${words.single.toBigInt()}');
      final mint = fixture.data['mintEvent'] as Json;
      final mintBlock = BlockId.hash(
        BlockHash.fromHex(mint['block'] as String),
      );
      final filter = EventFilter(fromBlock: mintBlock, toBlock: mintBlock);
      final first = await rpc.getEvents(filter: filter, chunkSize: 1);
      final second = await rpc.getEvents(
        filter: filter,
        chunkSize: 1,
        continuationToken: first.continuationToken!,
      );
      print(
        'getEvents: indexes ${first.events.single.eventIndex}, ${second.events.single.eventIndex}',
      );
      print(
        'traceTransaction: ${(await rpc.traceTransaction(transactionHash: hash)).runtimeType}',
      );
      print(
        'traceBlockTransactions: ${(await rpc.traceBlockTransactions(blockId: block)).runtimeType}',
      );
      try {
        final proof = await rpc.getStorageProof(
          blockId: block,
          classHashes: [classHash],
        );
        print('getStorageProof: ${proof.runtimeType}');
      } on StarknetException catch (error) {
        if (error.rpcCode != 42) rethrow;
        print('getStorageProof: Devnet returned RPC 42');
      }
      try {
        final messages = await rpc.getMessagesStatus(
          transactionHash: L1TransactionHash.fromHex('0x1'),
        );
        print('getMessagesStatus: ${messages.length} message(s)');
      } on StarknetException catch (error) {
        if (error.rpcCode != 29) rethrow;
        print(
          'getMessagesStatus: Devnet returned RPC 29 for the synthetic L1 hash',
        );
      }
    } finally {
      await rpc.dispose();
    }
  } finally {
    await fixture.dispose();
  }
}
