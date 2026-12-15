# Latest development handoff

- **Checkpoint** 14 December 2026, 21:59 America/Santiago (UTC−03:00), Codex
- **Objective** Add FocusTree-style Dart formatting and lint to Melos and CI.
- **Checkout** `main` at `6930495`, tracking `origin/main`. All changes remain local and unstaged. Preserve the prior HTTP suites, Devnet 0.12.0 consolidation, full dump and contributor guide. Inspect `git status --short --untracked-files=all` for the combined inventory.

## Dart lint

- Added `format`, `format:check`, `analyze` and `lint` to the root pubspec. CI uses `dart run melos run lint`. The root analyzer uses `lints/recommended.yaml` and skips generated FRB sources. The pub lock adds `lints` 6.1.0. The root declares the workspace `starknet` package as a development dependency for local tools and benchmarks.
- Fixed the initial lint findings in the provider, CLI entry point, Devnet helpers, Flutter example, benchmark and smoke tool. Updated the contributor guide, current state and tasks.
- Dart 3.14.2 passed locked resolution and `melos lint` on Windows x64 and WSL x64. The format check covered 40 files and the analyzer reported zero diagnostics. An unformatted scratch file failed `format:check` and retained its original bytes. WSL passed 41 HTTP tests and the infrastructure suite. CI YAML parsed. Hosted execution remains unverified. To repeat, run `flutter pub get --enforce-lockfile`, `dart run melos run lint` and `dart run melos run test`.

## Previous Devnet orchestration work

- Root `pubspec.yaml`, the CLI example's pubspec, test configuration, `tool/devnet.dart`, `tool/devnet/`, contract smoke driver and `test/` now support direct Dart tests and Melos. Each live suite owns an isolated node and restores the shared fixture. No manual deployment or shell setup is needed for an individual test once prerequisites are installed.
- Replaced the Bash toolchain and contract runners and Python snapshot helper. Updated `validation/fixtures/contract_fixture.mjs`, `validation/write-fixtures/`, `validation/write_devnet.sh` and fixture attributes. Include both files in `validation/fixtures/devnet-0.12.0/` and the licensed auxiliary class and manifest in `validation/fixtures/write/` in any future authorized commit. Node.js 22+ and npm support independent signing and generation. Production locks are unchanged.
- Updated CI, the README, [contributor guide](how-to-contribute.mdx), state, tasks, project map, changelog, [ADR 0011](adr/0011-devnet-dump.md) and [validation notes](../validation/devnet-contracts.md#verification-on-14-december-2026).

## Devnet verification

Isolated WSL x64 copies passed locked offline resolution, Dart formatting and analysis, asdf installation and reuse, Cairo build, dump validation, 13 mock tests, 25 reads, three writes, nine infrastructure checks, Counter reset and the independent prebuilt JIT and relocated AOT regression. Individual named reads and writes and concurrent suites passed. SIGINT and forced parent termination released the port. Both fixture checksums stayed unchanged. Scratch regeneration matched the original contract metadata. Windows x64 passed analysis and five portable snapshot tests.

## Resume and open checks

1. On Linux or WSL x64 with the [prerequisites](../validation/devnet-contracts.md#set-up-and-run), run the following from the workspace root. Regenerate only for intentional fixture changes.

   ```bash
   flutter pub get --enforce-lockfile
   dart run melos run starknet:setup
   dart run melos run contracts:build
   dart run melos run devnet:setup
   dart run melos run test:infrastructure
   dart run melos run devnet:test-contracts
   dart run melos run test
   bash validation/write_devnet.sh prebuilt
   ```

2. Live Docker fallback remains unverified because WSL lacked Docker. On a Docker host without a native Devnet installation, run `dart run melos run devnet:start`, stop it and check port cleanup. Native Windows and macOS live nodes and interactive IDE debugging remain unverified. Check the hosted workflow after an authorized push. Existing platform release gates remain in [tasks](TASKS.md).
