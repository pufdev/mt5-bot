#!/usr/bin/env bash
set -euo pipefail

toolchain_dir=${1:?Provide the toolchain directory}
installer_url=https://download.mql5.com/cdn/web/metaquotes.ltd/mt5/mt5setup.exe
work_dir=$(mktemp -d)
export WINEPREFIX="$work_dir/prefix"
trap 'wineserver -k 2>/dev/null || true; rm -rf -- "$work_dir"' EXIT

curl --fail --show-error --silent --location --retry 3 --max-time 120 \
    --output "$work_dir/mt5setup.exe" "$installer_url"

timeout --kill-after=10s 2m xvfb-run -a -e /dev/stderr wineboot --init
timeout 45s wineserver -w

installer_status=0
timeout --kill-after=10s 6m xvfb-run -a -e /dev/stderr \
    wine "$work_dir/mt5setup.exe" /auto || installer_status=$?
if (( installer_status >= 124 )); then
    printf 'MetaTrader installer failed with status %s.\n' "$installer_status" >&2
    exit 1
fi

timeout 45s wineserver -w

installation="$WINEPREFIX/drive_c/Program Files/MetaTrader 5"
editor="$installation/MetaEditor64.exe"
terminal="$installation/terminal64.exe"
if [[ ! -s "$editor" || ! -s "$terminal" ]]; then
    printf 'MetaTrader installation did not produce the compiler and terminal.\n' >&2
    exit 1
fi

# The terminal unpacks the standard headers on its first portable launch.
# shellcheck disable=SC2016
if ! timeout --kill-after=10s 2m xvfb-run -a -e /dev/stderr bash -c '
    cd "$1"
    wine ./terminal64.exe /portable &
    terminal_pid=$!
    until [[ -s MQL5/Include/Trade/Trade.mqh ]]; do
        kill -0 "$terminal_pid" 2>/dev/null || exit 1
        sleep 1
    done
    sleep 1
' bash "$installation"; then
    printf 'MetaTrader installation did not produce the MQL5 standard library.\n' >&2
    exit 1
fi

wineserver -k 2>/dev/null || true
timeout 15s wineserver -w

install -D -m 0644 "$editor" "$toolchain_dir/metaeditor64.exe"
mkdir -p "$toolchain_dir/MQL5"
cp -R "$installation/MQL5/Include" "$toolchain_dir/MQL5/"
chmod -R a+rX "$toolchain_dir"
