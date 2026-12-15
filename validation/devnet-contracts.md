# Devnet contract fixtures

The Melos commands start a local Devnet with Counter, hello, MyToken, and an L2 receiver. They use the checked-in Cairo 2.6.2 artifacts, Devnet 0.12.0, and Starknet JSON-RPC 0.10.2. See the [Cairo sources and artifact provenance](fixtures/cairo-2.6.2/README.md).

## Set up and run

Run these commands from the workspace root with the [Flutter and Rust toolchains](../README.md), Git, Node.js 22 or newer and npm. On Linux x64 or WSL x64, install asdf 0.16 or newer and curl for tool installation. The Dart runners manage the live tests, including direct IDE runs.

```bash
flutter pub get --enforce-lockfile
dart run melos run starknet:setup
dart run melos run test
```

On Linux x64 and WSL x64, `starknet:setup` installs Devnet 0.12.0 and Scarb 2.6.2 with asdf under `.dart_tool/starknet-tools/`. On other platforms it checks for a Devnet executable or Docker. To rebuild Cairo there, install Scarb 2.6.2 on PATH. The live suites start isolated nodes using the [shared full-history dump](fixtures/devnet-0.12.0/state.json). Each restore verifies the dump checksum, version, archive settings, deployment records and pinned artifact hashes. Run `dart run melos run devnet:setup` for an optional validation and temporary startup check. Old snapshots under `.dart_tool/devnet/contracts/` are ignored.

## Start a manual node

```bash
dart run melos run devnet:start
```

Use the [addresses, class hashes and selectors](fixtures/devnet-0.12.0/contracts.json) with `http://127.0.0.1:5050/rpc`. Stop with Ctrl+C and restart to reset all changes. For a different port use `STARKNET_DEVNET_PORT=5051 dart run melos run devnet:start`. The two deterministic development accounts use a public seed and are for local tests only.

Dart selects `STARKNET_DEVNET_BIN`, the project-local binary, a binary on PATH, then the pinned Docker image (Linux amd64). An explicitly selected binary must be Devnet 0.12.0. Docker publishes on loopback only and mounts the dump read-only. The test manager uses an automatically assigned port per suite. Native Windows and macOS live execution and the Docker fallback still need verification.

The separate signed-write suite, `bash validation/write_devnet.sh prebuilt`, also uses Devnet 0.12.0 from `starknet:setup`. It honors `STARKNET_DEVNET_BIN` when it points to a 0.12.0 binary and can use the pinned Docker image if neither binary is available.

| Contract | Seeded value |
| --- | --- |
| Counter | `get_current_count` returns 1. The `increment` entry point takes no arguments. |
| hello | `get_name` returns the felt for `I'm here`. |
| MyToken | `total_supply` and the first development account's `balance_of` both return 10²⁷ in base units. |
| L2 receiver | `get_count` returns 0 before any L1 message. |

## Run the dedicated test

```bash
dart run melos run devnet:test-contracts
```

The Dart smoke test checks each class hash and initial value, submits an independently signed Counter increment, verifies its mined receipt and reads 2. A second restore must return 1. Each instance uses a temporary loopback port so the test can run alongside a manual node.

## Run the HTTP JSON-RPC tests

After `flutter pub get --enforce-lockfile` and `dart run melos run starknet:setup`, run `dart run melos run test` from the workspace root. The individual commands are:

- `dart run melos run test:unit` runs the Dart HTTP provider tests with mock HTTP peers. It includes named positive tests for storage proofs and L1 message statuses. This command needs no Devnet.
- `dart run melos run test:read` runs a named test for each of the 25 HTTP read methods. It restores a temporary chain, creates a Counter increment and a mint for event pagination, then checks historical state and traces through Dart. The pinned Devnet returns RPC 42 for storage proofs and 29 for the synthetic L1 hash.
- `dart run melos run test:write` runs a named test for each of the three v3 write methods. It restores a separate temporary chain and submits externally signed transactions through Dart. It checks Counter increment and receipt, Sierra declaration, and account deployment. The declaration uses an auxiliary class absent from the dump. The new account is funded during the test and starts undeployed. Each method also has a rejection case.

The read and write suites can run together, separately or as individual tests. In an IDE, open a test under `examples/dart_cli/test/integration` and use Run or Debug. From `examples/dart_cli` try the following commands.

```sh
dart test test/integration/read_rpc_test.dart --name getBlockWithTxs
dart test test/integration/write_rpc_test.dart --name addDeclareTransaction
dart test test/integration
```

Dart starts a new Devnet for each suite and prepares its history or funding over local RPC. Starknet.js signs with temporary local accounts through a child process. npm installs the locked dependencies on first use in `.dart_tool/devnet/js/`. Keys and signed test inputs stay out of the cache. The [auxiliary Sierra class](fixtures/write/manifest.json) stays outside the dump and is checksum-verified locally. Both the live write tests and the independent prebuilt harness use this class. No Devnet source download or `STARKNET_DEVNET_SOURCE` override is needed.

Run `dart run melos run test:infrastructure` from the root to check snapshot integrity, isolated nodes, cleanup and startup failures. Linux CI runs these checks and both live suites. [Method-by-method coverage](../docs/http-rpc-compatibility.md)

On 11 December 2026, the umbrella command passed on WSL x64 with 13 mock, 25 read, and three write tests. The independent read and write runs passed as well, including repeated writes on fresh snapshots. The original four-contract restore suite and the prebuilt JIT/AOT regression also passed. The hosted runs of the new CI steps are pending.

## Regenerate the shared dump

Run this maintenance workflow only when updating the pinned artifacts, fixture definitions or Devnet version. Follow the [artifact update procedure](fixtures/cairo-2.6.2/README.md) first. The generator reads the pinned Sierra and CASM files. `contracts:build` independently checks the Cairo source build.

```bash
dart run melos run devnet:generate-dump
dart run melos run test:infrastructure
dart run melos run devnet:test-contracts
dart run melos run test
```

The generator starts a temporary Devnet with seed 42, two accounts, transaction mining and full history. Starknet.js signs the declarations and deployments with fixed salts 1–4. It verifies receipts, class hashes and addresses. Capture checks for serialized account keys and preserves large JSON integers. A fresh restore must pass the Dart smoke test before the generator replaces both repository files. Review and version the pair together. Timestamps and block hashes may change on regeneration.

Linux CI installs the tools, rebuilds Cairo, checks the dump and runs the contract, read and write suites. It verifies the shared files remain unchanged. The independent provider and packaging harnesses use demand mining on fresh nodes.

## Verification on 14 December 2026

- WSL x64 passed the Dart installer with asdf 0.16, Scarb build, snapshot restore, contract reset and all 41 Melos HTTP tests. The read and write suites also passed concurrently. Direct `dart test --name` runs passed for `getBlockWithTxs` and `addDeclareTransaction` without an external fixture path.
- The nine infrastructure cases cover five snapshot checks, root discovery, invalid ports, parallel instances and failed startup on an occupied port. A separate WSL check stopped the parent with SIGINT and SIGKILL and confirmed the worker released the port both times.
- A scratch regeneration reproduced the original owner, addresses, selectors and class hashes. The independent prebuilt consumer passed JIT, relocated AOT and the signed writes using the local Sierra file. Windows x64 passed Dart analysis and all five portable snapshot tests.
- These checks used the native Devnet binary in WSL. Hosted CI, real Docker, native Windows and macOS live nodes and interactive IDE debugging remain unverified.

### Earlier checks before the Dart migration

- An isolated WSL x64 checkout resolved Flutter dependencies with `flutter pub get --offline --enforce-lockfile` after an online lookup stalled. Fresh `starknet:setup` installed only Scarb 2.6.2 and Devnet 0.12.0. The Cairo build passed.
- Two runs of `devnet:generate-dump` with `sncast` absent from PATH reproduced the owner, four addresses, selectors and both sets of class hashes. The dump is 239,504 bytes. The previous local dump lacked historical state and Devnet rejected an archive override on restore.
- Five snapshot checks passed, including rejection of corruption, missing history, incompatible versions and an incorrect Counter address. Native manual startup restored block 8. The contract test confirmed Counter 1 → 2 → 1 across restarts.
- The Melos suite passed 13 mock, 25 read and three write tests and left the dump and manifest byte-identical. Separate read and write runs passed against a second generation. The independent prebuilt consumer passed JIT, relocated AOT, checksum and signed transaction checks. The write tests used the cached checksum-pinned Devnet source archive.
- Hosted CI and the Docker fallback remain unverified. The local checks used native Devnet.

## Verification on 10 December 2026

- Project-local installation and both repeat runs passed on WSL Linux x64. The repeat runs reused the installed tools and preserved the WSL shell profile. Foundry's requirements check passed with Scarb 2.18.0 and Universal Sierra Compiler 2.12.0.
- The checked-in Linux CI step ran verbatim on WSL, including verification of the asdf 0.18.0 archive, the Scarb build, and the full deployment and restore suite.
- `sncast` declarations and deployments on Devnet 0.12.0 reproduced all four Sierra hashes, compiled class hashes, and addresses from the existing baseline. The signed Counter increment passed through Dart 3.14.2, and a fresh restore returned the count to 1. A deliberately corrupted scratch state file was rejected in the snapshot checksum check.
- `bash validation/write_devnet.sh prebuilt` passed on WSL without Docker or a `STARKNET_DEVNET_BIN` override. It selected the project-local Devnet and passed the JIT and relocated AOT read checks and independently signed invoke, declare, and deploy-account checks. Windows Dart format and analysis passed for the contract smoke driver.
- Scarb 2.6.2 built all four contracts with the checked-in dependency lock. [Artifact comparison](fixtures/cairo-2.6.2/README.md)
- The hosted workflow and the optional Docker restore remain pending verification.
