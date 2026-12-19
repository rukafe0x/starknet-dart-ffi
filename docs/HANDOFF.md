# Latest handoff

2026-12-19 01:31 America/Santiago · Codex · main at `5ec94be`. Phase 6 is implemented in the working tree.

Added the public Cairo 1 contract and ABI API, ERC-20 and ERC-721, receipt and paginated HTTP event decoding, both SNIP-12 revisions, optional typed-message signing, OpenZeppelin SNIP-9 v2 and Sierra/CASM UDC deployment. Changes span the public Dart SDK, the independent Rust engine and native bridge, regenerated FRB files, the focused test and CI entry points, and static SNIP-12 vectors and ERC-721 fixtures.

The pinned Rust encoder treats general typed-data selectors as names. The SDK hashes already resolved SNIP-9 selectors for the exact verified v2 schema. The pinned Devnet genesis account returns false for the SNIP-9 SRC-5 probe. The SDK checks the account profile class and deployed ABI before using the extension. The NFT fixture was built once with the pinned Scarb and OpenZeppelin versions. The shared dump and production lockfiles are unchanged.

WSL Linux x64 passed `dart run melos run test:all` with 18 Rust and 87 Dart tests, `test:prebuilt`, locked Clippy, Rust formatting, HTTP-only Rust tests, repeat binding generation and both offline Starknet.js reference comparisons. The Devnet suite verified replay rejection and both UDC address modes. [Validation](../validation/README.md#phase-6-contracts)

Resume with `flutter pub get --enforce-lockfile`, `dart run melos run starknet:setup` and `dart run melos run test:phase6`. Use `dart run melos run test:all` and `dart run melos run test:prebuilt` for the full local checks. Run FRB generation separately from native asset compilation. Phase 6 local functional acceptance is complete. Hosted CI, platform and external network qualification, dependency findings and production signer review remain release gates. [Tasks](TASKS.md)
