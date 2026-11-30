#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=scripts/mt5-env.sh
source "$script_dir/mt5-env.sh"

check_platform() {
    # shellcheck disable=SC1091
    source /etc/os-release
    local distribution="$ID:${VERSION_CODENAME:-}"
    if [[ "$(dpkg --print-architecture)" != amd64 ||
        ( "$distribution" != debian:trixie && "$distribution" != ubuntu:noble ) ]]; then
        mt5_fail 'MT5 setup supports Debian 13 (trixie) and Ubuntu 24.04 (noble) on amd64.'
    fi
}

install_dependencies() {
    if (( EUID != 0 )); then
        command -v sudo >/dev/null || mt5_fail 'Run setup.sh dependencies as root to install system packages.'
        sudo -- "$script_dir/setup.sh" dependencies
        return
    fi

    export DEBIAN_FRONTEND=noninteractive
    dpkg --add-architecture i386
    apt-get -o Acquire::Retries=3 update
    apt-get -o Acquire::Retries=3 install -y --no-install-recommends ca-certificates curl

    install -d -m 0755 /etc/apt/keyrings
    curl --fail --show-error --silent --location --retry 3 --max-time 120 \
        https://dl.winehq.org/wine-builds/winehq.key -o /etc/apt/keyrings/winehq-archive.key
    curl --fail --show-error --silent --location --retry 3 --max-time 120 \
        "https://dl.winehq.org/wine-builds/$ID/dists/$VERSION_CODENAME/winehq-$VERSION_CODENAME.sources" \
        -o "/etc/apt/sources.list.d/winehq-$VERSION_CODENAME.sources"
    chmod 0644 /etc/apt/keyrings/winehq-archive.key "/etc/apt/sources.list.d/winehq-$VERSION_CODENAME.sources"

    apt-get -o Acquire::Retries=3 update
    apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
        fonts-liberation libgnutls30t64 make "winehq-stable=${wine_version}.0.0~$VERSION_CODENAME-1" xauth xvfb
}

check_mt5_version() {
    local binary_status=0
    (
        cd -- "$1" || exit
        sha256sum --check --status "$script_dir/mt5.sha256" ||
            sha256sum --check --status "$script_dir/mt5-untagged.sha256"
    ) >&2 || binary_status=$?

    local include_digest
    include_digest=$(
        cd -- "$1"
        find MQL5/Include -type f -print0 | LC_ALL=C sort -z | xargs -0 sha256sum | sha256sum
    )
    if (( binary_status != 0 )); then
        printf 'Installed MT5 binary checksums:\n' >&2
        (
            cd -- "$1"
            sha256sum metaeditor64.exe terminal64.exe metatester64.exe
        ) >&2
        printf 'Installed MQL5/Include checksum: %s\n' "${include_digest%% *}" >&2
        mt5_fail 'MT5 binaries do not match either pinned checksum manifest.'
    fi
    if [[ "${include_digest%% *}" != 1fd2db84e35483308adfcd2339528e2a221fee68884a7a7ea87d9c516ab56dfc ]]; then
        mt5_fail "MT5 standard headers do not match the pinned include tree. Installed checksum: ${include_digest%% *}"
    fi
}

install_mt5() {
    if (( EUID == 0 )); then
        mt5_fail 'Run MT5 installation as a regular user.'
    fi
    mt5_check_commands || mt5_fail 'Install the MT5 system dependencies first.'
    if mt5_check_installation "$mt5_home"; then
        check_mt5_version "$mt5_home"
        printf 'MT5 is ready in %s.\n' "$mt5_home"
        return
    fi
    if [[ -e "$mt5_home" || -L "$mt5_home" ]]; then
        mt5_fail "Incomplete MT5 installation in $mt5_home. Set MT5_HOME to a new directory or move the incomplete installation."
    fi

    mkdir -p -- "$(dirname -- "$mt5_home")"
    staging_dir=$(mktemp -d -- "${mt5_home%/}.XXXXXXXX")
    mt5_start_session
    trap 'mt5_cleanup_session; rm -rf -- "$staging_dir"' EXIT

    curl --fail --show-error --silent --location --retry 3 --max-time 120 \
        --output "$work_dir/mt5setup.exe" https://download.mql5.com/cdn/web/metaquotes.ltd/mt5/mt5setup.exe

    timeout --kill-after=10s 2m xvfb-run -a -e /dev/stderr wineboot --init ||
        mt5_fail 'Wine did not initialize the installation prefix.'
    timeout 45s wineserver -w || mt5_fail 'Wine did not exit after initialization.'

    local installer_status=0
    timeout --kill-after=10s 6m xvfb-run -a -e /dev/stderr \
        wine "$work_dir/mt5setup.exe" /auto || installer_status=$?
    if (( installer_status >= 124 )); then
        mt5_fail "MetaTrader installer failed with status $installer_status."
    fi
    timeout 45s wineserver -w

    local installation="$WINEPREFIX/drive_c/Program Files/MetaTrader 5"
    if [[ ! -s "$installation/MetaEditor64.exe" ||
        ! -s "$installation/terminal64.exe" ||
        ! -s "$installation/metatester64.exe" ]]; then
        mt5_fail 'The installer did not produce the MetaEditor, terminal, and Strategy Tester binaries.'
    fi

    # The first portable launch unpacks the MQL5 standard library.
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
        mt5_fail 'MetaTrader did not unpack the MQL5 standard library.'
    fi
    mt5_stop_wine

    install -m 0644 "$installation/MetaEditor64.exe" "$staging_dir/metaeditor64.exe"
    install -m 0644 "$installation/terminal64.exe" "$installation/metatester64.exe" "$staging_dir/"
    mkdir "$staging_dir/MQL5"
    cp -R "$installation/MQL5/Include" "$staging_dir/MQL5/"
    chmod -R a+rX "$staging_dir"
    mt5_check_installation "$staging_dir" || mt5_fail 'The staged MT5 installation is incomplete.'
    check_mt5_version "$staging_dir"
    if ! mv -T -- "$staging_dir" "$mt5_home"; then
        mt5_check_installation "$mt5_home" || mt5_fail "Could not install MT5 in $mt5_home."
        check_mt5_version "$mt5_home"
    fi
    printf 'MT5 is ready in %s.\n' "$mt5_home"
}

check_platform
case ${1:-all} in
    all)
        mt5_check_commands || install_dependencies
        install_mt5
        ;;
    dependencies) install_dependencies ;;
    install) install_mt5 ;;
    *) mt5_fail "Usage: $0 [dependencies|install]" ;;
esac
