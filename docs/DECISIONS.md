# Decision index

Use the [architecture decision records](adr/README.md) for rationale, alternatives, and status. Keep new decisions and meaningful rejected approaches in the relevant ADR and update this index when its navigation changes.

- [Rust-first architecture](adr/0001-rust-first.md), [focused upstream client crates](adr/0002-upstream-starknet.md), and [runtime ownership](adr/0004-runtime.md) describe the independent engine and dependency direction.
- [FRB boundary](adr/0003-frb-boundary.md), [native packaging](adr/0005-native-packaging.md), and [Dart package organization](adr/0006-dart-packages.md) explain the opaque bridge, native asset loader, and package split.
- [Rust-owned networking](adr/0007-networking.md) records the decision to retain upstream protocol types and use bounded WebSocket transport. Use the [execution evidence](../validation/README.md) for Devnet results.
- [Cryptographic agility](adr/0008-cryptographic-agility.md) preserves room for later signer and account designs.
- [Typed HTTP bridge records and binary felts](adr/0009-http-rpc-wire-types.md) documents the Phase 2 and 3 response representation.
- [HTTP write submission](adr/0010-http-write-submission.md) records the write egress and outcome policy, the omitted-ABI adapter and the native artifact approach for Phase 2B and 3B.
- [Shared Devnet dump](adr/0011-devnet-dump.md) explains archive requirements, isolation and fixture regeneration.

For an experiment, record what was tried, the observed result, and the reason the project kept or rejected that approach. Keep routine test output with validation evidence.

## Pre-Phase 5 decisions

12. [Protocol types and Rust cryptography](adr/0012-protocol-crypto.md)
13. [Query versions and fee simulation](adr/0013-fee-query.md)
14. [Canonical transaction preparation](adr/0014-canonical-preparation.md)
15. [Development signer and signature encoding](adr/0015-development-signer.md)
16. [Nonce coordination and recovery](adr/0016-nonce-recovery.md)
17. [Independent SDK qualification](adr/0017-qualification.md)
- [Signed provider fixtures](adr/0018-signed-fixtures.md)
- [SDK-driven fixture deployment](adr/0019-sdk-deployment.md)
- [Independent transaction reference fixtures](adr/0020-reference-tools.md)
- [Functional testing and packaging qualification](adr/0021-functional-testing.md)
