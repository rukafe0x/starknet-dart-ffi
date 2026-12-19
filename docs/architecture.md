# Architecture specification

Phase 2 and 3 add the HTTP-only `RpcProvider` to the existing Dart package. The Rust `ReadProvider` owns shared HTTP transport and public reads. The existing Phase 1 client still adds its WebSocket manager. See the [HTTP provider reference](http-provider.md) for configuration, response types, lifecycle and current validation.

Phases 2B and 3B add three prepared v3 submission methods on the same HTTP provider, with typed inputs and a dedicated write egress policy. [Write design](http-write-provider-design.md) · [Implementation plan](phase-2b-3b-plan.md)

[Design review](phase-1-design.md) · [Decisions](adr/README.md)

## Components and dependencies

```mermaid
flowchart TD
    App[Flutter app or Dart CLI] --> SDK[Public Dart starknet package]
    SDK --> Binding[Internal starknet_native adapter]
    Binding --> FRB[Generated FRB Dart and Rust bindings]
    FRB --> Bridge[Rust FFI bridge]
    Bridge --> Engine[Independent sn-engine crate]
    Engine --> Provider[Software Mansion HTTP provider and Starknet types]
    Engine --> Socket[Rust WebSocket transport]
    Provider --> Network[Starknet node or Devnet]
    Socket --> Network
```

- `starknet` owns public interfaces, DTOs, Futures, Streams, exceptions, validation of Dart API usage and app lifecycle entry points. The CLI and Flutter example choose endpoints and drive lifecycle through the same package. The Flutter example owns the platform observer.
- `starknet_native` owns library loading, per-isolate FRB initialization, private generated bindings, value conversion and cancellation forwarding. Generated types never appear in public declarations. The Rust bridge converts wire values and hands off to the engine. FRB stays out of the engine dependency graph.
- `sn-engine` owns configuration, protocol adaptation, a reusable HTTP provider, the session and its native tasks, cancellation and errors. Keep `session`, `http`, `ws`, `types` and `error` as modules in one crate. Keep upstream concrete types behind crate-private adapters and use engine-owned DTOs at its Rust API. A future signer backend with independent security ownership, licensing, dependencies or release cadence can justify a separate crate. Create other crates only when evidenced by independent consumers or stable boundaries.

## Public API proposal

| Operation | Return value | Behavior |
| --- | --- | --- |
| `StarknetSdk.initialize()` | `Future<void>` | Loads the native asset and initializes the bridge once per Dart isolate. Does not need a provider or network. |
| `StarknetSdk.bridgeVersion()` | `String` | Synchronous bridge smoke call after SDK initialization. Immutable metadata and bounded execution. |
| `StarknetClient.open(ProviderOptions)` | `Future<StarknetClient>` | Initializes library once per isolate and opens an engine session. Validates endpoint policy. Network connections are lazy. |
| `client.specVersion()` | `Future<RpcVersion>` | Returns the server's parsed version, preserving components and any suffix. Compatibility policy is separate from version reporting. |
| `client.chainId()` | `Future<ChainId>` | Canonical 32-byte, big-endian field element with value equality. Text formatting is explicit. |
| `client.blockNumber()` | `Future<BigInt>` | Preserves the full Rust `u64` range. The bridge preserves it losslessly, for example through tested FRB unsigned conversion or fixed eight-byte encoding. |
| `client.newHeads()` | `Stream<BlockHeader>` | Cold, single-listener subscription per stream. Multiple streams may share the session socket. |
| `client.connectionStates` | `Stream<ConnectionState>` | Initial state and typed transitions. Keep only the latest state for paused listeners. |
| `client.disconnectWebSocket()` / `client.close()` | `Future<void>` | Disconnect closes WS and current subscriptions while leaving the reusable HTTP provider available. Close shuts down the whole session. |

`BlockHeader` starts with block number, hash, parent hash and timestamp in Unix seconds. Extend the engine model when callers need other fields. Rust validates numeric ranges and converts protocol encodings once. Use typed byte buffers at the bridge with explicit ownership and immutable public values. Measure copies before selecting a zero-copy codec. Start with one Dart isolate per client. Different isolates can create independent clients.

Represent failures with a stable discriminated wire result or generated typed `Result` where verified. Preserve error kind, operation and optional safe RPC numeric code. Public exceptions cover invalid configuration, disposed session, deadline, transport/TLS, remote RPC failure, malformed response, stream overflow and unexpected disconnect. Represent unknown native codes as a safe generic exception. Keep raw response data, URLs containing credentials, backtraces and Rust error strings out of the public wire payload. Treat FRB initialization or unexpected failures as a separate bridge error.

## Runtime and lifecycle

FRB's native `SimpleAsyncRuntime` wraps `tokio::runtime::Runtime::new()` and schedules future calls there. `Runtime::new()` enables compiled I/O and time drivers. The engine enables the Tokio features it needs through Cargo feature unification and accepts a caller-owned handle, or captures `Handle::try_current()` during async construction with a typed failure if absent. Native Rust callers and tests can supply a runtime without FRB. A session owns cancellation tokens, task handles and transport instances. It never owns or shuts down the host runtime. Test executor behavior on the exact locked graph, including timers and sockets running after the FFI call returns. [FRB runtime source](https://github.com/fzyzcjy/flutter_rust_bridge/blob/v2.13.0/frb_rust/src/rust_async/io.rs) · [Tokio runtime](https://docs.rs/tokio/latest/tokio/runtime/struct.Runtime.html#method.new)

Use an opaque `Arc`-backed bridge handle. Copy the shared reference into each async operation, then release any FRB or engine lock before awaiting network I/O. Sync calls may only read immutable values. Initialization is single-flight per isolate and retries only after a failed initialization state is fully released. A process-level FRB executor may outlive any session. Dart keeps a shared close future. Rust transitions `Open → Closing → Closed` once and makes both new and stale calls fail predictably. Closing cancels requests and subscriptions, sends a close frame when possible, and joins supervised tasks within a deadline. On expiry abort and await remaining tasks, close the transport and return a typed error. Create a distinct session owner for the externally held handle. Spawned tasks hold only the shared state or cancellation token, so a worker cannot keep its own session owner alive. Rust Drop/finalizers provide best-effort local cancellation for forgotten handles and never wait for network cleanup. Explicit close is the resource release contract.

```mermaid
sequenceDiagram
    participant D as Public Dart SDK
    participant F as FRB adapter
    participant E as Rust session
    participant N as Devnet
    D->>F: Initialize and open
    F->>E: Create session on caller runtime
    D->>F: specVersion, chainId, blockNumber
    F->>E: Concurrent calls on same handle
    E->>N: HTTP requests on reused provider
    N-->>E: RPC results
    E-->>D: Typed results through FRB
    D->>F: Listen to newHeads
    F->>E: Start subscription and attach delivery
    E->>N: WS subscribe and receive subscription ID
    N-->>E: New header notification
    E-->>D: Typed header through FRB
    D->>F: Cancel subscription
    F->>E: Explicit cancel with acknowledgement
    E->>N: Unsubscribe by remote ID
    E-->>D: Cancellation completed or typed failure
    D->>E: Close session through FRB
    E->>N: Close WebSocket and join tasks
```

## HTTP

One `JsonRpcClient<HttpTransport>` per session, backed by a reusable Reqwest client with connection pooling, timeouts and configured TLS. Use the upstream `Provider` methods `spec_version`, `chain_id` and `block_number`. Wrap them in a small internal adapter and a bounded concurrency permit with a deadline. Close and cancellation take precedence over new admissions. Keep transport endpoints and headers in Rust after initialization. Future batched calls may cross once for several logical requests after measurement. [Provider API](https://docs.rs/starknet-rust/latest/starknet_rust/providers/trait.Provider.html) · [Release HTTP transport](https://github.com/software-mansion/starknet-rust/blob/60f1959c98ad08f5da54b16d3faea59699408007/starknet-rust-providers/src/jsonrpc/transports/http.rs)

Propose a pinned WebPKI root set for both HTTPS and WSS in Phase 1, with explicit test roots in fixtures and ordinary hostname and chain validation. Use Reqwest's explicit root configuration and inject the client through `HttpTransport::new_with_client`. Qualify the TLS strategy on Android release, where Reqwest's default platform verifier would require separate JVM initialization. Platform or enterprise roots can be a future configuration option. [Reqwest root configuration](https://docs.rs/reqwest/latest/reqwest/struct.ClientBuilder.html#method.tls_certs_only) · [Android platform verifier](https://github.com/rustls/rustls-platform-verifier#android)

## Cairo contracts and typed messages

Phase 6 keeps ABI parsing, Cairo serialization, event decoding and message hashing in the independent Rust engine. The bridge borrows an immutable ABI handle and reuses the native asset. The public contract borrows a provider and optional account. Writes use the account's existing nonce, submission and receipt lifecycle.

Typed-message signing and its account-specific signature encoder are optional capabilities. SNIP-9 v2 uses revision 1 with already resolved call selectors. The Rust engine binds those selectors to the verified OpenZeppelin schema. Generic SNIP-12 hashing reuses the pinned upstream encoder.

## Persistent WebSocket

Use separate configurable HTTP and WS URLs. One lazy connection per session, serialized connection establishment and one supervised task group that lives across FFI calls. The protocol layer correlates request IDs and routes server subscription IDs to local subscription IDs. Store descriptors independent of server IDs and a connection generation. Use the 0.10.2 `starknet_subscribeNewHeads`, `starknet_subscriptionNewHeads` and `starknet_unsubscribe` messages and upstream types where available. Register the remote ID before dispatching subsequent frames. If cancellation wins before the subscribe reply, unsubscribe on late acknowledgement or close the connection on timeout. Handle server Close, Ping/Pong and a read/heartbeat timeout in the transport. [RPC WebSocket schema](https://raw.githubusercontent.com/starkware-libs/starknet-specs/v0.10.2/api/starknet_ws_api.json)

Proposed initial limits are 32 in-flight HTTP calls per session, 16 subscriptions, a 32-command queue, 64 queued headers per subscription, and a 1 MiB WS message limit. Tune with tests. Route control and cancellation through a path that remains available when a data queue is full. On data overflow terminate the affected subscription with a typed overflow and request unsubscribe. Close the socket if remote state cannot be reconciled. Keep sibling subscriptions active when the failed subscription can be isolated. Apply backpressure at the Dart boundary as well. Use one outstanding credit per stream, with acknowledgement after delivery and pause respected, or one outstanding pull. Plain `StreamSink.add` acceptance does not prove the Dart consumer has drained its queue.

FRB generated streaming stays behind a native subscription handle and an explicit, idempotent cancel call. Public `StreamSubscription.cancel()` first cancels and joins the Rust producer, which releases the sink, and then completes local listener cleanup. It suppresses delivery as soon as cancellation starts. Repeated cancellation shares the same completion. It can finish while the socket is silent. Stop accepting events for the local subscription before awaiting server acknowledgement. If the pinned FRB idle stream cannot be safely closed, an internal `nextEvent(handle)` Future drives the same public Stream while a separate cancel call wakes the receive. Retain a generated-stream interoperability test with an actively controlled sink and explicit cancellation. [FRB stream guide](https://cjycode.com/flutter_rust_bridge/guides/types/translatable/stream) · [Idle cancellation fix](https://github.com/fzyzcjy/flutter_rust_bridge/pull/3366)

`Idle → Connecting → Connected → Disconnecting → Idle` is the successful connection cycle. Unexpected close emits `Disconnected` with a typed reason and terminates current streams in Phase 1. A later explicit subscription can open a new generation. Future recovery can add `Reconnecting`, resubscribe from saved descriptors, backfill from block number/hash checkpoints, deduplicate by canonical headers, and surface a reorg/rewind or a gap. Keep protocol-neutral session concepts separate from the Tokio socket adapter so a future WASM/browser transport can account for different socket and timer capabilities.

Flutter can explicitly disconnect on backgrounding as app policy permits. On resume it refreshes HTTP state and deliberately creates a new stream. Timer and heartbeat progress may stop during OS suspension and lifecycle callbacks may be skipped. A dead socket is detected on subsequent I/O or heartbeat. iOS and Android receive no background-service entitlement in Phase 1. [Flutter lifecycle](https://api.flutter.dev/flutter/dart-ui/AppLifecycleState.html)
