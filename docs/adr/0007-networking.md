# ADR 0007 · Rust-owned HTTP and persistent WebSocket

**Status** Implemented for Phase 1

The production transport uses a 32-entry command channel, up to 16 subscriptions, a 64-header queue per subscriber and one outstanding Dart pull per stream. The upstream provider and Starknet types are retained. Its HTTP transport enforces a 1 MiB body ceiling during reads and returns sanitized errors. Devnet 0.12.0 is the baseline. The SDK integration demonstrated acknowledged cancellation and continued delivery to a sibling on the same socket. [Run results](../../validation/README.md)

Reuse the upstream HTTP provider on each session and create at most one persistent WS for its active generation. Evaluate the release of upstream `starknet-rust-tokio-tungstenite` for reuse. The inspected source has typed subscriptions, a heartbeat and explicit unsubscribe/close alongside unbounded command and subscription queues. A downstream bounded queue cannot cap those allocations. Use a bounded engine-owned Tokio Tungstenite transport with upstream protocol types unless release evidence demonstrates the required internal bounds and reliable shutdown without an ongoing fork.

Keep local subscription identity separate from remote identifiers. Reserve space for future reconnect, restoration, backfill and reorg behavior through descriptors and connection generations. Devnet 0.12.0 is the sole active test baseline. Its existing HTTP and WebSocket coverage allows retiring the older-release comparison from CI. [Upstream 0.20.1 WS source](https://github.com/software-mansion/starknet-rust/blob/60f1959c98ad08f5da54b16d3faea59699408007/starknet-rust-tokio-tungstenite/src/stream/mod.rs) · [WebSocket design](../architecture.md#persistent-websocket)
