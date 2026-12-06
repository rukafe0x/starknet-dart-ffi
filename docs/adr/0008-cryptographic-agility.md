# ADR 0008 · Account profiles and cryptographic agility

**Status** Proposed for later phases

Separate account, account profile, signer, signature scheme, key store, public key, cryptographic signature and class-specific signature encoding. A signer can be interactive or composite. Scheme-tagged byte values support varied sizes and account-side encoders assemble Starknet calldata. Verifiability is a capability. The account profile binds scheme, chain, class and encoding. Future migration requires profile-specific compatibility and post-migration verification rather than a generic class replacement assumption.

A Stark ECDSA-specific signer or two-field-element wire signature would constrain Falcon-512/1024, ML-DSA and external signers. Keep key material within Rust, hardware or the external signing service and expose opaque handles. Phase 1 reserves the boundary without adding signing types or crypto code prematurely. [Security design](../security-design.md#future-signer-architecture)
