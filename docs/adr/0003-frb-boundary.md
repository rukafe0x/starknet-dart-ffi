# ADR 0003 · Versioned FRB boundary

**Status** Proposed

Pin Dart FRB, Rust FRB and codegen at 2.13.0. Keep generated bindings private and tracked. Pass bounded binary data, an opaque session handle and stable structured error values. A bridge version function supplies a bounded synchronous smoke call. Async tasks cross through FRB and public Streams own explicit Rust cancellation. Use a credit-gated generated stream after qualification, or use an async pull delivery path when idle cancellation or end-to-end backpressure fails. The generated-stream proof remains a targeted test either way.

Handwritten FFI or ad hoc channels would require ABI, ownership and stream code outside the supported generator. An upstream idle-stream cancellation fix appears in 2.14.0-beta.2, which is a prerelease. Adopt a different FRB release only following a documented comparison and rerun the full boundary suite. [Release history](https://cjycode.com/flutter_rust_bridge/manual/changelog) · [Idle cancellation issue](https://github.com/fzyzcjy/flutter_rust_bridge/pull/3366)
