# HTTP and HTTPS provider

[RPC coverage and validation](http-rpc-compatibility.md) · [Repository architecture](architecture.md)

## Dart API

Open one `RpcProvider` and share it across concurrent calls. The provider owns an opaque native handle. On disposal Rust cancels outstanding requests and Dart releases the handle. A later operation fails with `FailureKind.closed`. Closing twice shares one disposal Future.

```dart
import 'package:starknet/starknet.dart';

Future<void> inspect(Uri endpoint) async {
  final provider = await RpcProvider.open(RpcProviderOptions(
    url: endpoint,
    verifyRpcVersion: true,
    allowLocalHttp: true, // For a loopback or Android emulator Devnet.
  ));
  try {
    final latest = await provider.blockHashAndNumber();
    final blockId = BlockId.hash(latest.blockHash);
    final filter = EventFilter(fromBlock: blockId, toBlock: blockId);
    final first = await provider.getEvents(filter: filter, chunkSize: 10);
    if (first.continuationToken case final token?) {
      final next = await provider.getEvents(
        filter: filter,
        chunkSize: 10,
        continuationToken: token,
      );
      print(next.events.length);
    }
  } finally {
    await provider.dispose();
  }
}
```

`BlockId.latest`, `BlockId.l1Accepted`, and `BlockId.preConfirmed` reflect RPC 0.10.2. Use `BlockId.number(123)` or `NumberedBlockId(BlockNumber(bigInt))` for a fixed height and `BlockId.hash(BlockHash.fromHex(...))` for a fixed block hash. Proof and block trace methods require a confirmed block. Event filters can use one or multiple addresses and positional key groups. Use each server continuation token verbatim with the same filter.

Read-only contract calls take a `FunctionCall` with a validated contract address, explicit entry-point selector, and felt calldata. The return value is an immutable `List<Felt>`. ABI interpretation is application code. Transactions, receipts, confirmed and pre-confirmed blocks, contract classes, storage proof nodes, and traces use typed variants.

## Prepared transaction submission

| Method | Request | Acknowledgement |
| --- | --- | --- |
| `addInvokeTransaction` | `BroadcastedInvokeTransactionV3` | `transactionHash` |
| `addDeclareTransaction` | `BroadcastedDeclareTransactionV3` with a `SierraClassForSubmission` | `transactionHash` and `classHash` |
| `addDeployAccountTransaction` | `BroadcastedDeployAccountTransactionV3` | `transactionHash` and `contractAddress` |

Each request takes `V3TransactionFields` with the prepared signature, nonce, resource bounds, tip, paymaster data and data availability modes. The constructors represent version 3. Supply already prepared account-specific fields and any invoke proof data. Signatures are ordered felt sequences. For a declaration, omit the ABI with `null` or supply its exact text. The entry-point index supports unsigned 64-bit values. See the [write compatibility matrix](write-rpc-compatibility.md) for the fields and node limitations.

The returned hash can be passed directly to `getTransactionStatus`, `getTransactionByHash`, or `getTransactionReceipt`. The acknowledgement and the subsequent execution outcome are separate. The provider owns no confirmation polling.

`StarknetException.submissionOutcome` distinguishes three ways a write can fail.

- `notSent` means this attempt failed before submission.
- `rejected` means a correlated protocol response rejected the attempt. `submissionRejection` identifies known reasons, including a duplicate.
- `unknown` means the node may have received the request. If you have an independently calculated hash, check on the same network before considering another attempt.

The same connection pool handles reads and writes. The SDK makes one application-level send for a write and never retransmits a possibly dispatched request. A pooled connection can recover a request that has never started sending. Read retry options do not apply to writes. Writes have a separate 16 MiB encoded request limit and two in-flight write slots per provider. The 32-request total native limit and the configured response and deadline limits still apply.

Correlated node errors can carry `submissionRpcDetails` with bounded diagnostic text, structured data and a redaction flag. JSON numbers in this data use `SubmissionRpcNumber.text` to preserve exact precision. The default exception string omits diagnostics. [Outcome and transport design](http-write-provider-design.md)

## Configuration, retry, and errors

- HTTPS is the default. Enable plaintext explicitly for a loopback endpoint or Android emulator host alias. Disallow credentials in URLs and redirects. Custom headers support authentication. The transport keeps header values out of SDK diagnostics.
- The request timeout includes all attempts, response reads, and retry waits. Defaults are a 10-second overall deadline, five-second connect timeout, one attempt, and a 16 MiB body limit. The response limit can be raised to 64 MiB. A provider admits up to 32 concurrent reads.
- Configure up to five attempts. Retry selected connection failures and HTTP 429, 502, 503, or 504. Use exponential backoff with jitter when the response lacks a usable `Retry-After`. Honor both delay seconds and HTTP dates within the overall deadline. Body-read failures and JSON-RPC errors return to the caller. A retried moving block tag can observe a newer block, so pin a hash or number when the result must come from the same block.
- Errors carry a category, operation, optional HTTP status, and signed JSON-RPC code. Known remote errors have safe descriptions. The trace-unavailable status preserves the schema-defined received or rejected value. Read errors omit arbitrary peer text and data. Unknown numeric codes survive conversion to Dart.
- Optional version verification makes an initial `starknet_specVersion` call and requires exactly RPC 0.10.2. Structured retry diagnostics expose attempt number, category, and status without including endpoints or headers.

## Engine and FFI representation

`ReadProvider` owns one Reqwest client and one upstream JSON-RPC provider. The Phase 1 session reuses that HTTP implementation and adds its existing WebSocket manager. The Rust engine also builds without its `ws` feature. The distributed native workspace keeps that feature for Phase 1 compatibility. The public `RpcProvider` exposes HTTP reads and the three v3 submission operations.

Rust uses upstream request and response codecs. The FFI bridge maps each response into typed records with binary felt values, full-width numbers, and tagged variants. The public Dart classes wrap those records as immutable values. No full response crosses FFI as JSON. [Bridge representation ADR](adr/0009-http-rpc-wire-types.md)

## Distribution and testing

- The source hook builds the Rust workspace with the locked manifest. A staged package can include `prebuilt/manifest.json` with per-target SHA-256 digests. The hook selects a bundled dynamic library for the target, checks its digest before bundling, and retains the same FRB asset ID. The Dart binding initialization checks the native codegen hash. [Packaging ADR](adr/0005-native-packaging.md)
- Run `bash validation/devnet.sh 0.12.0 bash tool/standalone.sh` for the source-based standalone SDK, both JIT and relocated AOT, and the benchmarks. Run `bash validation/devnet.sh 0.12.0 bash tool/prebuilt_consumer.sh` for an isolated Linux x64 package containing a checked binary and no Rust sources. That consumer runs with Rust and Cargo removed from its `PATH`.
- Devnet's local faucet and block creation are confined to the test fixture. A Devnet RPC error for a proof or synthetic L1 transaction hash is separate from a successful typed decode on a controlled fixture. [Validation notes](../validation/README.md)

## Estimation and signing

The public `FeeProvider` extension supports `estimateFee`, `estimateMessageFee` and `simulateTransactions`. Supply `EstimatableTransactionV3` values to evaluate query versions. Submission accepts only the concrete broadcast types. [Transaction engine examples and recovery](pre-phase-5.md)
