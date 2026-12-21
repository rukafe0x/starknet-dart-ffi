# Read Methods

Query Starknet through `RpcProvider`. The example restores Devnet and prepares one Counter transaction and a paginated event fixture.

Devnet 0.12.0 returns RPC 42 for the storage proof request and RPC 29 for the synthetic L1 transaction hash used here. The example reports each response and continues.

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

## Complete example

Follow [Getting Started](quickstart.md) to install the workspace tools. Run from the repository root.

```bash
dart run examples/dart_cli/bin/examples/read_methods.dart
```

{{ dart-example:read_methods }}

### Sample output

```text
call: 2
getEvents: indexes 0, 1
...
getStorageProof: Devnet returned RPC 42
```

