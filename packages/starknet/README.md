# starknet

A Dart interface to the Rust-powered Starknet client. Import `package:starknet/starknet.dart` and open a `StarknetClient` with HTTP and WebSocket endpoints. The package exposes typed RPC version, chain ID, block height, new headers, connection states and failures. The client owns its native session. Await `StreamSubscription.cancel()` to release a live subscription and `client.close()` to release the session.

[Setup and examples](../../README.md)
