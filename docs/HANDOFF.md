# Latest development handoff

- **Checkpoint** 10 December 2026, 20:27 America/Santiago (UTC−03:00)
- **Agent** Codex
- **Objective** Let the signed-write suite reuse Devnet installed by Melos on a WSL host without Docker.
- **Checkout** `main` at `b999485`, tracking `origin/main`. The signed-write harness fix is local to the IDE workspace and the WSL clone. Use `git status --short` to view the edits.

## Completed

- `validation/write_devnet.sh` now uses `STARKNET_DEVNET_BIN` when specified, the project-local Devnet from `starknet:setup` when installed, or Docker. `bash validation/write_devnet.sh prebuilt` passed on the WSL clone without Docker or an override. A scratch check verified that the harness reports all three options before dependency setup when no backend is available. [Devnet guide](../validation/devnet-contracts.md)
- `.tool-versions`, `pubspec.yaml`, and `validation/starknet_toolchain.sh` define and install the pinned toolchain into the ignored `.dart_tool/starknet-tools/` directory. Foundry gets Scarb 2.18.0, while `contracts:build` uses Scarb 2.6.2 and the fixture lock. The installer isolates the upstream Foundry plugin's shell-profile hook.
- `validation/contract_devnet.sh` resolves the installed native Devnet by default and manages isolated nodes. The fixture driver imports the temporary development account, declares and deploys with `sncast`, and verifies receipts and both class hashes. It uses Starknet.js to prepare the signed Counter call for the Dart test. Snapshot capture preserves numeric precision and atomically publishes a checksum-verified baseline.
- `validation/fixtures/cairo-2.6.2/` contains the four sources, upstream artifact pairs and checksums, Scarb files, and OpenZeppelin's MIT notice. Scarb 2.6.2 built all four with the checked-in lock. The rebuilt receiver's Sierra uses the local package name in its ABI and debug data. Setup uses upstream artifact bytes.
- WSL Linux x64 passed two Melos setup runs with asdf 0.16, Foundry's requirements check, the Scarb build, and the sncast-backed deployment and restore suite with Dart 3.14.2. The four fixture deployments matched the earlier baseline hashes and addresses. Dart confirmed a mined Counter increment from 1 to 2 and restored the state to 1. The current checkout has a fresh valid baseline in `.dart_tool/devnet/contracts/`.
- The new `.github/workflows/ci.yaml` step passed verbatim under WSL, including the checksum for asdf 0.18.0. The independent `bash validation/write_devnet.sh prebuilt` regression also passed, including JIT, relocated AOT reads, and all three signed write methods. Usage and evidence are in [the Devnet guide](../validation/devnet-contracts.md).

## Resume and qualification gates

1. From the workspace root on Linux x64 or WSL x64 with asdf 0.16 or newer, run `flutter pub get --enforce-lockfile`, `dart run melos run starknet:setup`, `dart run melos run contracts:build`, and `dart run melos run devnet:test-contracts`. Run `bash validation/write_devnet.sh prebuilt` for the independent signed-write suite. For manual examples, use `dart run melos run devnet:setup` and `dart run melos run devnet:start`. The hosted Linux job and the optional Docker restore still need verification.
2. Preserve the local Phase 2B/3B work and its independent regression suite. For native signature changes, use `bash tool/generate_bindings.sh` with the pinned toolchain. See [write validation](../validation/phase-2b-3b.md) and [the remaining release gates](TASKS.md) for Apple builds, native ARM64 Android, and RPC coverage.
