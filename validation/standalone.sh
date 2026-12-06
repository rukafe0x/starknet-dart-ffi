#!/usr/bin/env bash
set -euo pipefail

bridge=$(cd "$(dirname "$0")/bridge" && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
mkdir "$scratch/package" "$scratch/consumer"
# Include only the files that a consumer receives. Excluding local build
# products also prevents a conventional FRB loader from masking asset errors.
tar -C "$bridge" -cf - lib hook pubspec.yaml rust/Cargo.toml rust/Cargo.lock \
    rust/rust-toolchain.toml rust/src | tar -C "$scratch/package" -xf -
cd "$scratch/consumer"
cat > pubspec.yaml <<'YAML'
name: clean_probe_consumer
environment:
  sdk: ">=3.14.2 <4.0.0"
dependencies:
  sn_bridge_probe:
    path: ../package
YAML
mkdir bin
cp "$bridge/bin/qualify.dart" bin/
dart pub get
timeout 10m dart run bin/qualify.dart
dart build cli --target=bin/qualify.dart --output="$scratch/output"
mv "$scratch/output/bundle" "$scratch/relocated"
cd "$scratch"
timeout 30s "$scratch/relocated/bin/qualify"
