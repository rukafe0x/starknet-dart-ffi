import 'dart:async';
import 'dart:io';

import 'package:starknet/starknet.dart';

import 'package:starknet_cli_example/prepared_transaction.dart';

Future<void> main(List<String> args) async {
  try {
    if (args.firstOrNull == '--submit') {
      await _submitLocal(args);
    } else if (args.firstOrNull == '--inspect') {
      await _inspect(args);
    } else if (args.length == 2 &&
        const {'ws', 'wss'}.contains(Uri.tryParse(args[1])?.scheme)) {
      await _phaseOne(args);
    } else {
      await _readOnly(args);
    }
  } on StarknetException catch (error) {
    if (error.submissionOutcome case final outcome?) {
      stderr.writeln('Submission ${outcome.name}');
      if (outcome == SubmissionOutcome.unknown) {
        stderr.writeln('Check the caller-known hash before submitting again.');
      }
    }
    stderr.writeln(error);
    exitCode = 1;
  } on ParallelWaitError catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  } on FormatException {
    stderr.writeln(
      'Invalid endpoint, prepared transaction, hash, or contract read parameter.',
    );
    exitCode = 64;
  } on RangeError {
    stderr.writeln('A hexadecimal input is outside its allowed range.');
    exitCode = 64;
  } on FileSystemException {
    stderr.writeln('Could not read the prepared transaction file.');
    exitCode = 66;
  }
}

Future<void> _submitLocal(List<String> args) async {
  if (args.length < 2 || args.length > 3) {
    stderr.writeln(
      'Usage: dart run bin/main.dart --submit FILE [DEVNET_HTTP_URL]',
    );
    exitCode = 64;
    return;
  }
  final endpoint = Uri.parse(
    args.length == 3 ? args[2] : 'http://127.0.0.1:5050/rpc',
  );
  if (!PreparedTransaction.isLocalEndpoint(endpoint)) {
    throw const FormatException('Expected a local Devnet endpoint');
  }
  final path = File(args[1]);
  if (await path.length() > 16 * 1024 * 1024) {
    throw const FormatException(
      'Prepared transaction exceeds the fixture size limit',
    );
  }
  final transaction = PreparedTransaction.parse(await path.readAsString());
  final provider = await RpcProvider.open(
    RpcProviderOptions(
      url: endpoint,
      allowLocalHttp: true,
      verifyRpcVersion: true,
    ),
  );
  try {
    final hash = await transaction.submit(provider);
    stdout.writeln('Submitted ${hash.toCanonicalHex()}');
    try {
      await _showTransaction(provider, hash);
    } on StarknetException catch (error) {
      if (error.rpcCode != 29) rethrow;
      stdout.writeln('Status or receipt is not yet available.');
    }
  } finally {
    await provider.dispose();
  }
}

Future<void> _inspect(List<String> args) async {
  if (args.length < 2 || args.length > 3) {
    stderr.writeln('Usage: dart run bin/main.dart --inspect HASH [HTTP_URL]');
    exitCode = 64;
    return;
  }
  final hash = TransactionHash.fromHex(args[1]);
  final endpoint = Uri.parse(
    args.length == 3 ? args[2] : 'http://127.0.0.1:5050/rpc',
  );
  final provider = await RpcProvider.open(
    RpcProviderOptions(
      url: endpoint,
      allowLocalHttp: true,
      verifyRpcVersion: true,
    ),
  );
  try {
    await _showTransaction(provider, hash);
  } finally {
    await provider.dispose();
  }
}

Future<void> _showTransaction(
  RpcProvider provider,
  TransactionHash hash,
) async {
  final status = await provider.getTransactionStatus(transactionHash: hash);
  stdout.writeln('Status ${status.runtimeType}');
  final receipt = await provider.getTransactionReceipt(transactionHash: hash);
  stdout.writeln('Receipt ${receipt.receipt.runtimeType}');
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
