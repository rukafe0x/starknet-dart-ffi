import 'dart:async';
import 'dart:io';

import 'package:starknet/starknet.dart';

Future<void> main(List<String> args) async {
  try {
    if (args.length == 2 &&
        const {'ws', 'wss'}.contains(Uri.tryParse(args[1])?.scheme)) {
      await _phaseOne(args);
    } else {
      await _readOnly(args);
    }
  } on StarknetException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  } on ParallelWaitError catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  } on FormatException {
    stderr.writeln(
      'Invalid endpoint, transaction hash, or contract read parameter.',
    );
    exitCode = 64;
  } on RangeError {
    stderr.writeln('A hexadecimal input is outside its allowed range.');
    exitCode = 64;
  }
}

Future<void> _phaseOne(List<String> args) async {
  final client = await StarknetClient.open(
    ProviderOptions(
      httpUrl: Uri.parse(args[0]),
      webSocketUrl: Uri.parse(args[1]),
      allowLocalDevnet: true,
    ),
  );
  try {
    final (version, chain, height) = await (
      client.specVersion(),
      client.chainId(),
      client.blockNumber(),
    ).wait;
    stdout.writeln('RPC $version · chain $chain · block $height');
    final header = await client.newHeads().first.timeout(
      const Duration(seconds: 30),
    );
    stdout.writeln('Header ${header.number} · ${header.hash}');
  } finally {
    await client.close();
  }
}

Future<void> _readOnly(List<String> args) async {
  if (args.isEmpty ||
      args.length > 5 ||
      (args.length != 1 && args.length < 4)) {
    stderr.writeln(
      'Usage: dart run bin/main.dart HTTP_URL [CONTRACT STORAGE_KEY SELECTOR [CALLDATA]]',
    );
    exitCode = 64;
    return;
  }
  final provider = await RpcProvider.open(
    RpcProviderOptions(url: Uri.parse(args.first), allowLocalHttp: true),
  );
  try {
    final (version, chain, block) = await (
      provider.specVersion(),
      provider.chainId(),
      provider.blockHashAndNumber(),
    ).wait;
    stdout.writeln(
      'RPC $version · chain $chain · block ${block.blockNumber} · ${block.blockHash}',
    );
    final id = BlockId.hash(block.blockHash);
    final header = await provider.getBlockWithTxHashes(blockId: id);
    if (header case MaybePreConfirmedBlockWithTxHashesBlock(:final value)) {
      stdout.writeln('${value.transactions.length} transactions');
      if (value.transactions.firstOrNull case final hash?) {
        final (tx, receipt) = await (
          provider.getTransactionByHash(transactionHash: hash),
          provider.getTransactionReceipt(transactionHash: hash),
        ).wait;
        stdout.writeln(
          'Transaction $hash · ${tx.runtimeType} · ${receipt.receipt.runtimeType}',
        );
      }
    }
    final filter = EventFilter(fromBlock: id, toBlock: id);
    final page = await provider.getEvents(filter: filter, chunkSize: 2);
    stdout.writeln('Events on first page: ${page.events.length}');
    if (page.continuationToken case final token?) {
      final next = await provider.getEvents(
        filter: filter,
        chunkSize: 2,
        continuationToken: token,
      );
      stdout.writeln('Events on next page: ${next.events.length}');
    }
    if (args.length >= 4) {
      final address = ContractAddress.fromHex(args[1]);
      final (storage, result) = await (
        provider.getStorageAt(
          contractAddress: address,
          key: StorageKey.fromHex(args[2]),
          blockId: id,
        ),
        provider.call(
          blockId: id,
          request: FunctionCall(
            contractAddress: address,
            entryPointSelector: EntryPointSelector.fromHex(args[3]),
            calldata: args.length == 5
                ? args[4].split(',').map(Felt.fromHex)
                : const [],
          ),
        ),
      ).wait;
      if (storage case GetStorageAtResultValue(:final value)) {
        stdout.writeln('Storage ${value.toCanonicalHex()}');
      }
      stdout.writeln(
        'Call result ${result.map((felt) => felt.toCanonicalHex()).join(', ')}',
      );
    }
  } finally {
    await provider.dispose();
  }
}
