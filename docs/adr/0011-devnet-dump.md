# ADR 0011 · Shared Devnet contract dump

**Status** Implemented for Devnet 0.12.0

Restore a versioned dump for manual examples and each contract-backed HTTP suite. Repeated declaration and deployment added eight transactions per seed and required a separate toolchain. The original workflow deployed the four pinned artifacts with Starknet.js. The SDK now performs those deployments. [Current deployment decision](0019-sdk-deployment.md)

Capture full history at generation time. Devnet rejects an archive setting that conflicts with the saved configuration, and historical reads require access to earlier blocks. The dump is tied to a particular Devnet version. Keep its checksum and contract manifest together and verify deployment records on load.

Each suite owns a fresh node. Keep the auxiliary declaration class and deploy-account target out of the initial state so write tests can submit them. Independent packaging and provider checks retain their demand-mined chains. See the [fixture guide](../../validation/devnet-contracts.md).

The Dart test setup owns the node and prepares the fixtures. Requiring a shell to supply a temporary JSON path prevented running a single test in an IDE. A Dart worker watches its parent's input pipe so it can release the node when that parent exits. The tests use fixed independent signatures and expected hashes. [Signed fixture decision](0018-signed-fixtures.md) The [auxiliary Sierra file](../../validation/fixtures/write/manifest.json) is verified locally so each write run can skip downloading Devnet source.
