#!/usr/bin/env bash
# Run via: bash validation/devnet.sh 0.12.0 bash tool/android_devnet.sh DEVICE_SERIAL
set -euo pipefail
device=${1:?supply an Android device serial}
url=${2:?supply the host loopback Devnet RPC URL}
host_port=$(python3 -c 'import sys, urllib.parse as u; url=u.urlsplit(sys.argv[1]); assert url.hostname in ("127.0.0.1","localhost"); print(url.port or 80)' "$url")
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root/examples/flutter_app"
adb_target=(adb -s "$device")
"${adb_target[@]}" shell getprop ro.product.cpu.abilist
"${adb_target[@]}" shell getconf PAGE_SIZE
# Let ADB allocate a free device-side port to avoid replacing a user's forwarding rule.
port=$("${adb_target[@]}" reverse tcp:0 "tcp:$host_port" | tr -d '\r')
trap '"${adb_target[@]}" reverse --remove "tcp:$port" >/dev/null' EXIT
flutter build apk --release --target-platform android-arm64 --target tool/smoke_app.dart --dart-define="STARKNET_HTTP=http://127.0.0.1:$port/rpc"
"${adb_target[@]}" install -r --abi arm64-v8a build/app/outputs/flutter-apk/app-release.apk
package=dev.starknet.starknet_flutter_example
"${adb_target[@]}" shell am force-stop "$package"
"${adb_target[@]}" shell am start -W -n "$package/.MainActivity"
for ((i=0;i<90;i++)); do
    app_pid=$("${adb_target[@]}" shell pidof "$package" | tr -d '\r' || true)
    if [[ -n $app_pid ]]; then
        log=$("${adb_target[@]}" logcat --pid="$app_pid" -d -s flutter:I)
        if [[ $log == *'Starknet Android Devnet integration passed'* ]]; then
            echo 'Android SDK integration passed'
            exit 0
        fi
    fi
    sleep 1
done
echo 'Android release integration timed out' >&2
exit 1
