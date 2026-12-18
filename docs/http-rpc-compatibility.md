# HTTP RPC compatibility

The target is RPC 0.10.2 for every row. This audit compares the tagged OpenRPC method definitions with the published `starknet-rust-providers` and `starknet-rust-core` 0.20.1 sources and the Phase 1 implementation. Devnet 0.12.0 is the primary integration target. Each row distinguishes Devnet evidence from upstream API availability. [Core spec](https://github.com/starkware-libs/starknet-specs/blob/v0.10.2/api/starknet_api_openrpc.json) · [Trace spec](https://github.com/starkware-libs/starknet-specs/blob/v0.10.2/api/starknet_trace_api_openrpc.json) · [Upstream source](https://github.com/software-mansion/starknet-rust/tree/60f1959c98ad08f5da54b16d3faea59699408007)

Melos reports each of the 25 read methods, three write methods and three estimation and simulation methods as a named Dart test. Run `dart run melos run test` for the mock and live HTTP suites, or run `test:read` and `test:write` separately. The read suite uses fixture data anchored to Counter and mint blocks. Storage proof and L1 message-status have live error cases and positive mock cases. [Setup and commands](../validation/devnet-contracts.md#run-the-http-json-rpc-tests)

## Fees and simulation

| RPC 0.10.2 method | Public API | Evidence on Devnet 0.12.0 |
| --- | --- | --- |
| `starknet_estimateFee` | `FeeProvider.estimateFee` | Signed v3 query, positive FRI estimate |
| `starknet_estimateMessageFee` | `FeeProvider.estimateMessageFee` | L1 handler, WEI |
| `starknet_simulateTransactions` | `FeeProvider.simulateTransactions` | Signed query and signed preflight. Initial reads also covered by mock. |

The 0.20.1 provider supplies message estimation. The engine uses typed prepared requests for the other two methods to preserve write fields. Query versions stay inside estimation and simulation. See [engine tests](../validation/pre-phase-5.md).

## Read methods

| Group | RPC method | Upstream support | Rust request → response | Dart method → result | FFI | Unit | Devnet 0.12.0 | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A | `starknet_specVersion` | Supported | `SpecVersionRequest` → `String` | `specVersion` → `RpcVersion` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| A | `starknet_chainId` | Supported | `ChainIdRequest` → `Felt` | `chainId` → `ChainId` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| A | `starknet_blockNumber` | Supported | `BlockNumberRequest` → `u64` | `blockNumber` → `BigInt` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| A | `starknet_blockHashAndNumber` | Supported | `BlockHashAndNumberRequest` → `BlockHashAndNumber` | `blockHashAndNumber` → `BlockHashAndNumber` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| A | `starknet_syncing` | Supported | `SyncingRequest` → `SyncStatusType` | `syncing` → `SyncStatusType` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| B | `starknet_getBlockWithTxHashes` | Supported | `GetBlockWithTxHashesRequest` → `MaybePreConfirmedBlockWithTxHashes` | `getBlockWithTxHashes` → `MaybePreConfirmedBlockWithTxHashes` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| B | `starknet_getBlockWithTxs` | Supported | `GetBlockWithTxsRequest` → `MaybePreConfirmedBlockWithTxs` | `getBlockWithTxs` → `MaybePreConfirmedBlockWithTxs` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| B | `starknet_getBlockWithReceipts` | Supported | `GetBlockWithReceiptsRequest` → `MaybePreConfirmedBlockWithReceipts` | `getBlockWithReceipts` → `MaybePreConfirmedBlockWithReceipts` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| B | `starknet_getBlockTransactionCount` | Supported | `GetBlockTransactionCountRequest` → `u64` | `getBlockTransactionCount` → `BigInt` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| B | `starknet_getStateUpdate` | Partial · request struct supports address filtering, Provider convenience method omits it | `GetStateUpdateRequest` → `MaybePreConfirmedStateUpdate` | `getStateUpdate` → `MaybePreConfirmedStateUpdate` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| C | `starknet_getTransactionByHash` | Supported | `GetTransactionByHashRequest` → `Transaction` | `getTransactionByHash` → `Transaction` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| C | `starknet_getTransactionByBlockIdAndIndex` | Supported | `GetTransactionByBlockIdAndIndexRequest` → `Transaction` | `getTransactionByBlockIdAndIndex` → `Transaction` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| C | `starknet_getTransactionReceipt` | Supported | `GetTransactionReceiptRequest` → `TransactionReceiptWithBlockInfo` | `getTransactionReceipt` → `TransactionReceiptWithBlockInfo` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| C | `starknet_getTransactionStatus` | Supported | `GetTransactionStatusRequest` → `TransactionStatus` | `getTransactionStatus` → `TransactionStatus` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| C | `starknet_getMessagesStatus` | Supported | `GetMessagesStatusRequest` → `Vec<MessageStatus>` | `getMessagesStatus` → `List<MessageStatus>` | Implemented | FFI fixture pass | RPC 29 on synthetic L1 hash | Implemented |
| D | `starknet_getStorageAt` | Supported | `GetStorageAtRequest` → `GetStorageAtResult` | `getStorageAt` → `GetStorageAtResult` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| D | `starknet_getClass` | Supported | `GetClassRequest` → `ContractClass` | `getClass` → `ContractClass` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| D | `starknet_getClassHashAt` | Supported | `GetClassHashAtRequest` → `Felt` | `getClassHashAt` → `ClassHash` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| D | `starknet_getClassAt` | Supported | `GetClassAtRequest` → `ContractClass` | `getClassAt` → `ContractClass` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| D | `starknet_getNonce` | Supported | `GetNonceRequest` → `Felt` | `getNonce` → `Nonce` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| D | `starknet_call` | Supported | `CallRequest` → `Vec<Felt>` | `call` → `List<Felt>` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| E | `starknet_getEvents` | Supported | `GetEventsRequest` → `EventsPage` | `getEvents` → `EventsPage` | Implemented | FFI fixture pass | JIT and AOT pass | Implemented |
| E | `starknet_getStorageProof` | Supported | `GetStorageProofRequest` → `StorageProof` | `getStorageProof` → `StorageProof` | Implemented | FFI fixture pass | RPC 42 from Devnet | Implemented |
| F | `starknet_traceTransaction` | Supported | `TraceTransactionRequest` → `TransactionTrace` | `traceTransaction` → `TransactionTrace` | Implemented | Live fixture only | JIT and AOT pass | Implemented |
| F | `starknet_traceBlockTransactions` | Supported | `TraceBlockTransactionsRequest` → `TraceBlockTransactionsResult` | `traceBlockTransactions` → `TraceBlockTransactionsResult` | Implemented | Live fixture only | JIT and AOT pass | Implemented |

The general block ID accepts a hash, number, or the `latest`, `l1_accepted`, and `pre_confirmed` tags. Proof and block trace requests take a confirmed block ID and exclude `pre_confirmed`. The trace API also specifies an optional initial-reads response for `traceBlockTransactions`. Transaction and storage reads can request optional response fields through the flags defined in the pinned schema.

The Phase 1 hosted Linux job stopped at binding import ordering. The generator script now formats generated Rust, with local reproduction evidence. Hosted CI and the iOS native linker diagnosis remain open. The build hook supports source and checksum-verified prebuilt assets. Isolated no-Rust consumption passed for the Linux x64 prebuilt, with more targets pending. [Current state](CURRENT_STATE.md) · [Packaging ADR](adr/0005-native-packaging.md)

## Write methods

| RPC 0.10.2 method | Version | Upstream representation | SDK status |
| --- | --- | --- | --- |
| `starknet_addInvokeTransaction` | 3 | Full typed request and result, including optional invoke proof fields | Implemented, signed Devnet pass |
| `starknet_addDeclareTransaction` | 3 | SDK adapter preserves omitted ABI. Entry-point indexes fit u64. | Implemented, signed Devnet pass with ABI |
| `starknet_addDeployAccountTransaction` | 3 | Full typed request and result | Implemented, signed Devnet pass |

See the [write compatibility matrix](write-rpc-compatibility.md) for named parameters, field types and error codes, and the [validation record](../validation/phase-2b-3b.md) for the signed runs and outstanding verification.
