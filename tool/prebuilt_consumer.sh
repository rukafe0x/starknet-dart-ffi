#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
package="$root/packages/starknet_native"
target=x86_64-unknown-linux-gnu
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$scratch/native-build}"
cargo +1.100.1 build --release --locked --manifest-path "$package/rust/Cargo.toml" --target "$target"
binary=$(realpath "$CARGO_TARGET_DIR/$target/release/libstarknet_native.so")
printf 'Linux x64 native binary (%s bytes before optional stripping)\n' "$(wc -c < "$binary")"
mkdir -p "$scratch/sdk" "$scratch/native/prebuilt/linux-x64" "$scratch/consumer/bin"
cp -R "$root/packages/starknet/lib" "$root/packages/starknet/pubspec.yaml" "$scratch/sdk/"
cp -R "$package/lib" "$package/hook" "$package/pubspec.yaml" "$scratch/native/"
cp "$binary" "$scratch/native/prebuilt/linux-x64/"
checksum=$(sha256sum "$binary" | cut -d' ' -f1)
printf '{"linux-x64":"%s"}\n' "$checksum" > "$scratch/native/prebuilt/manifest.json"
cd "$scratch/consumer"
cat > pubspec.yaml <<'YAML'
name: prebuilt_consumer
environment:
  sdk: ">=3.14.2 <4.0.0"
dependencies:
  starknet:
    path: ../sdk
dependency_overrides:
  starknet_native:
    path: ../native
YAML
cp "$root/tool/http_devnet_smoke.dart" bin/smoke.dart
dart_bin=$(dirname "$(command -v dart)")
export PATH="$dart_bin:/usr/bin:/bin"
if command -v cargo >/dev/null || command -v rustup >/dev/null; then
    echo 'The consumer test requires a PATH without Rust or Cargo' >&2
    exit 1
fi
test ! -d "$scratch/native/rust"
dart pub get
# Exercise the hook in a fresh consumer with an invalid digest before using
# the release manifest. A failure for another reason does not pass this check.
printf '{"linux-x64":"%064d"}\n' 0 > "$scratch/native/prebuilt/manifest.json"
if dart run bin/smoke.dart "$1" > "$scratch/integrity.log" 2>&1; then
    echo 'The prebuilt integrity check unexpectedly accepted the asset' >&2
    exit 1
fi
grep -F 'Starknet native asset checksum mismatch for linux-x64' "$scratch/integrity.log" >/dev/null
printf '{"linux-x64":"%s"}\n' "$checksum" > "$scratch/native/prebuilt/manifest.json"
dart run bin/smoke.dart "$1"
dart build cli --target=bin/smoke.dart --output="$scratch/out"
mv "$scratch/out/bundle" "$scratch/relocated"
(cd "$scratch" && "$scratch/relocated/bin/smoke" "$1")
