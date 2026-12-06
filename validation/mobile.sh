#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")" && pwd)
case "${1:-}" in
    android|ios) platform=$1 ;;
    *) echo "usage: bash validation/mobile.sh android|ios output_directory [android_device_serial]" >&2; exit 2 ;;
esac
output=${2:?supply an empty output directory}
mkdir -p "$output"
output=$(cd "$output" && pwd)
if [[ -n "$(ls -A "$output")" ]]; then
    echo "output directory must be empty" >&2
    exit 1
fi
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
flutter create --no-pub --project-name mobile_probe --platforms="$platform" "$scratch/mobile_probe"
cd "$scratch/mobile_probe"
flutter pub add "sn_bridge_probe:{path: '$root/bridge'}"
cp "$root/mobile_main.dart" lib/main.dart
if [[ $platform == android ]]; then
    flutter build apk --release --target-platform android-arm64
    cp build/app/outputs/flutter-apk/app-release.apk "$output/"
    unzip -Z1 "$output/app-release.apk" | grep '^lib/arm64-v8a/'
    if [[ -n ${3:-} ]]; then
        adb_target=(adb -s "$3")
        "${adb_target[@]}" shell getprop ro.product.cpu.abilist
        "${adb_target[@]}" shell getconf PAGE_SIZE
        "${adb_target[@]}" install -r --abi arm64-v8a "$output/app-release.apk"
        package=com.example.mobile_probe
        "${adb_target[@]}" shell am force-stop "$package"
        start=$("${adb_target[@]}" shell 'date "+%m-%d %H:%M:%S.%3N"' | tr -d '\r')
        "${adb_target[@]}" shell am start -W -n "$package/.MainActivity"
        for ((i=0; i<60; i++)); do
            "${adb_target[@]}" logcat -d -T "$start" -s flutter:I > "$output/flutter.log"
            if grep -F 'Bridge 0.0.1 passed sync, 32 async requests, stream, idle cancellation, typed error and close' "$output/flutter.log"; then
                exit 0
            fi
            sleep 1
        done
        echo "No bridge success message from the Android release app" >&2
        exit 1
    fi
else
    flutter build ios --release --no-codesign
    ditto build/ios/iphoneos/Runner.app "$output/device.app"
    flutter build ios --simulator
    ditto build/ios/iphonesimulator/Runner.app "$output/simulator.app"
fi
