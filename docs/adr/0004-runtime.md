# ADR 0004 · Caller-owned runtime

**Status** Proposed

FRB native async calls already use `SimpleAsyncRuntime`, which wraps a Tokio runtime. Let the bridge start and supervise engine tasks on that executor. Standalone applications and tests provide another caller-owned Tokio runtime in their own process context. Build `sn-engine` without FRB and keep socket drivers, task handles, cancellations and deadlines scoped to an engine session. Shutdown stops and joins those tasks. The caller controls executor lifetime.

A per-engine runtime or synchronous `block_on` would complicate cancellation, runtime destruction, thread ownership and I/O context. Validate socket and timer drivers and task survival across FFI returns. Revisit the hosting decision only if the pinned executor is incompatible or profiling shows a sustained capacity problem. [Native runtime source](https://github.com/fzyzcjy/flutter_rust_bridge/blob/v2.13.0/frb_rust/src/rust_async/io.rs)
