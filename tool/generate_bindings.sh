#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root/packages/starknet_native"
flutter_rust_bridge_codegen generate --no-auto-upgrade-dependency
cargo +1.100.1 fmt --manifest-path rust/Cargo.toml --all
