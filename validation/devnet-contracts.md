# Devnet contract fixtures

The Melos commands start a local Devnet with Counter, hello, MyToken, and an L2 receiver. They use the checked-in Cairo 2.6.2 artifacts, Devnet 0.12.0, and Starknet JSON-RPC 0.10.2. See the [Cairo sources and artifact provenance](fixtures/cairo-2.6.2/README.md).

## Set up and run

Run these commands from the workspace root in Bash on Linux x86_64 or WSL x86_64. Have the pinned Flutter toolchain, asdf 0.16 or newer, Node.js 22 or newer, Python 3.8 or newer, Git, curl, and `flock` (util-linux) on your PATH.

```bash
flutter pub get --enforce-lockfile
dart run melos run starknet:setup
dart run melos run devnet:setup
dart run melos run devnet:start
```

`starknet:setup` uses asdf with a project-local install directory under `.dart_tool/starknet-tools/`. It installs Devnet 0.12.0, Starknet Foundry 0.61.0 (`sncast` and `snforge`), Scarb 2.18.0 for Foundry, and Scarb 2.6.2 for the fixtures. The setup pins Universal Sierra Compiler 2.12.0 and checks Foundry's tool requirements. Run `dart run melos run contracts:build` to rebuild the fixture sources into `target/dev/` under the Scarb package.

`devnet:setup` starts its own temporary Devnet and uses `sncast` to declare the four checked-in Sierra artifacts and deploy them with fixed salts and constructor arguments. It checks receipts, hashes, and addresses before exporting state, then verifies that a second Devnet can load it. The command prints the deployed addresses and saved directory. Use `contracts.json` in that directory for addresses, class hashes, and entry-point selectors. The adjacent `state.json` is the importable Devnet state. Both live under the ignored `.dart_tool/devnet/contracts/` directory, whose `current` file points to the latest successful setup.

`devnet:start` runs in the foreground at `http://127.0.0.1:5050/rpc`. Use Ctrl+C to stop it, and run the same command again to reset the chain to the saved baseline. If port 5050 is busy, use `STARKNET_DEVNET_PORT=5051 dart run melos run devnet:start`. Setup uses temporary loopback ports and creates a fresh baseline on each run.

Set `STARKNET_DEVNET_BIN` to an absolute path to Devnet 0.12.0 to use that executable in the Devnet commands. To restore an existing snapshot without the local toolchain, `devnet:start` can use the pinned Docker image.

The separate signed-write suite, `bash validation/write_devnet.sh prebuilt`, also uses the project-local Devnet from `starknet:setup`. It honors `STARKNET_DEVNET_BIN` and can use the pinned Docker image if neither binary is available.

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

The test seeds two independent Devnets with `sncast` and compares their contract addresses and class hashes. It restores both baselines, checks the four contract classes and seeded values through the public Dart SDK, then independently signs a Counter invoke and submits it through `RpcProvider.addInvokeTransaction`. It verifies a successful mined receipt, checks that the count increased to 2, and restores the original dump to confirm the count returns to 1. The receiver check covers deployment and initial storage. The test uses temporary snapshots and ports, so it can run while your manual Devnet is running. Linux CI runs `starknet:setup`, `contracts:build`, and `devnet:test-contracts` alongside the existing read and write suites.

## Verification on 10 December 2026

- Project-local installation and both repeat runs passed on WSL Linux x64. The repeat runs reused the installed tools and preserved the WSL shell profile. Foundry's requirements check passed with Scarb 2.18.0 and Universal Sierra Compiler 2.12.0.
- The checked-in Linux CI step ran verbatim on WSL, including verification of the asdf 0.18.0 archive, the Scarb build, and the full deployment and restore suite.
- `sncast` declarations and deployments on Devnet 0.12.0 reproduced all four Sierra hashes, compiled class hashes, and addresses from the existing baseline. The signed Counter increment passed through Dart 3.14.2, and a fresh restore returned the count to 1. A deliberately corrupted scratch state file was rejected in the snapshot checksum check.
- `bash validation/write_devnet.sh prebuilt` passed on WSL without Docker or a `STARKNET_DEVNET_BIN` override. It selected the project-local Devnet and passed the JIT and relocated AOT read checks and independently signed invoke, declare, and deploy-account checks. Windows Dart format and analysis passed for the contract smoke driver.
- Scarb 2.6.2 built all four contracts with the checked-in dependency lock. [Artifact comparison](fixtures/cairo-2.6.2/README.md)
- The hosted workflow and the optional Docker restore remain pending verification.
