# ADR 0008 · Account profiles and cryptographic agility

**Status** Accepted for Phase 5A and 5B development on 18 December 2026.

An immutable account borrows its signer and transaction engine. Share the engine for chain and sender nonce coordination. The profile verifies the connected signer and supplies operation capabilities, query signing requirements and encoders. OpenZeppelin 1.0.0 delegates Cairo serialization to Rust. Its key and two-felt signature rules apply only to this profile. Caller-funded deployment produces a transaction handle. Reconnect after a successful receipt to verify the deployed class and key.

Separate account, account profile, signer, signature scheme, key store, public key, cryptographic signature and class-specific signature encoding. A signer can be interactive or composite. Scheme-tagged byte values support varied sizes and account-side encoders assemble Starknet calldata. Verifiability is a capability. The account profile binds scheme, chain, class and encoding. Future migration requires profile-specific compatibility and post-migration verification rather than a generic class replacement assumption.

A Stark ECDSA-specific signer or two-field-element wire signature would constrain Falcon-512/1024, ML-DSA and external signers. Keep key material within Rust, hardware or the external signing service and expose opaque handles. Phase 1 reserves the boundary without adding signing types or crypto code prematurely. [Security design](../security-design.md#future-signer-architecture)
