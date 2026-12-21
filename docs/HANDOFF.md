# Latest handoff

The homepage now explains how Flutter Rust Bridge uses FFI for native hashing and signing and how batch hashing reduces bridge calls. A strict MkDocs build verified the rendered paragraph and its cryptography guide link.

`main` at `3009049` has a local MkDocs theme override that shows only the home title and Search in the top bar. A strict build verified the two links on the homepage and interior pages, the search modal and index, and the homepage guide links. Deployment is pending.

2026-12-21 16:49 America/Santiago · Codex · main at `48b48e4`.

Reorganized the public MkDocs portal into progressive SDK topics with a direct License entry. Added twelve Dart CLI examples, embedded their source in the rendered guides, and reused the MyToken and Phase6Nft examples for direct wrapper integration tests. Kept the generated reference at `/api/` and retained the existing public guide routes. Transaction recovery that requires an independently proven outcome links to the controlled SDK test.

The home page now links the supported JSON-RPC version to the official Starknet OpenRPC file and lists the four Software Mansion Rust dependencies pinned to 0.20.1. The strict MkDocs build rendered the new links.

Added real Markdown targets for the contributor and license pages so the home links resolve in source previews. MkDocs embeds the canonical contributor guide and root MIT license at the same routes. A strict build and local HTTP requests from both the home index and navigation passed. The published site remains unverified.

WSL passed `dart run melos run example:all`, the expanded transaction example on its own, and `dart run melos run test:all`. Strict MkDocs builds, documentation anchors, a preview under the GitHub Pages project path, and Dartdoc for seven public libraries passed. The reorganized portal has yet to run in hosted CI. Use `dart run melos run example:all`, `dart run melos run test:all` and `python -m mkdocs build --strict` to reproduce.

The portal changes and previous Hello fixture cleanup are local. The pinned snapshot still contains the historical Hello deployment to preserve signed fixtures. [Publishing instructions](publish-documentation.md) · [Devnet fixture guide](../validation/devnet-contracts.md)
