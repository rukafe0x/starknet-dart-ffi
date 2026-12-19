import 'dart:convert';
import 'dart:io';

import 'package:starknet/starknet.dart';

void require(bool condition, String detail) {
  if (!condition) throw StateError(detail);
}

Future<void> main(List<String> args) async {
  final url = Uri.parse(args.single);
  if (url.scheme != 'http' || !['127.0.0.1', '::1'].contains(url.host)) {
    throw ArgumentError('The fixture requires a loopback Devnet URL');
  }
  final token = ContractAddress.fromHex(
    '0x04718f5a0fc34cc1af16a1cdee98ffb20c31f5cd61d6ab07201858f4287c938d',
  );
  final account = ContractAddress.fromHex('0x123');
  final signer = await StarkSigner.generate();
  try {
    final constructor = await const OpenZeppelinAccountProfile()
        .constructorCalldata(await signer.publicKey());
    require(constructor.values.length == 1, 'Account encoding failed');
    final digest = await poseidon(Felt.fromInt(1), Felt.fromInt(2));
    require(
      await verifyStarkSignature(
        await signer.publicKey(),
        digest,
        await signer.signDigest(digest),
      ),
      'Native signing smoke test failed',
    );
  } finally {
    await signer.dispose();
  }
  final admin = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: url, allowLocalHttp: true, verifyRpcVersion: true),
  );

  Future<Map<String, dynamic>> devnet(
    String method,
    Map<String, Object?> params,
  ) async {
    final request = await admin.postUrl(url);
    request.headers.contentType = ContentType.json;
    request.write(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': 1,
        'method': method,
        'params': params,
      }),
    );
    final response = await request.close();
    final json = jsonDecode(
      await utf8.decoder.bind(response).join(),
    ) as Map<String, dynamic>;
    final result = json['result'];
    if (result is! Map<String, dynamic>) {
      throw StateError(
        'Fixture setup failed for $method (RPC code ${(json['error'] as Map?)?['code']})',
      );
    }
    return result;
  }

  try {
    final seed = await devnet('devnet_mint', {
      'address': account.toCanonicalHex(),
      'amount': 500000,
      'unit': 'FRI',
    });
    final hash = TransactionHash.fromHex(seed['tx_hash'] as String);
    await devnet('devnet_createBlock', {});
    final (version, chain, height, latest, sync) = await (
      provider.specVersion(),
      provider.chainId(),
      provider.blockNumber(),
      provider.blockHashAndNumber(),
      provider.syncing(),
    ).wait;
    require(
      version.text == '0.10.2' &&
          chain.toBigInt() > BigInt.zero &&
          height == latest.blockNumber &&
          sync is SyncStatusTypeNotSyncing,
      'Group A node information mismatch',
    );
    stdout.writeln('A passed network information');

    final blockId = BlockId.hash(latest.blockHash);
    final (hashes, txs, receipts, count, state) = await (
      provider.getBlockWithTxHashes(blockId: blockId),
      provider.getBlockWithTxs(blockId: blockId),
      provider.getBlockWithReceipts(blockId: blockId),
      provider.getBlockTransactionCount(blockId: blockId),
      provider.getStateUpdate(blockId: blockId),
    ).wait;
    require(
      hashes is MaybePreConfirmedBlockWithTxHashesBlock &&
          hashes.value.transactions.contains(hash) &&
          txs is MaybePreConfirmedBlockWithTxsBlock &&
          txs.value.transactions.isNotEmpty &&
          receipts is MaybePreConfirmedBlockWithReceiptsBlock &&
          receipts.value.transactions.isNotEmpty &&
          count > BigInt.zero &&
          state is MaybePreConfirmedStateUpdateUpdate,
      'Group B block data mismatch',
    );
    final pending = await provider.getBlockWithTxHashes(
      blockId: BlockId.preConfirmed,
    );
    require(
      pending is MaybePreConfirmedBlockWithTxHashesPreConfirmedBlock,
      'Expected pre-confirmed variant',
    );
    stdout.writeln('B passed blocks, state, and pre-confirmed block');

    final (tx, indexed, receipt, status) = await (
      provider.getTransactionByHash(transactionHash: hash),
      provider.getTransactionByBlockIdAndIndex(blockId: blockId, index: 0),
      provider.getTransactionReceipt(transactionHash: hash),
      provider.getTransactionStatus(transactionHash: hash),
    ).wait;
    require(
      tx is TransactionInvoke &&
          indexed is TransactionInvoke &&
          receipt.receipt is TransactionReceiptInvoke &&
          status is TransactionStatusAcceptedOnL2,
      'Group C transaction or receipt mismatch',
    );
    try {
      final messages = await provider.getMessagesStatus(
        transactionHash: L1TransactionHash.fromHex('0x01'),
      );
      require(messages.isEmpty, 'Expected no L1 messages for the test hash');
      stdout.writeln(
        'C passed transaction, receipt, status, and empty L1 messages',
      );
    } on StarknetException catch (e) {
      if (e.kind != FailureKind.unsupported && e.rpcCode != 29) rethrow;
      stdout.writeln(
        'C passed transaction and receipt checks. L1 messages fixture returned RPC ${e.rpcCode}',
      );
    }

    final (storage, classHash, directClass, nonce, call) = await (
      provider.getStorageAt(
        contractAddress: token,
        key: StorageKey.fromHex('0x0'),
        blockId: blockId,
      ),
      provider.getClassHashAt(blockId: blockId, contractAddress: token),
      provider.getClassAt(blockId: blockId, contractAddress: token),
      provider.getNonce(blockId: blockId, contractAddress: token),
      provider.call(
        request: FunctionCall(
          contractAddress: token,
          // Starknet selector for ERC-20 balanceOf.
          entryPointSelector: EntryPointSelector.fromHex(
            '0x2e4263afad30923c891518314c3c95dbe830a16874e8abc5777a9a20b54c76e',
          ),
          calldata: [account],
        ),
        blockId: blockId,
      ),
    ).wait;
    final classByHash = await provider.getClass(
      blockId: blockId,
      classHash: classHash,
    );
    require(
      storage is GetStorageAtResultValue &&
          directClass.runtimeType == classByHash.runtimeType &&
          nonce.toBigInt() >= BigInt.zero &&
          call.length == 2 &&
          call.first.toBigInt() >= BigInt.from(500000),
      'Group D contract read mismatch',
    );
    stdout.writeln('D passed storage, class, nonce and read-only call');

    final filter = EventFilter(fromBlock: blockId, toBlock: blockId);
    final page = await provider.getEvents(filter: filter, chunkSize: 1);
    require(
      page.events.single.transactionHash == hash &&
          page.continuationToken != null,
      'Expected paginated mint transaction events',
    );
    final next = await provider.getEvents(
      filter: filter,
      chunkSize: 1,
      continuationToken: page.continuationToken,
    );
    require(
      next.events.single.eventIndex != page.events.single.eventIndex,
      'Event page repeated its first event',
    );
    try {
      await provider.getStorageProof(
        blockId: blockId,
        classHashes: [classHash],
      );
      stdout.writeln('E passed event pagination and storage proof');
    } on StarknetException catch (e) {
      if (e.kind != FailureKind.unsupported && e.rpcCode != 42) rethrow;
      stdout.writeln(
        'E passed event pagination. Devnet storage proof returned RPC ${e.rpcCode}',
      );
    }

    final (trace, traces) = await (
      provider.traceTransaction(transactionHash: hash),
      provider.traceBlockTransactions(blockId: blockId),
    ).wait;
    require(
      trace is TransactionTraceInvoke &&
          traces is TraceBlockTransactionsResultTraces &&
          traces.value.any((item) => item.transactionHash == hash),
      'Historical trace mismatch',
    );
    stdout.writeln('F passed historical transaction and block traces');
  } finally {
    admin.close(force: true);
    await provider.dispose();
  }
}
