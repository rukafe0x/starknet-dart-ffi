#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")" && pwd)
if [[ ${1:-0.12.0} != 0.12.0 ]]; then
    printf '%s\n' 'This harness requires Starknet Devnet 0.12.0. Usage: bash validation/devnet.sh [0.12.0 [command ...]]' >&2
    exit 2
fi
image=docker.io/starknetfoundation/starknet-devnet-rs:0.12.0@sha256:13601e31f94b7e4d0e29007e341d90e5d32df992ae7ae4ad8835f116b55a74db
cargo +1.100.1 build --locked --manifest-path "$root/provider/Cargo.toml"
container=$(docker run --detach --platform linux/amd64 --publish 127.0.0.1::5050 "$image" \
    --host 0.0.0.0 --port 5050 --seed 42 --accounts 0 --block-generation-on demand)
trap 'docker rm --force "$container" >/dev/null' EXIT
address=$(docker port "$container" 5050/tcp)
url="http://$address/rpc"
deadline=$((SECONDS + 60))
until reply=$(curl --silent --fail --max-time 2 -H 'Content-Type: application/json' \
    --data '{"jsonrpc":"2.0","id":1,"method":"starknet_specVersion","params":[]}' "$url"); do
    if (( SECONDS >= deadline )); then
        docker inspect --format '{{.State.Status}} {{.State.ExitCode}}' "$container" >&2
        exit 1
    fi
    sleep 0.25
done
python3 -c 'import json,sys; sys.exit(json.load(sys.stdin).get("result") != "0.10.2")' <<<"$reply"
cargo +1.100.1 run --locked --manifest-path "$root/provider/Cargo.toml" -- "$url"
if (( $# > 1 )); then
    shift
    "$@" "$url"
fi
