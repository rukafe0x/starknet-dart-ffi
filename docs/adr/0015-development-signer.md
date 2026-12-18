# Development signer and signature encoding

Accepted for the pre-Phase 5 implementation on 17 December 2026.

Borrow asynchronous signers. Carry tagged variable-length signatures to a caller-provided encoder because the account contract determines the calldata. Keep generated keys in opaque Rust handles. The development signer uses OS randomness for keys and upstream deterministic signing. Implicit key storage and universal two-felt encoding would couple future signers to a specific account. See [security limits](../security-design.md).

[Implementation and acceptance criteria](../pre-phase-5.md)
