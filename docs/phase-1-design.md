# Phase 1 design review

Approved for staged implementation on 6 December 2026. [Qualification results](../validation/README.md)

The fallback described below was part of the initial qualification. Devnet 0.12.0 is the current test baseline. [Active Devnet test instructions](../validation/README.md#provider-and-devnet)

## Executive summary

Use an independent Rust engine for Starknet RPC and connection ownership, a small FRB adapter, and two Dart packages. A pure Dart CLI and Flutter Android/iOS example exercise the same public API. Phase 1 proves three typed HTTP reads and a persistent, multiplexed WebSocket delivering new headers with acknowledged cancellation and bounded resource use. Wallets, cryptography, signing, transactions, full RPC coverage, WebAssembly and automatic WebSocket recovery belong to later phases.

Keep Flutter 3.50.2 with Dart 3.14.2, Rust 1.100.1 with edition 2024, FRB 2.13.0 and Starknet RPC 0.10.2. Use Software Mansion's 0.20.1 client family internally. Its focused providers/core crates are the proposed production dependencies. Adopt Devnet 0.12.0 as the proposed baseline. Its official API documentation reports Devnet 0.12.0 with JSON-RPC 0.10.2. Verify the exact image digest and wire behavior in the first container run. Retain 0.11.0 as the fallback if live verification fails. [Devnet status example](https://starknet-io.github.io/starknet-devnet/docs/api#status-api) · [Compatibility and evidence](compatibility-matrix.md)

## Decisions for review

- Use a caller-owned Tokio runtime. The bridge executes async work on FRB's runtime and the engine owns the tasks it starts there. A standalone Rust host supplies its own Tokio runtime.
- Use Dart code assets as the native packaging mechanism. Qualify the FRB Native Assets backend first, with a controlled loader integration if the generated loader cannot resolve the code asset from pure Dart. Keep the Cargo workspace and crate sources inside the publishable native package.
- Make Dart cancellation an explicit async call. Validate the idle-stream path with the stable 2.13.0 trio. Use a one-event-at-a-time async receive adapter if the generated stream cannot satisfy cancellation and memory bounds. The public API remains a typed Dart `Stream`.
- Prefer the upstream WebSocket client only if its internal queues and task shutdown can meet the requirements. Its inspected implementation uses unbounded queues. The proposed baseline is a small bounded Rust transport using upstream Starknet request and response types, with Tokio Tungstenite for the socket.
- Use Dart pub workspaces and a shared resolution for development. The SDK packages and CLI stay Flutter-free. Resolve the Dart-only consumer separately so the Flutter example cannot mask dependency or packaging problems.
- Keep `starknet` as the proposed local package name during Phase 1. Pub.dev already lists that name for the existing SDK. Publishing this greenfield SDK requires an approved distinct name unless the publisher has permission to publish there. [Package distribution](repository-structure.md)

## Review package

- [Architecture and data flows](architecture.md)
- [Version and platform compatibility](compatibility-matrix.md)
- [Architecture decision records](adr/README.md)
- [Repository layout and package distribution](repository-structure.md)
- [Ordered implementation plan and approval gates](phase-1-plan.md)
- [Testing and benchmark strategy](testing-strategy.md)
- [CI/CD design](ci-cd-design.md)
- [Risks, trust boundaries and security design](security-design.md)

## Assumptions and unresolved questions

- The examples can use a separately configured local Devnet. Flutter release-mode verification has access to an ARM64 Android device or emulator and a trusted macOS runner offers Xcode with the Apple Silicon simulator runtime.
- Source-built native assets are acceptable for Phase 1. A public release, name change or distribution of prebuilt binaries requires a later decision. The repository layout nests the Cargo workspace in the native package so the distributed source can build itself.
- The combined locked Cargo and pub graphs, exact native loader integration, Android release TLS, Apple linking, and Devnet image digest and wire behavior still need evidence. The implementation plan defines pass conditions and alternative paths for each.

## Recommendation

Go for the isolated validation tasks in the implementation plan after design approval. Hold production SDK implementation until the native package loads from a clean, standalone Dart consumer and a Flutter Android release build, and the RPC 0.10.2 plus bounded WebSocket lifecycle checks pass. Start the iOS device and simulator build checks in the same validation stage. The Windows experiment proved explicit Dart-to-Rust dynamic loading with locally installed versions. Windows process-launch restrictions blocked the AOT and build-hook probes. FRB, Devnet and release platform qualification remain open. [Plan and exit criteria](phase-1-plan.md)
