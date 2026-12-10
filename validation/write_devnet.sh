#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
mode=${1:-source}
[[ $mode == source || $mode == prebuilt ]]

devnet_bin=${STARKNET_DEVNET_BIN:-}
if [[ -z $devnet_bin ]]; then
    installed=$(bash "$root/validation/starknet_toolchain.sh" path starknet-devnet)
    if [[ -x $installed ]]; then devnet_bin=$installed; fi
fi
if [[ -z $devnet_bin ]] && ! command -v docker >/dev/null; then
    printf '%s\n' 'Run dart run melos run starknet:setup, set STARKNET_DEVNET_BIN, or install Docker to run the write fixture.' >&2
    exit 1
fi

scratch=$(mktemp -d)
pid=
container=
cleanup() {
    if [[ -n $pid ]]; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
    fi
    if [[ -n $container ]]; then docker rm --force "$container" >/dev/null; fi
    rm -rf -- "$scratch"
}
trap cleanup EXIT

fixture="$scratch/fixture"
mkdir -p "$fixture"
cp "$root/validation/write-fixtures/"{package.json,package-lock.json,devnet.mjs} "$fixture/"
npm --prefix "$fixture" ci --prefer-offline --ignore-scripts --no-audit --no-fund
archive=$scratch/devnet-source.tar.gz
if [[ -n ${STARKNET_DEVNET_SOURCE:-} ]]; then
    cp "$STARKNET_DEVNET_SOURCE" "$archive"
else
    curl -fLsS --max-time 45 --retry 2 https://codeload.github.com/starknet-io/starknet-devnet/tar.gz/refs/tags/v0.12.0 -o "$archive"
fi
echo "c5ed78c09adb0d2eba0fb9db7f3cf9795bdebd77a968b427a25aeb378208b0df  $archive" | sha256sum -c -
tar -xOf "$archive" starknet-devnet-0.12.0/contracts/test_artifacts/cairo1/cairo_1_test.sierra >"$scratch/class.sierra"

if [[ $mode == source ]]; then
    (cd "$root/examples/dart_cli" && dart build cli --target=bin/main.dart --output="$scratch/cli")
fi

if [[ -n $devnet_bin ]]; then
    port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
    "$devnet_bin" --host 127.0.0.1 --port "$port" --seed 42 --accounts 2 --block-generation-on demand >"$scratch/devnet.log" 2>&1 &
    pid=$!
    addr="127.0.0.1:$port"
else
    image=docker.io/starknetfoundation/starknet-devnet-rs:0.12.0@sha256:13601e31f94b7e4d0e29007e341d90e5d32df992ae7ae4ad8835f116b55a74db
    container=$(docker run --detach --platform linux/amd64 --publish 127.0.0.1::5050 "$image" \
        --host 0.0.0.0 --port 5050 --seed 42 --accounts 2 --block-generation-on demand)
    addr=$(docker port "$container" 5050/tcp)
fi
url="http://$addr/rpc"
deadline=$((SECONDS + 60))
until reply=$(curl --silent --fail --max-time 2 -H 'Content-Type: application/json' \
    --data '{"jsonrpc":"2.0","id":1,"method":"starknet_specVersion","params":[]}' "$url"); do
    if (( SECONDS >= deadline )); then
        echo 'Local write fixture did not become ready' >&2
        exit 1
    fi
    sleep .25
done
python3 -c 'import json,sys; sys.exit(json.load(sys.stdin).get("result") != "0.10.2")' <<<"$reply"
if [[ $mode == source ]]; then
    node "$fixture/devnet.mjs" "$url" "$scratch" "$scratch/cli/bundle/bin/main"
else
    SN_WRITE_FIXTURE_SCRATCH="$scratch" bash "$root/tool/prebuilt_consumer.sh" "$url"
fi
