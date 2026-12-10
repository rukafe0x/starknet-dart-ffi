# Testing and performance strategy

[Design review](phase-1-design.md) · [Acceptance traceability](phase-1-plan.md)

## Test layers

- **Rust unit and local integration.** Test engine config and URL policy, lossless numeric conversions, safe error mapping, close-state races, task cleanup and queue overflow. Use mock HTTP and a deterministic programmable WS peer for malformed frames and oversized messages, remote errors, ping/close, subscription registration races, cancelled opens, reordered request responses, slow peers and dropped connections. Inject clock/deadlines or use Tokio paused time where appropriate. Test HTTPS/WSS against a trusted local test root and assert rejection for untrusted roots and mismatched hostnames.
- **Dart unit and API.** Test immutable value semantics and binary data, unsigned extremes, exception hierarchy, closure and subscription semantics, pause/resume and idempotent close. Use a fake boundary for deterministic scheduling. Compile a consumer against public exports only and assert no generated or Flutter dependency from the public package.
- **FFI integration.** Verify reproducible generated symbols plus a synchronous metadata call, async success and error, real Rust-generated stream, idle cancellation, opaque identity, safe close racing a request, reinitialization, concurrent Rust calls and resource cleanup. Run standalone Linux JIT and AOT and desktop native loading. Confirm synchronous methods stay bounded under contention and never call network code or block a Flutter UI isolate. Test the actual production delivery mode and also the generated-stream proof fixture if different.
- **Devnet contract.** Start a fresh Linux amd64 digest-pinned container with seed, chain and deterministic block generation. Wait for `starknet_specVersion`, assert exact `0.10.2`, then assert typed chain ID and block number. Subscribe two streams, wait for readiness, use test harness `devnet_createBlock` and correlate received headers with the returned hash and HTTP number. Cancel one, require unsubscribe acknowledgement, create another block with a barrier, and confirm the sibling alone receives it and that the original socket is still reused. Close while idle and verify task cleanup and peer-observed close. Qualify the proposed 0.12.0 image and run the same sequence against 0.11.0 for comparison. Use no Devnet control methods from the public SDK. [Devnet API](https://starknet-io.github.io/starknet-devnet/docs/api) · [Block controls](https://starknet-io.github.io/starknet-devnet/docs/blocks)
- **Platform smoke and examples.** Linux runs the CLI under standalone Dart and as a packaged executable. Windows/macOS build and load the asset. Android runs the Flutter release app on ARM64, records native library and ABI checks, runs a 16 KiB system check and captures background/resume behavior. iOS builds a no-sign device app and Apple Silicon simulator app, inspects Mach-O slices and tries simulator native load when a suitable runtime is available. Record signing as a later prerequisite for physical iOS execution.

For Devnet, use an explicit negotiated subscribe acknowledgement or test-only readiness signal before triggering block creation. A programmable peer provides deterministic evidence for exact message counts and late frames. Liveness checks use bounded deadlines and progress signals, not fixed sleeps. State-reset policy is a fresh container or immutable fixture per test group with isolated ports and parallel job safety.

## Measurable initial limits

- Under a local peer with a 30-second total test deadline, overlap 32 HTTP reads and close a client while at least one is pending. Verify correct distinct results or the documented typed close outcome, then zero pending operations.
- With two subscriptions, observe one WS upgrade. Cancel one while the peer is idle and require the public cancel Future within 2 seconds on the reference Linux runner. Once cancel completes, verify no additional events in that stream after the peer acknowledges a subsequent block on the other stream. If the peer withholds the acknowledgement, verify the close/failure path completes within the configured deadline and leaves zero unresolved subscriptions.
- Drive more than 64 queued headers into one paused stream and demonstrate bounded memory or typed overflow rather than indefinite buffering. Assert at most one outstanding event or pull in the Dart delivery path, overflow cleanup, and successful close. Stress 100 open/subscribe/cancel/close cycles. Use active resource counters and compare steady-state memory with a documented warm-up and tolerance rather than expecting allocator RSS to fall on each cycle.
- Regenerate from a clean checkout with pinned tools. CI requires byte-for-byte identical generated sources after canonical formatting.

## Benchmark design

Use release builds and document commit, toolchain, CPU, OS, ABI, allocator, codec, optimization flags, connection mode and runner. Store runs as structured data under CI artifacts. Run several warm-up and measurement rounds with counts and p50/p95/p99. Keep time and throughput comparisons on equivalent hardware. Report variance and artifact sizes with debug symbols stripped under the same policy. Avoid gating early PRs on shared-runner latency. Establish a baseline first.

| Metric | Method and boundaries |
| --- | --- |
| Sync FFI overhead | Compare a direct Rust no-op/constant function, Dart-only control and Dart-to-Rust sync call across several payload sizes. Report end-to-end, timer overhead and copy/serialization change separately. |
| Async FFI round trip | Compare a Rust immediate future and a Dart-only Future against the equivalent FRB call. Use same payload and track time from ingress to egress in Rust and from egress to completion in Dart where clock alignment is validated. |
| Stream latency and throughput | Instrument Rust enqueue and delivery, Dart receive and application processing. Use sequence numbers and a calibrated common monotonic timing scheme or report independently measured segments. Test steady rate, bursts, pause and resume, and multiple subscriptions. Record overflow count and high-water marks. |
| Memory and cleanup | Measure RSS and live native/Dart allocations with platform-appropriate tools at baseline, cold init, load and quiescence. Track outstanding sockets, tasks, handles and bounded queue occupancy. |
| Engine initialization | Separate process/library load, isolate FRB initialization and creation of the Rust session. Report cold first call and warm repeat. Measure first network connect separately. |
| Native library size | Record stripped file size, packaged size and per-ABI contribution on Linux, Android and iOS, including symbol retention and debug-symbol sidecars where relevant. |
| HTTP latency and concurrency | Use loopback mock and Devnet with warm reusable HTTP connection. Collect Rust provider latency and server timing separately from Dart and FFI processing. Compare concurrency 1, 4, 16, 32 and saturation. Measure cold TCP/TLS separately and avoid treating loopback as production network performance. |

## Phase 2B and 3B write tests

The [write validation plan](write-rpc-validation-plan.md) covers pinned schema fixtures, transport fault injection and send counting, typed FRB tests, isolated signed Devnet fixtures, read regressions, platform packaging checks, and performance measurements. See [recorded results](../validation/phase-2b-3b.md) for the qualified paths and pending target checks.
