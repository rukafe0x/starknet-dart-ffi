#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
fixtures="$root/validation/fixtures"
saved="$root/.dart_tool/devnet/contracts"
toolchain="$root/validation/starknet_toolchain.sh"
image=docker.io/starknetfoundation/starknet-devnet-rs:0.12.0@sha256:13601e31f94b7e4d0e29007e341d90e5d32df992ae7ae4ad8835f116b55a74db
mode=${1:-}

fail() {
    printf '%s\n' "$1" >&2
    exit 1
}

case "$mode" in
    setup|start|test) ;;
    *) fail "Usage: bash validation/contract_devnet.sh {setup|start|test}" ;;
esac
devnet_bin=${STARKNET_DEVNET_BIN:-}
if [[ -z $devnet_bin ]]; then
    installed=$(bash "$toolchain" path starknet-devnet)
    if [[ -x $installed ]]; then devnet_bin=$installed; fi
fi
if [[ -n $devnet_bin ]]; then
    version=$("$devnet_bin" --version)
    [[ $version == 'starknet-devnet 0.12.0' ]] || fail 'STARKNET_DEVNET_BIN must be Devnet 0.12.0'
fi

if [[ $mode == start ]]; then
    port=${STARKNET_DEVNET_PORT:-5050}
    [[ $port =~ ^[1-9][0-9]{0,4}$ ]] && (( port <= 65535 )) || fail 'STARKNET_DEVNET_PORT must be between 1 and 65535'
    snapshot=$(python3 "$fixtures/snapshot.py" select "$saved")
    printf 'Restoring %s\nRPC: http://127.0.0.1:%s/rpc\n' "$snapshot" "$port"
    if [[ -n $devnet_bin ]]; then
        exec "$devnet_bin" --host 127.0.0.1 --port "$port" --load-path "$snapshot/state.json"
    fi
    command -v docker >/dev/null || fail 'Run dart run melos run starknet:setup or install Docker to restore this snapshot'
    exec docker run --rm --platform linux/amd64 --publish "127.0.0.1:$port:5050" \
        --mount "type=bind,source=$snapshot/state.json,target=/fixture-state.json,readonly" "$image" \
        --host 0.0.0.0 --port 5050 --load-path /fixture-state.json
fi

sncast=$(bash "$toolchain" path sncast)
export UNIVERSAL_SIERRA_COMPILER
UNIVERSAL_SIERRA_COMPILER=$(bash "$toolchain" path universal-sierra-compiler)
[[ -n $devnet_bin && -x $sncast && -x $UNIVERSAL_SIERRA_COMPILER ]] ||
    fail 'Run dart run melos run starknet:setup before seeding fixtures'

scratch=$(mktemp -d)
pid=
stop_devnet() {
    if [[ -n $pid ]]; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
        pid=
    fi
}
cleanup() {
    stop_devnet || true
    rm -rf -- "$scratch"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

[[ $(node -p 'Number(process.versions.node.split(".")[0])') -ge 22 ]] || fail 'Node.js 22 or newer is required'
mkdir "$scratch/js"
cp "$root/validation/write-fixtures/"{package.json,package-lock.json} "$fixtures/contract_fixture.mjs" "$scratch/js/"
npm --prefix "$scratch/js" ci --prefer-offline --ignore-scripts --no-audit --no-fund

start_devnet() {
    local state=${1:-} port reply
    local -a launch=(--seed 42 --accounts 2 --block-generation-on transaction)
    port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
    if [[ -n $state ]]; then launch=(--load-path "$state"); fi
    "$devnet_bin" --host 127.0.0.1 --port "$port" "${launch[@]}" >"$scratch/devnet.log" 2>&1 &
    pid=$!
    url="http://127.0.0.1:$port/rpc"
    local deadline=$((SECONDS + 60))
    until reply=$(curl --silent --fail --max-time 2 --noproxy 127.0.0.1 -H 'Content-Type: application/json' \
        --data '{"jsonrpc":"2.0","id":1,"method":"starknet_specVersion","params":[]}' "$url"); do
        kill -0 "$pid" 2>/dev/null || fail 'Devnet exited before becoming ready'
        (( SECONDS < deadline )) || fail 'Devnet did not become ready'
        sleep .25
    done
    kill -0 "$pid" 2>/dev/null || fail 'Devnet exited during startup'
    python3 -c 'import json, sys; sys.exit(json.load(sys.stdin).get("result") != "0.10.2")' <<<"$reply" ||
        fail 'Expected Devnet RPC 0.10.2'
}

seed() {
    local snapshot=$1
    mkdir "$snapshot"
    start_devnet
    node "$scratch/js/contract_fixture.mjs" seed "$url" "$fixtures/cairo-2.6.2/artifacts" "$snapshot/contracts.json" "$sncast"
    python3 "$fixtures/snapshot.py" capture "$url" "$snapshot"
    stop_devnet
}

smoke() {
    local snapshot=$1
    shift
    (cd "$root/examples/dart_cli" && dart run tool/devnet_contract_smoke.dart "$url" "$snapshot/contracts.json" "$@")
}

first="$scratch/first"
seed "$first"
if [[ $mode == setup ]]; then
    start_devnet "$first/state.json"
    stop_devnet
    snapshot=$(python3 "$fixtures/snapshot.py" publish "$first" "$saved")
    printf 'Saved Devnet state and contract addresses in %s\n' "$snapshot"
    exit 0
fi

second="$scratch/second"
seed "$second"
python3 "$fixtures/snapshot.py" compare "$first" "$second"
start_devnet "$second/state.json"
smoke "$second"
stop_devnet
start_devnet "$first/state.json"
node "$scratch/js/contract_fixture.mjs" prepare-increment "$url" "$first/contracts.json" "$scratch/increment.json"
smoke "$first" "$scratch/increment.json"
stop_devnet
start_devnet "$first/state.json"
smoke "$first"
