# ADR 0008 · Account profiles and cryptographic agility

**Status** Accepted for Phases 5A and 5B on 18 December 2026, extended for Phase 5C on 19 December 2026.

An account borrows its signer and transaction engine. Disposing it drains admitted work and leaves the caller's resources available. The profile verifies the connected signer and supplies operation capabilities, query signing requirements and encoders. OpenZeppelin 1.0.0 delegates Cairo serialization to Rust. Its key and two-felt signature rules apply only to this profile. Reconnect after a successful deployment receipt to verify the deployed class and key.

The incoming owner signs a separate acceptance message through an optional capability. The outgoing owner signs the v3 self-call. The OpenZeppelin 1.0.0 acceptance digest binds the account address and current key. Chain and class provide display context for the incoming signer. The outer transaction binds the chain. Keep both signers recoverable until receipt and key verification complete. [OpenZeppelin implementation](https://github.com/OpenZeppelin/cairo-contracts/blob/v1.0.0/packages/account/src/account.cairo)

Separate account, account profile, signer, signature scheme, key store, public key, cryptographic signature and class-specific signature encoding. A signer can be interactive or composite. Scheme-tagged byte values support varied sizes and account-side encoders assemble Starknet calldata. Verifiability is a capability. The account profile binds scheme, chain, class and encoding. Future migration requires profile-specific compatibility and post-migration verification rather than a generic class replacement assumption.

A Stark ECDSA-specific signer or two-field-element wire signature would constrain Falcon-512/1024, ML-DSA and external signers. Keep key material within Rust, hardware or the external signing service and expose opaque handles. Phase 1 reserves the boundary without adding signing types or crypto code prematurely. [Security design](../security-design.md#future-signer-architecture)
