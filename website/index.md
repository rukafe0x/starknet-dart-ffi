# Starknet SDK for Dart and Flutter

!!! warning "Experimental SDK"
    This SDK is for development and testing. It has yet to undergo dedicated security testing or an independent security audit and is uncertified for production use. **Use it at your own risk.** Use disposable keys and test funds on local Devnet. Keep production private keys, real funds, and production workloads out of the SDK.

Use the Dart API to read Starknet state, call contracts, query events, and prepare or submit transactions. The native Rust engine handles RPC transport and protocol operations.

- [Quickstart](quickstart.md) runs the SDK against local Devnet.
- [Contracts and accounts](contracts.md) covers reads, transactions, tokens, and deployment.
- [HTTP and JSON-RPC reference](http-provider.md) describes provider behavior and method coverage.
- [Testing and contributing](how-to-contribute.md) covers the toolchain, test suites, and fixtures.
- [Security design](security-design.md) records trust boundaries and known limitations.

The SDK is available under [MIT](https://github.com/rukafe0x/starknet-dart-ffi/blob/main/LICENSE).

