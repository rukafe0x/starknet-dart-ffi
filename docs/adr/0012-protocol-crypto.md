# Protocol types and Rust cryptography

Accepted for the pre-Phase 5 implementation on 17 December 2026.

Retain `starknet → starknet_native → sn-engine → starknet-rust`. A third provider package would require sharing the same types, native artifacts and release coordination. Selective Dart exports reduce the visible API but do not shrink the native library. Revisit extraction if independent consumers need distinct build features. Use exact Dart integers for Cairo limbs and validated binary felts at the bridge. Packed hash batches amortize async calls. Use the locked upstream primitives instead of maintaining a second cryptographic implementation.

[Implementation and acceptance criteria](../pre-phase-5.md)
