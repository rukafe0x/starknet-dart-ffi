#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
mkdir -p "$temp"/{starknet,starknet_native,consumer/bin}
for pkg in starknet starknet_native; do
    sources=(lib pubspec.yaml)
    if [[ $pkg == starknet_native ]]; then sources+=(hook rust/Cargo.toml rust/Cargo.lock rust/rust-toolchain.toml rust/src rust/crates); fi
    tar -C "$root/packages/$pkg" -cf - "${sources[@]}" | tar -C "$temp/$pkg" -xf -
done
cd "$temp/consumer"
cat >pubspec.yaml <<'YAML'
name: starknet_cli_example
environment:
  sdk: ">=3.14.2 <4.0.0"
dependencies:
  starknet:
    path: ../starknet
dependency_overrides:
  starknet_native:
    path: ../starknet_native
YAML
cp "$root/tool/devnet_smoke.dart" bin/smoke.dart
cp "$root/tool/http_devnet_smoke.dart" bin/http_smoke.dart
cp "$root/benchmarks/phase1.dart" bin/benchmark.dart
cp "$root/benchmarks/http_rpc.dart" bin/http_benchmark.dart
cp "$root/examples/dart_cli/bin/main.dart" bin/example.dart
mkdir -p lib
cp "$root/examples/dart_cli/lib/prepared_transaction.dart" lib/prepared_transaction.dart
dart pub get
dart run bin/http_smoke.dart "$1"
dart run bin/smoke.dart "$1"
dart build cli --target=bin/smoke.dart --output="$temp/out"
dart build cli --target=bin/http_smoke.dart --output="$temp/http-out"
mv "$temp/out/bundle" "$temp/relocated"
mv "$temp/http-out/bundle" "$temp/relocated-http"
cd "$temp"
"$temp/relocated/bin/smoke" "$1"
"$temp/relocated-http/bin/http_smoke" "$1"
cd "$temp/consumer"
dart build cli --target=bin/benchmark.dart --output="$temp/bench"
"$temp/bench/bundle/bin/benchmark" "$1"
dart build cli --target=bin/http_benchmark.dart --output="$temp/http-bench"
"$temp/http-bench/bundle/bin/http_benchmark" "$1"
timeout 2m dart run bin/example.dart "$1"
(
    url=$1
    ws=$(python3 -c 'import sys,urllib.parse as u; print(u.urlsplit(sys.argv[1])._replace(scheme="ws",path="/ws").geturl())' "$url")
    while sleep 1; do
        curl -sf --max-time 3 -H 'Content-Type: application/json' --data '{"jsonrpc":"2.0","id":1,"method":"devnet_createBlock","params":{}}' "$url" >/dev/null || exit 1
    done &
    producer=$!
    trap 'kill "$producer" 2>/dev/null || true; wait "$producer" 2>/dev/null || true' EXIT
    timeout 2m dart run bin/example.dart "$url" "$ws"
)
