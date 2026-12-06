#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/../.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
cd "$scratch"
name=cargo-audit-x86_64-unknown-linux-musl-v0.23.0
curl -fsSL --retry 3 "https://github.com/rustsec/rustsec/releases/download/cargo-audit/v0.23.0/$name.tgz" -o audit.tgz
echo '4f01c74ed84b2dffd0b1d37012a62cdf2a92c96e25bdf8eec7fcc0d4d3eb7811  audit.tgz' | sha256sum -c -
tar -xzf audit.tgz
binary=$(find . -type f -name cargo-audit -print -quit)
"$binary" audit --db "$scratch/advisories" --file "$root/packages/starknet_native/rust/Cargo.lock"
