# ADR 0009 · Typed HTTP bridge records and binary felts

**Status** Implemented for Phase 2 and 3

Reuse the pinned Starknet Rust types for request serialization and response deserialization. At the bridge, carry a felt as 32 bytes in big-endian order. Dart validates public constructors against the field modulus. Rust validates FFI inputs by checking the width and comparing the bytes after upstream conversion. The round trip catches any reduction by the upstream constructor. Public values retain their full precision, including values above Dart's native integer range. Use `toCanonicalHex()` for a minimal hexadecimal display. Keep Phase 1's padded `toHex()` behavior.

Transfer response variants as an explicit discriminator plus typed payload and expose sealed Dart variants. This keeps one FFI crossing per response and avoids a new Freezed and build-runner dependency for Rust data-bearing enums. Map upstream proof maps to ordered lists of typed nodes so the hash and value stay paired. Preserve opaque continuation tokens and schema-defined content such as the Sierra class ABI string. Parse neither as a second Starknet protocol implementation in Dart.

An opaque handle for every nested result would require repeated FFI calls and additional lifetimes. JSON transfer would duplicate decoding work and would move protocol responsibilities to Dart. Hex transfer would use more bytes for large nested results and require repeated conversion. Typed records and binary field elements fit the existing bridge and package design. [Protocol matrix](../http-rpc-compatibility.md)
