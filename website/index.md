# Starknet SDK for Dart and Flutter

!!! warning "Experimental SDK"
    This SDK is for development and testing. It has yet to undergo dedicated security testing or an independent security audit and is uncertified for production use. **Use it at your own risk.** Use disposable keys and test funds on local Devnet. Keep production private keys, real funds, and production workloads out of the SDK.

Use the Dart API to read Starknet state, call contracts, query events, and prepare or submit transactions. The native Rust engine handles RPC transport and protocol operations. (This project is based in [Starknet.Dart](https://github.com/focustree/starknet.dart))

The SDK uses a foreign function interface (FFI) through Flutter Rust Bridge to run performance-sensitive operations in native Rust, including hashing and signing. Batch hashing processes multiple inputs in one bridge call, reducing the overhead of crossing between Dart and Rust.

## RPC compatibility

The SDK targets [Starknet JSON-RPC 0.10.2](https://github.com/starkware-libs/starknet-specs/blob/v0.10.2/api/starknet_api_openrpc.json) over HTTP and HTTPS.

## Guides

1. [Getting Started](quickstart.md). Connect to Devnet and make your first RPC request.
2. [Read Methods](read-methods.md). Query blocks, transactions, contracts, storage and events.
3. [Write Methods](write-methods.md). Submit signed invoke, declaration and account deployment transactions.
4. [Cryptography](cryptography.md). Calculate hashes and sign or verify digests.
5. [Accounts](accounts.md). Deploy accounts, execute calls and rotate development keys.
6. [Transactions](transactions.md). Estimate fees, simulate calls and track submissions.
7. [Contract Interaction](contracts.md). Work with Cairo ABIs, contract calls, events and deployment.
8. [ERC-20](erc20.md). Read balances, set allowances and transfer tokens.
9. [ERC-721](erc721.md). Read NFT ownership, approve operators and transfer tokens.
10. [Typed Data (SNIP-12)](typed-data.md). Hash, sign and verify structured messages.
11. [Outside Execution (SNIP-9)](outside-execution.md). Authorize a call for another account to submit.
12. [How to Contribute](how-to-contribute.md). Set up the repository and run its tests.
13. [License](license.md). Read the MIT license.

## Rust dependencies

Behind the scenes, the native engine uses the following Software Mansion's **0.20.1** libraries:

| Crate | Used for |
| --- | --- |
| [`starknet-rust-core`](https://crates.io/crates/starknet-rust-core/0.20.1) | Protocol types, contract classes and Starknet utilities. |
| [`starknet-rust-providers`](https://crates.io/crates/starknet-rust-providers/0.20.1) | JSON-RPC client methods and serialization. |
| [`starknet-rust-crypto`](https://crates.io/crates/starknet-rust-crypto/0.20.1) | Hashing and Stark signature primitives. |
| [`starknet-rust-curve`](https://crates.io/crates/starknet-rust-curve/0.20.1) | Stark curve parameters. |
