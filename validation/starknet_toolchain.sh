#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
fixtures="$root/validation/fixtures/cairo-2.6.2"
tools="$root/.dart_tool/starknet-tools"
compiler_version=2.12.0
compiler="$tools/universal-sierra-compiler/$compiler_version/universal-sierra-compiler"
export ASDF_DATA_DIR="$tools/asdf"

fail() {
    printf '%s\n' "$1" >&2
    exit 1
}

version_of() {
    awk -v tool="$1" '$1 == tool {sub(/\r$/, "", $2); print $2; exit}' "$2/.tool-versions"
}

installed_binary() {
    printf '%s/installs/%s/%s/bin/%s\n' "$ASDF_DATA_DIR" "$1" "$2" "$3"
}

require_binary() {
    [[ -x $1 ]] || fail "Missing $1. Run dart run melos run starknet:setup first."
}

add_plugin() {
    local tool=$1 repository=$2 revision=$3
    local plugin="$ASDF_DATA_DIR/plugins/$tool"
    if [[ ! -d $plugin ]]; then
        asdf plugin add "$tool" "$repository"
    fi
    if [[ $(git -C "$plugin" rev-parse HEAD) != "$revision" ]]; then
        git -C "$plugin" fetch --quiet "$repository" "$revision"
        git -C "$plugin" checkout --quiet --detach "$revision"
    fi
}

install_tool() {
    if ! asdf where "$1" "$2" >/dev/null 2>&1; then
        asdf install "$1" "$2"
    fi
}

install_compiler() {
    if [[ -x $compiler && $("$compiler" --version) == "universal-sierra-compiler $compiler_version" ]]; then
        return
    fi
    local archive="universal-sierra-compiler-v$compiler_version-x86_64-unknown-linux-gnu.tar.gz"
    local release="https://github.com/software-mansion/universal-sierra-compiler/releases/download/v$compiler_version"
    local checksum=14a105dccd3abc1c542ba428cd3fd19824cc375b62fc3f213be925be7d21c042
    mkdir -p "$(dirname "$compiler")"
    (
        local staging
        staging=$(mktemp -d "$tools/.compiler.XXXXXX")
        trap 'rm -rf -- "$staging"' EXIT
        curl -fsSL --retry 2 --max-time 120 "$release/$archive" -o "$staging/$archive"
        (cd "$staging" && printf '%s  %s\n' "$checksum" "$archive" | sha256sum --check -)
        tar -xzf "$staging/$archive" -C "$staging"
        local executable
        executable=$(find "$staging" -type f -name universal-sierra-compiler -print -quit)
        [[ -x $executable ]] || fail 'Universal Sierra Compiler archive is missing its executable'
        mv -- "$executable" "$compiler"
    )
}

setup() {
    [[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] || fail 'Starknet tool installation requires Linux x86_64 or WSL x86_64'
    command -v asdf >/dev/null || fail 'Install asdf 0.16 or newer and add it to your PATH'
    local asdf_version
    asdf_version=$(asdf --version)
    [[ $asdf_version =~ ^asdf\ version\ v?([0-9]+)\.([0-9]+) ]] &&
        (( BASH_REMATCH[1] > 0 || BASH_REMATCH[2] >= 16 )) ||
        fail 'Use asdf 0.16 or newer'

    mkdir -p "$tools"
    # Foundry's plugin bootstraps a compiler and may edit its shell profile.
    export HOME="$tools/home"
    export XDG_CONFIG_HOME="$HOME/.config" ZDOTDIR="$HOME" ASDF_CONFIG_FILE="$HOME/.asdfrc"
    export PATH="$HOME/.local/bin:$ASDF_DATA_DIR/shims:$PATH"
    mkdir -p "$HOME" "$ASDF_DATA_DIR"
    exec 9>"$tools/install.lock"
    flock 9

    add_plugin scarb https://github.com/software-mansion/asdf-scarb.git 8130c10ce4a0d79c55b74dfd3999e7b51e938e78
    add_plugin starknet-foundry https://github.com/foundry-rs/asdf-starknet-foundry.git 6533a7d30ec0d8642134683b083f68e5dcaf95b9
    add_plugin starknet-devnet https://github.com/ptisserand/asdf-starknet-devnet.git 716357a8c438946d462c2fc05fd0538a572c5e1f

    local scarb legacy_scarb foundry devnet
    scarb=$(version_of scarb "$root")
    legacy_scarb=$(version_of scarb "$fixtures")
    foundry=$(version_of starknet-foundry "$root")
    devnet=$(version_of starknet-devnet "$root")
    install_tool scarb "$scarb"
    install_tool scarb "$legacy_scarb"
    install_tool starknet-foundry "$foundry"
    install_tool starknet-devnet "$devnet"
    install_compiler

    "$(installed_binary scarb "$scarb" scarb)" --version
    "$(installed_binary scarb "$legacy_scarb" scarb)" --version
    "$(installed_binary starknet-foundry "$foundry" sncast)" --version
    "$(installed_binary starknet-foundry "$foundry" snforge)" --version
    "$(installed_binary starknet-devnet "$devnet" starknet-devnet)" --version
    PATH="$ASDF_DATA_DIR/installs/scarb/$scarb/bin:$PATH" UNIVERSAL_SIERRA_COMPILER="$compiler" \
        "$(installed_binary starknet-foundry "$foundry" snforge)" check-requirements
}

case "${1:-}" in
    setup) setup ;;
    build)
        scarb=$(installed_binary scarb "$(version_of scarb "$fixtures")" scarb)
        require_binary "$scarb"
        cd "$fixtures"
        exec "$scarb" build
        ;;
    path)
        case "${2:-}" in
            starknet-devnet) installed_binary starknet-devnet "$(version_of starknet-devnet "$root")" starknet-devnet ;;
            sncast) installed_binary starknet-foundry "$(version_of starknet-foundry "$root")" sncast ;;
            universal-sierra-compiler) printf '%s\n' "$compiler" ;;
            *) fail 'Expected starknet-devnet, sncast or universal-sierra-compiler' ;;
        esac
        ;;
    *) fail 'Usage: bash validation/starknet_toolchain.sh {setup|build|path}' ;;
esac
