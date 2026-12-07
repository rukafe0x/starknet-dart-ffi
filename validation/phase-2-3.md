# Phase 2 and 3 implementation and validation

This milestone extends the same workspace and pins to a typed, HTTP-only provider. The Rust engine owns JSON-RPC, pooled connections, authentication headers, retries, deadlines, and response decoding. FRB carries typed records with binary field elements. The Dart SDK supplies immutable models, asynchronous provider methods, and explicit disposal. [Provider reference](../docs/http-provider.md) · [Architecture decision](../docs/adr/0009-http-rpc-wire-types.md)

## Implementation

- **Phase 2.** Added full-range immutable felts, typed hashes and addresses, block identifiers, calldata, and typed network, block, transaction, receipt, class, state, event, proof, and trace responses.
- **Phase 3.** Added 25 read-only methods through the same reusable transport. Added classification for transport, certificate, HTTP and RPC errors, explicit event paging, bounded retries, and optional exact-version validation.
- Kept the Phase 1 client and example reachable. Added HTTP-only example entry points, a manifest-driven prebuilt hook path, and a development-only loopback TLS fixture. Normalized generated Rust with the pinned workspace formatter before the CI comparison. The production Rust lockfile adds an HTTP-date parser and direct references to existing locked packages. [All 25 methods](../docs/http-rpc-compatibility.md)

## Evidence

- An isolated Linux Dart 3.14.2 consumer passed JIT and relocated AOT against Devnet 0.12.0. The runs read blocks and a mint transaction, retrieved its receipt and status, called the STRK contract, paginated events, and retrieved historical traces. Phase 1's existing WebSocket smoke passed in both modes.
- Devnet returned code 42 for storage proof and code 29 for the synthetic L1 transaction hash. The Windows Dart suite passed successful typed proof and message-status fixtures, plus a legacy class and an L1-handler transaction. These two positive responses use mocks.
- The Windows native-backed Dart suite passed nine tests, including large typed transfer, HTTP limit rejection, retry and deadline behavior, and disposal during a request. Dart static analysis passed for the SDK, examples, tools, and benchmark.
- Eight Linux Rust tests passed, including connection reuse on one TCP socket, filtered state-update serialization, lifecycle, and HTTPS. The TLS test used an ephemeral local CA and verified a successful trusted request, a hostname rejection, and an untrusted-root rejection.
- The six generated FRB files matched by SHA-256 after another pinned generation and formatting run on Windows. The Linux CLI example printed the node version, latest block, transaction and receipt variants, and an event page.
- Android ARM64 release passed the read-only Devnet integration on an x86_64 emulator with ARM64 translation and 4 KiB pages. ADB reverse redirected the fixture traffic to a loopback Devnet. The integration APK passed the 16 KiB ZIP alignment check.
- The Flutter read-only example connected to Devnet, displayed RPC 0.10.2 and its latest block, and disconnected on the same emulator. The example APK had 24,820,926 bytes and passed ZIP alignment. The linked Android Rust library had 13,417,576 bytes, with 16 KiB alignment on all four load segments. The Windows release DLL had 9,019,904 bytes.
- The prebuilt Linux x64 native library had 13,470,192 bytes before optional stripping. An isolated package with no Rust sources and no Cargo or rustup on the consumer PATH rejected a mismatched digest, then passed Devnet in JIT and relocated AOT with the correct digest.
- Rust formatting, Clippy with warnings denied, and the HTTP-only dependency graph passed locally. The HTTP-only engine ran four tests, including TLS. The graph excludes FRB, the WebSocket transport and Starknet node crates.
- The earlier hosted Linux binding drift is addressed by applying the pinned workspace formatter after FRB generation. Hosted CI on these changes, macOS/iOS builds, and Android native ARM64 and 16 KiB runtime validation remain open.

## Performance

An AOT run on WSL Ubuntu 22.04 x64 with Devnet 0.12.0 and Dart 3.14.2 measured the following. These were local loopback measurements, with other builds active on the host. The 20-sample figures describe this run.

- Block number took 2.18 ms median and 2.49 ms p95 through Dart, FFI, Rust and Devnet. Full block reads took 1.76 ms median and 10.14 ms p95. State updates took 1.56 ms median and 2.42 ms p95.
- A paginated event read took 3.00 ms median and 11.77 ms p95 across up to two pages. Concurrent block reads reached 1,489 requests/s with batches of 16.
- A controlled 3,060,035-byte response transferred and converted 45,000 maximum-range felts in one operation. It took 197.72 ms median and 275.33 ms p95, including the mock server, HTTP, Rust decoding, FFI and Dart conversion. Process RSS after the full benchmark was 96,595,968 bytes.
- Synchronous bridge metadata averaged 2.14 µs per call over 10,000 calls. This measures a small FFI operation without HTTP.
- In a separate native Rust loopback run, block number took 354.4 µs median and 576.5 µs p95. Full block reads took 613.8 µs median and 913.9 µs p95, and state updates took 789.6 µs median and 1,305.3 µs p95. Decoding the captured JSON result without networking took 11.8 µs median for a 1,904-byte block result and 6.6 µs median for a 1,006-byte state update. The native and Dart samples ran at different times under different host load.

## Files and follow-up

- Public SDK and type conversion live under [packages/starknet/lib](../packages/starknet/lib).
- Transport, upstream reads and conformance tests live under [sn-engine](../packages/starknet_native/rust/crates/sn-engine).
- Native bindings, bridge model conversion and the asset hook live under [starknet_native](../packages/starknet_native).
- Build and integration commands are in the [workspace guide](../README.md). Open release checks and their context are in the [task list](../docs/TASKS.md) and [handoff](../docs/HANDOFF.md).

## Acceptance status

- **Criteria 1–2.** Phase 1 subscription, cancellation and HTTP reuse passed in the same standalone runs as the new provider. The local binding normalization is verified. The iOS linker diagnosis is still open.
- **Criteria 3–8.** Typed models, felt boundaries, Rust serialization, opaque handles, and private bindings are covered by the workspace tests, code review, and engine dependency graph.
- **Criteria 9–14.** The HTTP and TLS fixtures cover pooled connections, TLS trust and hostname checks, retries, deadlines, structured errors, and disposal. The parallel Dart test and benchmark drive concurrent requests.
- **Criteria 15–20.** All methods have a typed FFI path. The matrix records fixture and Devnet evidence for each method. Paging and a 3 MB response passed. Additional combinations of optional protocol fields and historical variants remain open for conformance testing. [RPC matrix](../docs/http-rpc-compatibility.md)
- **Criteria 21–25.** The standalone CLI and the translated Android release app passed. The normalized bindings reproduced locally. Hosted CI, iOS linkage, and the native ARM64 Android and 16 KiB runtime checks remain open.
- **Criteria 26–30.** Performance and platform artifact sizes are recorded above. The new API surface is read-only HTTP. Workspace setup and continuation details are in the [workspace guide](../README.md) and [latest handoff](../docs/HANDOFF.md).

The next development step is to close the platform and hosted CI gates, then fill the outstanding response-variant fixtures before preparing release-native binaries.
