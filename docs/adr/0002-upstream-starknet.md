# ADR 0002 · Software Mansion client crates

**Status** Implemented with the locked 0.20.1 providers and core crates

Use exact Software Mansion 0.20.1 providers and core crates. The full facade offers a convenient re-export but directly adds accounts, contracts, macros and keystore-enabled signers. Client providers/core are enough for the initial reads and shared wire types. Upstream core does transitively use its cryptography crate. Devnet remains a standalone container. Treat the checked source as evidence of the intended graph and inspect the published artifacts and locked graph on each target before accepting it.

Wrap upstream versions behind engine APIs and contract tests. Directly carrying Devnet or a node crate would couple the SDK to the network's execution and compiler stack. Gate a TLS-backed build and confirm no node, Blockifier, Devnet or Cairo compiler enters the SDK graph. [Release manifest](https://github.com/software-mansion/starknet-rust/blob/60f1959c98ad08f5da54b16d3faea59699408007/Cargo.toml) · [Compatibility](../compatibility-matrix.md)
