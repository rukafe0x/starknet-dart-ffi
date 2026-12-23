# Read Methods

Use `RpcProvider` to query Starknet without signing or submitting transactions. The [usage example](#usage-example) covers all 25 read methods in one Dart program.

See the [HTTP provider guide](http-provider.md) for configuration and [read RPC coverage](http-rpc-compatibility.md) for compatibility details.

## Methods

| Method | What it does |
| --- | --- |
| [`specVersion()`](#specversion) | Return the RPC protocol version. |
| [`chainId()`](#chainid) | Return the network chain ID. |
| [`syncing()`](#syncing) | Report the node synchronization state. |
| [`blockNumber()`](#blocknumber) | Return the latest confirmed block number. |
| [`blockHashAndNumber()`](#blockhashandnumber) | Return the hash and number of the latest confirmed block. |
| [`getBlockWithTxHashes()`](#getblockwithtxhashes) | Read a block and its transaction hashes. |
| [`getBlockWithTxs()`](#getblockwithtxs) | Read a block and its full transactions. |
| [`getBlockWithReceipts()`](#getblockwithreceipts) | Read a block with transactions and their receipts. |
| [`getBlockTransactionCount()`](#getblocktransactioncount) | Count transactions in a block. |
| [`getStateUpdate()`](#getstateupdate) | Read the state changes for a block. |
| [`getTransactionByHash()`](#gettransactionbyhash) | Look up a transaction by hash. |
| [`getTransactionByBlockIdAndIndex()`](#gettransactionbyblockidandindex) | Look up a transaction by block and zero-based index. |
| [`getTransactionReceipt()`](#gettransactionreceipt) | Read finality, execution result, fees and events for a transaction. |
| [`getTransactionStatus()`](#gettransactionstatus) | Read the current transaction status. |
| [`getMessagesStatus()`](#getmessagesstatus) | Look up L2 message statuses for an L1 transaction hash. |
| [`getStorageAt()`](#getstorageat) | Read a storage slot at the selected block. |
| [`getClass()`](#getclass) | Fetch a contract class by class hash. |
| [`getClassHashAt()`](#getclasshashat) | Fetch the class hash deployed at an address. |
| [`getClassAt()`](#getclassat) | Fetch the class deployed at an address. |
| [`call()`](#call) | Execute an entry point without submitting a transaction. |
| [`getNonce()`](#getnonce) | Read an account nonce at the selected block. |
| [`getEvents()`](#getevents) | Filter events and advance through pages with the continuation token. |
| [`getStorageProof()`](#getstorageproof) | Request Merkle proof data for the selected keys and classes. |
| [`traceTransaction()`](#tracetransaction) | Read the execution trace for a transaction. |
| [`traceBlockTransactions()`](#traceblocktransactions) | Read the traces for transactions in a block. |

## Method details

### specVersion

Return the RPC protocol version.

```dart
Future<RpcVersion> specVersion()
```

### chainId

Return the network chain ID.

```dart
Future<ChainId> chainId()
```

### syncing

Report the node synchronization state.

```dart
Future<SyncStatusType> syncing()
```

### blockNumber

Return the latest confirmed block number.

```dart
Future<BigInt> blockNumber()
```

### blockHashAndNumber

Return the hash and number of the latest confirmed block.

```dart
Future<BlockHashAndNumber> blockHashAndNumber()
```

### getBlockWithTxHashes

Read a block and its transaction hashes.

```dart
Future<MaybePreConfirmedBlockWithTxHashes> getBlockWithTxHashes({
    required BlockId blockId,
  })
```

### getBlockWithTxs

Read a block and its full transactions.

```dart
Future<MaybePreConfirmedBlockWithTxs> getBlockWithTxs({
    required BlockId blockId,
    bool includeProofFacts = false,
  })
```

### getBlockWithReceipts

Read a block with transactions and their receipts.

```dart
Future<MaybePreConfirmedBlockWithReceipts> getBlockWithReceipts({
    required BlockId blockId,
    bool includeProofFacts = false,
  })
```

### getBlockTransactionCount

Count transactions in a block.

```dart
Future<BigInt> getBlockTransactionCount({required BlockId blockId})
```

### getStateUpdate

Read the state changes for a block.

```dart
Future<MaybePreConfirmedStateUpdate> getStateUpdate({
    required BlockId blockId,
    List<ContractAddress>? contractAddresses,
  })
```

### getTransactionByHash

Look up a transaction by hash.

```dart
Future<Transaction> getTransactionByHash({
    required TransactionHash transactionHash,
    bool includeProofFacts = false,
  })
```

### getTransactionByBlockIdAndIndex

Look up a transaction by block and zero-based index.

```dart
Future<Transaction> getTransactionByBlockIdAndIndex({
    required BlockId blockId,
    required int index,
    bool includeProofFacts = false,
  })
```

### getTransactionReceipt

Read finality, execution result, fees and events for a transaction.

```dart
Future<TransactionReceiptWithBlockInfo> getTransactionReceipt({
    required TransactionHash transactionHash,
  })
```

### getTransactionStatus

Read the current transaction status.

```dart
Future<TransactionStatus> getTransactionStatus({
    required TransactionHash transactionHash,
  })
```

### getMessagesStatus

Look up L2 message statuses for an L1 transaction hash.

```dart
Future<List<MessageStatus>> getMessagesStatus({
    required L1TransactionHash transactionHash,
  })
```

### getStorageAt

Read a storage slot at the selected block.

```dart
Future<GetStorageAtResult> getStorageAt({
    required ContractAddress contractAddress,
    required StorageKey key,
    required BlockId blockId,
    bool includeLastUpdateBlock = false,
  })
```

### getClass

Fetch a contract class by class hash.

```dart
Future<ContractClass> getClass({
    required BlockId blockId,
    required ClassHash classHash,
  })
```

### getClassHashAt

Fetch the class hash deployed at an address.

```dart
Future<ClassHash> getClassHashAt({
    required BlockId blockId,
    required ContractAddress contractAddress,
  })
```

### getClassAt

Fetch the class deployed at an address.

```dart
Future<ContractClass> getClassAt({
    required BlockId blockId,
    required ContractAddress contractAddress,
  })
```

### call

Execute an entry point without submitting a transaction.

```dart
Future<List<Felt>> call({
    required FunctionCall request,
    required BlockId blockId,
  })
```

### getNonce

Read an account nonce at the selected block.

```dart
Future<Nonce> getNonce({
    required BlockId blockId,
    required ContractAddress contractAddress,
  })
```

### getEvents

Filter events and advance through pages with the continuation token.

```dart
Future<EventsPage> getEvents({
    required EventFilter filter,
    required int chunkSize,
    String? continuationToken,
  })
```

### getStorageProof

Request Merkle proof data for the selected keys and classes.

```dart
Future<StorageProof> getStorageProof({
    required BlockId blockId,
    List<ClassHash> classHashes = const [],
    List<ContractAddress> addresses = const [],
    List<ContractStorageKeys> storageKeys = const [],
  })
```

### traceTransaction

Read the execution trace for a transaction.

```dart
Future<TransactionTrace> traceTransaction({
    required TransactionHash transactionHash,
  })
```

### traceBlockTransactions

Read the traces for transactions in a block.

```dart
Future<TraceBlockTransactionsResult> traceBlockTransactions({
    required BlockId blockId,
    bool includeInitialReads = false,
  })
```

## Usage example

Copy this example into a Dart project that uses the SDK. You only need a compatible HTTPS RPC endpoint. No local node, private key or signer is required.

**Replace the example URL and hexadecimal values before running the code.** The URL is a placeholder and the values are invented. Use addresses, a class hash and a Starknet transaction hash from the same network. Choose a storage key and a selector for a function that takes no arguments on the selected contract. For `getMessagesStatus()`, use the hash of an Ethereum transaction that sent a message to Starknet.

The provider checks the RPC version when it connects. Some providers restrict storage proofs and traces, so each of those requests handles errors separately. An error in any other read stops the example and closes the provider.

```dart
import 'package:starknet/starknet.dart';

Future<void> main() async {
  // Replace the URL and hexadecimal values with data from your network.
  final endpoint = Uri.parse('https://rpc.example.com');
  final transactionHash = TransactionHash.fromHex('0x1234');
  final contractAddress = ContractAddress.fromHex('0x5678');
  final accountAddress = ContractAddress.fromHex('0x9012');
  final classHash = ClassHash.fromHex('0xabcd');
  final storageKey = StorageKey.fromHex('0x123');
  final selector = EntryPointSelector.fromHex('0x456');
  final l1TransactionHash = L1TransactionHash.fromHex('0x789');

  final provider = await RpcProvider.open(
    RpcProviderOptions(url: endpoint, verifyRpcVersion: true),
  );

  try {
    // Network
    final version = await provider.specVersion();
    print('specVersion: ${version.text}');

    final chainId = await provider.chainId();
    print('chainId: $chainId');

    final sync = await provider.syncing();
    if (sync is SyncStatusTypeSyncing) {
      print(
        'syncing: ${sync.value.currentBlockNum} of ${sync.value.highestBlockNum}',
      );
    } else {
      print('syncing: Not syncing');
    }

    // Blocks and state updates
    final number = await provider.blockNumber();
    print('blockNumber: $number');

    final head = await provider.blockHashAndNumber();
    print('blockHashAndNumber: ${head.blockHash} at block ${head.blockNumber}');

    // Use the same confirmed block for all subsequent block queries.
    final blockId = BlockId.hash(head.blockHash);
    final hashes = await provider.getBlockWithTxHashes(blockId: blockId);
    if (hashes is MaybePreConfirmedBlockWithTxHashesBlock) {
      print(
        'getBlockWithTxHashes: ${hashes.value.transactions.take(3).toList()}',
      );
    }

    final transactions = await provider.getBlockWithTxs(blockId: blockId);
    if (transactions is MaybePreConfirmedBlockWithTxsBlock) {
      print(
        'getBlockWithTxs: ${transactions.value.transactions.length} transactions',
      );
    }

    final receipts = await provider.getBlockWithReceipts(blockId: blockId);
    if (receipts is MaybePreConfirmedBlockWithReceiptsBlock) {
      print(
        'getBlockWithReceipts: ${receipts.value.transactions.length} receipts',
      );
    }

    final count = await provider.getBlockTransactionCount(blockId: blockId);
    print('getBlockTransactionCount: $count');

    final update = await provider.getStateUpdate(blockId: blockId);
    if (update is MaybePreConfirmedStateUpdateUpdate) {
      print(
        'getStateUpdate: ${update.value.stateDiff.storageDiffs.length} storage diffs',
      );
    }

    // Transactions and L1 messages
    final tx = await provider.getTransactionByHash(
      transactionHash: transactionHash,
    );
    print('getTransactionByHash: ${tx.runtimeType}');

    if (count > BigInt.zero) {
      final firstTx = await provider.getTransactionByBlockIdAndIndex(
        blockId: blockId,
        index: 0,
      );
      print('getTransactionByBlockIdAndIndex: ${firstTx.runtimeType}');
    } else {
      print('getTransactionByBlockIdAndIndex: Empty block');
    }

    final receipt = await provider.getTransactionReceipt(
      transactionHash: transactionHash,
    );
    final finality = switch (receipt.receipt) {
      TransactionReceiptInvoke(:final value) => value.finalityStatus,
      TransactionReceiptDeclare(:final value) => value.finalityStatus,
      TransactionReceiptDeploy(:final value) => value.finalityStatus,
      TransactionReceiptDeployAccount(:final value) => value.finalityStatus,
      TransactionReceiptL1Handler(:final value) => value.finalityStatus,
    };
    print('getTransactionReceipt: ${finality.name}');

    final status = await provider.getTransactionStatus(
      transactionHash: transactionHash,
    );
    print('getTransactionStatus: ${status.runtimeType}');

    final messages = await provider.getMessagesStatus(
      transactionHash: l1TransactionHash,
    );
    final statuses = messages.map((message) => message.finalityStatus.name);
    print('getMessagesStatus: ${statuses.toList()}');

    // Contracts and storage
    final slot = await provider.getStorageAt(
      contractAddress: contractAddress,
      key: storageKey,
      blockId: blockId,
    );
    final stored = switch (slot) {
      GetStorageAtResultValue(:final value) => value,
      GetStorageAtResultValueWithMetadata(:final value) => value.value,
    };
    print('getStorageAt: $stored');

    final byHash = await provider.getClass(
      blockId: blockId,
      classHash: classHash,
    );
    print('getClass: ${byHash is ContractClassSierra ? 'Sierra' : 'Legacy'}');

    final deployedHash = await provider.getClassHashAt(
      blockId: blockId,
      contractAddress: contractAddress,
    );
    print('getClassHashAt: $deployedHash');

    final byAddress = await provider.getClassAt(
      blockId: blockId,
      contractAddress: contractAddress,
    );
    print(
      'getClassAt: ${byAddress is ContractClassSierra ? 'Sierra' : 'Legacy'}',
    );

    final result = await provider.call(
      blockId: blockId,
      request: FunctionCall(
        contractAddress: contractAddress,
        entryPointSelector: selector,
      ),
    );
    print('call: $result');

    // Accounts
    final nonce = await provider.getNonce(
      blockId: blockId,
      contractAddress: accountAddress,
    );
    print('getNonce: $nonce');

    // Events: read at most two pages.
    final filter = EventFilter(fromBlock: blockId, toBlock: blockId);
    final first = await provider.getEvents(filter: filter, chunkSize: 5);
    print('getEvents: ${first.events.length} events on page 1');

    final token = first.continuationToken;
    if (token != null) {
      final second = await provider.getEvents(
        filter: filter,
        chunkSize: 5,
        continuationToken: token,
      );
      print('getEvents: ${second.events.length} events on page 2');
    }

    // Storage proofs
    try {
      final proof = await provider.getStorageProof(
        blockId: blockId,
        classHashes: [classHash],
      );
      print('getStorageProof: ${proof.classesProof.length} class proof nodes');
    } on StarknetException catch (error) {
      print(
        'getStorageProof: ${error.kind.name} (RPC code: ${error.rpcCode ?? 'n/a'})',
      );
    }

    // Traces
    try {
      final trace = await provider.traceTransaction(
        transactionHash: transactionHash,
      );
      print('traceTransaction: ${trace.runtimeType}');
    } on StarknetException catch (error) {
      print(
        'traceTransaction: ${error.kind.name} (RPC code: ${error.rpcCode ?? 'n/a'})',
      );
    }

    try {
      final traces = await provider.traceBlockTransactions(blockId: blockId);
      final traceCount = switch (traces) {
        TraceBlockTransactionsResultTraces(:final value) => value.length,
        TraceBlockTransactionsResultTracesWithInitialReads(:final traces) =>
          traces.length,
      };
      print('traceBlockTransactions: $traceCount traces');
    } on StarknetException catch (error) {
      print(
        'traceBlockTransactions: ${error.kind.name} (RPC code: ${error.rpcCode ?? 'n/a'})',
      );
    }
  } on StarknetException catch (error) {
    print(
      '${error.operation}: ${error.kind.name} (RPC code: ${error.rpcCode ?? 'n/a'})',
    );
  } finally {
    await provider.dispose();
  }
}
```

