# Phase 1 implementation plan

The older Devnet comparison below records the initial qualification plan. [Active Devnet test instructions](../validation/README.md#provider-and-devnet)

[Design review](phase-1-design.md) · [Testing strategy](testing-strategy.md) · [CI/CD](ci-cd-design.md)

Estimates are focused engineer-days and exclude approvals, device provisioning and waiting for runner capacity. Large items carry integration or platform uncertainty. All tasks require design approval before work begins. Tasks 1–3 use isolated disposable fixtures. Production package work starts at task 4 after the applicable fixture gates pass.

| Order | Task and dependencies | Complexity | Exit evidence and primary risk |
| --- | --- | --- | --- |
| 1 | Resolve exact inputs and qualify native packaging. | Large, 3–5 days | Reproduce clean standalone Dart JIT and CLI AOT from packed sources, then Android ARM64 release loading. Begin iOS device and simulator linking at the same time. Record archive checksums, native asset ID, loader strategy, ABI/ELF checks, target dependency tree and any supported generator change. Risk is compiled assets that default FRB code cannot locate. |
| 2 | Qualify the FRB lifecycle and runtime with a minimal fixture. Runs alongside task 1. | Medium, 2–3 days | Verify shared Tokio I/O/timers and task lifetime, a sync call, async call, typed result, controllable generated stream, idle cancel, opaque handle, repeated init/close and concurrent calls. Exercise a one-credit or pull delivery fallback. Risk is hung Dart cancellation or native task leaks. |
| 3 | Qualify upstream client graph, Devnet versions and WS contract. Runs alongside tasks 1 and 2. | Medium, 2–3 days | Resolve pinned crates, inspect feature graphs and release sources, and reject Devnet/node dependencies. Verify proposed 0.12.0 and fallback 0.11.0 on separate digest-pinned containers. Record methods, header shape, unsubscribe result and close. Review the exact WS client source and demonstrate bounded failure with a fixture. Risk is unbounded upstream queues or Devnet schema drift. |
| 4 | Initialize production workspaces and CI scaffold after tasks 1–3. | Small, 1–2 days | Cargo/Dart workspaces, pins, root pub lock, distributable Rust lock, SDK archive hashes, ignores, docs and generated artifact policy. Clean resolution and builds work from the expected entry points. Risk is a publish layout that only works in the workspace. |
| 5 | Implement independent engine and HTTP proof after task 4. | Medium, 2–3 days | Standalone engine tests prove runtime independence, one reusable provider and typed HTTP reads with deadlines and cancellation. Compile client-only package using `--locked` and inspect graph. Risk is mobile TLS/linker feature drift. |
| 6 | Implement Rust session's WS proof after tasks 3–4. Shares task 5's agreed session interface. | Large, 3–5 days | One persistent connection for two subscriptions. Typed headers, heartbeat, subscription ACK/cancel, explicit close, bounded queues, peer failure and task joins. Validate with a scripted peer controlling event races and with Devnet. |
| 7 | Implement FFI adapter and public Dart SDK after tasks 2 and 4. Develop against a scripted engine boundary while tasks 5–6 progress. | Large, 3–5 days | Private generated types, reproducible codegen, sync and async wiring, typed failures, stream and cancellation, opaque handles, public API tests. Run Dart tests against real engine once tasks 5–6 land. Risk is unhandled disposal or accidental leakage of wire types. |
| 8 | Integrate both examples after tasks 5–7. | Medium, 2–3 days | CLI prints typed HTTP results and one new header then closes using `try/finally`. Flutter app exposes connect, read and subscribe/stop, with lifecycle refresh and cleanup. Execute CLI on Linux and Flutter release on ARM64 Android. Build iOS device and simulator native code. |
| 9 | Harden gates, benchmark and complete docs after tasks 4–8. | Medium, 2–4 days | Required PR checks green, Windows/macOS build and smoke evidence, release example evidence, reproducibility check and benchmark baseline with environment and variation reported. Archive release-gate run IDs and adjust docs/ADRs with real results. |

## Acceptance traceability

1. Tasks 4 and 9 cover initialized workspaces, exact toolchain pins, green CI and complete architecture and development docs (criteria 1–2 and 24–25).
2. Tasks 5 and 7 cover the independently compiled engine, successfully compiled FFI bridge, synchronous and asynchronous calls, Rust-generated stream, cancellation, opaque handles, native disposal, typed errors, concurrent native requests and binding reproducibility (criteria 3–12 and 23).
3. Tasks 5–7 cover typed spec version, chain ID and block number, Rust-owned persistent WebSocket, new headers in a Dart stream and remote subscription cancellation (criteria 13–18).
4. Tasks 8–9 cover standalone CLI operation, real ARM64 Android release execution, iOS device and simulator build validation and Linux native integration (criteria 19–22).

Additional measurable release gates are one WS upgrade for two subscriptions, no events after completed `cancel()`, retained operation of the sibling subscription, zero active sessions/subscriptions/tasks after closing, one runtime used for a bridged session, deterministic tested capacity ceilings, and no FRB import in the engine's normal/build dependency graph. Preserve a fresh Linux CLI AOT artifact test from an unpacked native package with no project-relative loader paths. Verify Android ARM64 release against local Devnet and retain a test result plus ABI and page-alignment output. [Testing thresholds](testing-strategy.md)

## Decisions at the validation gate

- Approve the tested packaging path only when a clean Dart and Android release consumer both load and invoke the same API. Treat iOS build failures as early release blockers and establish a passing device/simulator path before the Phase 1 release candidate.
- Qualify the proposed Devnet 0.12.0 baseline by requiring exact `0.10.2` from the pinned image and a passing HTTP and WebSocket suite. Fall back to 0.11.0 if live qualification fails and it passes the same suite.
- Prefer stable FRB 2.13.0 with explicit cancellation. If the push path still fails, use the bounded pull adapter. Reconsider the pin only if the required generated-stream proof cannot pass or the loader is incompatible with both supported paths. Record any proposed change and evidence for review.
- Use the focused Software Mansion client crates if the locked graph builds. Accept an upstream WS client only with tested end-to-end bounds and shutdown. Otherwise qualify the bounded Rust adapter. Record platform, regressions and accepted trade-offs in the relevant ADRs.
