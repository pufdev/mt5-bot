#!/usr/bin/env bash

mt5_home=${MT5_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/mt5-bot}
mt5_home=$(realpath -ms -- "$mt5_home")
wine_version=11.0
export PATH="/opt/wine-stable/bin:$PATH"

mt5_fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

mt5_check_commands() {
    local command
    for command in curl make wine wineboot wineserver Xvfb xvfb-run xauth; do
        command -v "$command" >/dev/null || return 1
    done
    [[ "$(wine --version)" == "wine-$wine_version" ]]
}

mt5_check_installation() {
    local directory=$1
    [[ -s "$directory/metaeditor64.exe" &&
        -s "$directory/terminal64.exe" &&
        -s "$directory/metatester64.exe" &&
        -s "$directory/MQL5/Include/Trade/Trade.mqh" ]]
}

mt5_require_toolchain() {
    if ! mt5_check_commands || ! mt5_check_installation "$mt5_home"; then
        mt5_fail "MT5 is unavailable in $mt5_home. Run ./scripts/setup.sh."
    fi
}

mt5_start_session() {
    work_dir=$(mktemp -d)
    export HOME="$work_dir/home" WINEPREFIX="$work_dir/prefix"
    export XDG_CACHE_HOME="$HOME/.cache" XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
    export LC_ALL=C.UTF-8 WINEARCH=wow64 WINEDEBUG=-all,err+all WINEDLLOVERRIDES=mscoree,mshtml=
    mkdir -p "$HOME"
}

mt5_stop_wine() {
    wineserver -k 2>/dev/null || true
    timeout 15s wineserver -w
}

mt5_cleanup_session() {
    mt5_stop_wine || true
    rm -rf -- "$work_dir"
}
