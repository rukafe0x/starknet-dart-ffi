# ADR 0001 · Rust-first architecture

**Status** Proposed

The pure Dart CLI and Flutter app need a shared protocol and lifecycle implementation. Use a public Dart SDK for types, Futures, Streams and application lifecycle integration. Put protocol, networking and eventual transaction and cryptographic logic in independently testable `sn-engine`. Keep one Rust bridge crate for conversion and FRB. The Rust engine owns its public Rust DTOs and depends only on inward-facing protocol, runtime and transport dependencies.

A Dart networking layer would split connection and protocol ownership. Putting FRB into the engine would couple direct Rust consumers to the mobile binding and code generation lifecycle. Test the standalone engine normal/build graph for absence of FRB, and prove the two applications use public Dart types only. [Architecture](../architecture.md)
