# Latest handoff

18 December 2026, 19:49 America/Santiago · Codex · main at `2f143dd`.

## Latest checkpoint

Removed the optional Starknet.js generator, its npm manifests and dependencies, the Dart subprocess wrapper, and the Melos vector-generation command. CI checks for JavaScript sources and package manifests. The signed transaction and packaging fixtures retain their original provenance and match their pre-edit digests, as does the pinned Devnet dump. Devnet deployment and transaction verification use the existing Dart and Rust paths. [Reference fixture decision](adr/0020-reference-tools.md)

Changes are local and include Devnet tooling, Melos, CI, packaging and shared docs. Earlier fixture, SDK deployment and benchmark retirement work is also present. Review tracked deletions and include the new vector JSON, Dart files and ADRs when preparing the changes for publication.

On WSL Linux x64, `melos test:all` passed 16 Rust and 69 Dart tests with Node.js and npm blocked. The checkout also passed locked Flutter resolution, pinned Devnet setup, Scarb build, Rust format and Clippy, SDK-generated candidate dump restoration, and source and prebuilt write qualification. The CI check was exercised with root and nested JavaScript tooling files in a temporary Git repository. Hosted CI and inherited platform release gates remain pending. [Validation](../validation/pre-phase-5.md#reference-generator-removal)

To resume, inspect the complete working tree, then run `flutter pub get --enforce-lockfile`, `melos starknet:setup`, `melos contracts:build`, `melos test:all` and `melos test:prebuilt`. For intentional fixture changes, independently verify signed values and document their provenance. [Contributor guide](how-to-contribute.mdx#maintain-transaction-reference-vectors)

## Previous SDK evidence and resume steps

On WSL Linux x64, `dart run melos run test:all` passed 16 Rust and 69 Dart tests. `dart run melos run test` passed 43 overlapping HTTP cases after replacing shell-sensitive name filters. Pinned binding regeneration matched, Clippy passed and the HTTP-only engine passed 12 tests. Linux JIT and relocated AOT consumer checks passed without Rust on the consumer PATH. After final cancellation and key cleanup, lint, 26 SDK and 5 Devnet engine tests passed again.

1. Inspect the working tree and [priorities](TASKS.md). From the root run `flutter pub get --enforce-lockfile`, `dart run melos run starknet:setup`, `dart run melos run contracts:build` and `dart run melos run test:all`. Use the [contributor prerequisites](how-to-contribute.mdx).
2. Qualify native packaging with `dart run melos run test:prebuilt`. Historical measurements remain in validation reports.
3. Baseline CI shows serde_json advisories and Apple linkage failure. Seek upgrade approval before changing pins. Qualify the candidate on hosted targets, native Android including 16 KiB and Apple. No candidate hosted run yet.
4. Keep signing development-only pending independent review. Expand vectors and live proof and L1 status evidence. Sepolia smoke was not run and cannot establish full conformance. Review [entry criteria](pre-phase-5.md) before starting account abstraction.
