# Testing strategy

[Design review](phase-1-design.md) · [Acceptance traceability](phase-1-plan.md)

## Test layers

- **Rust unit and local integration.** Test engine config and URL policy, lossless numeric conversions, safe error mapping, close-state races, task cleanup and queue overflow. Use mock HTTP and a deterministic programmable WS peer for malformed frames and oversized messages, remote errors, ping/close, subscription registration races, cancelled opens, reordered request responses, slow peers and dropped connections. Inject clock/deadlines or use Tokio paused time where appropriate. Test HTTPS/WSS against a trusted local test root and assert rejection for untrusted roots and mismatched hostnames.
- **Dart unit and API.** Test immutable value semantics and binary data, unsigned extremes, exception hierarchy, closure and subscription semantics, pause/resume and idempotent close. Use a fake boundary for deterministic scheduling. Compile a consumer against public exports only and assert no generated or Flutter dependency from the public package.
- **FFI integration.** Verify reproducible generated symbols plus a synchronous metadata call, async success and error, real Rust-generated stream, idle cancellation, opaque identity, safe close racing a request, reinitialization, concurrent Rust calls and resource cleanup. Run standalone Linux JIT and AOT and desktop native loading. Confirm synchronous methods stay bounded under contention and never call network code or block a Flutter UI isolate. Test the actual production delivery mode and also the generated-stream proof fixture if different.
- **Devnet contract.** Start a fresh Linux amd64 digest-pinned Devnet 0.12.0 container with seed, chain and deterministic block generation. Wait for `starknet_specVersion`, assert exact `0.10.2`, then assert typed chain ID and block number. Subscribe two streams, wait for readiness, use test harness `devnet_createBlock` and correlate received headers with the returned hash and HTTP number. Cancel one, require unsubscribe acknowledgement, create another block with a barrier, and confirm the sibling alone receives it and that the original socket is still reused. Close while idle and verify task cleanup and peer-observed close. Devnet control methods are used by the harness. [Devnet API](https://starknet-io.github.io/starknet-devnet/docs/api) · [Block controls](https://starknet-io.github.io/starknet-devnet/docs/blocks)
- **Platform smoke and examples.** Linux runs the CLI under standalone Dart and as a packaged executable. Windows/macOS build and load the asset. Android runs the Flutter release app on ARM64, records native library and ABI checks, runs a 16 KiB system check and captures background/resume behavior. iOS builds a no-sign device app and Apple Silicon simulator app, inspects Mach-O slices and tries simulator native load when a suitable runtime is available. Record signing as a later prerequisite for physical iOS execution.

For Devnet, use an explicit negotiated subscribe acknowledgement or test-only readiness signal before triggering block creation. A programmable peer provides deterministic evidence for exact message counts and late frames. Liveness checks use bounded deadlines and progress signals, not fixed sleeps. State-reset policy is a fresh container or immutable fixture per test group with isolated ports and parallel job safety.

## Functional boundary checks

- Close the client while a local HTTP request is pending. Verify the documented typed outcome and cleanup.
- With two subscriptions, observe one WS upgrade. Cancel one while the peer is idle and require the public cancel Future within 2 seconds on the reference Linux runner. Once cancel completes, verify no additional events in that stream after the peer acknowledges a subsequent block on the other stream. If the peer withholds the acknowledgement, verify the close/failure path completes within the configured deadline and leaves zero unresolved subscriptions.
- Fill a paused subscription queue to its configured limit and assert typed overflow, cleanup and continued delivery to its sibling.
- Regenerate from a clean checkout with pinned tools. CI requires byte-for-byte identical generated sources after canonical formatting.

## Phase 2B and 3B write tests

The [write validation plan](write-rpc-validation-plan.md) covers pinned schema fixtures, transport fault injection and send counting, typed FRB tests, isolated signed Devnet fixtures, read regressions, and platform packaging checks. See [recorded results](../validation/phase-2b-3b.md) for the qualified paths and pending target checks.
