# Cairo 2.6.2 Devnet contracts

These test fixtures come from the pinned [focustree/starknet.dart contract directory](https://github.com/focustree/starknet.dart/tree/3f1720a8f7b1094993144ca2ba92e840b7f98d29/contracts/v2.6.2). The [artifact manifest](artifacts/manifest.json) pins the source commit and the SHA-256 of each checked-in Sierra and CASM file. The MyToken source and artifacts use OpenZeppelin Cairo Contracts v0.10.0 under the [MIT license](LICENSE-OpenZeppelin.txt).

The Scarb package builds Counter, MyToken, the L2 receiver, and the Phase 6 NFT fixture. The original Hello Sierra/CASM pair remains pinned in `artifacts/` for snapshot verification and reproduction. The receiver Sierra/CASM pair uses its upstream `l1_l2_receiver` filename in `artifacts/`.

To rebuild for inspection, run `dart run melos run contracts:build` from the workspace root after `starknet:setup`. It uses Scarb 2.6.2 and writes outputs under `target/dev/` in this package. The receiver built as part of this package uses the `contract2_l2_receiver` prefix. If updating the tracked artifacts, review the compiler output and lockfile, copy both files for each changed class under their existing names, update the SHA-256 entries, then [regenerate and test the shared dump](../../devnet-contracts.md#regenerate-the-shared-dump) from the workspace root.

A historical Scarb rebuild produced byte-identical Sierra and CASM for Counter, Hello, and MyToken, and byte-identical CASM for the receiver. The receiver's Sierra program and entry points also matched. Its ABI event and debug names use the local `contract2` package prefix. Seeding uses the pinned upstream receiver Sierra, which retains the `l1` prefix.

The [Devnet guide](../../devnet-contracts.md) covers deployment, snapshot restore, and the Dart smoke test.
