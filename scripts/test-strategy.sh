#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=scripts/mt5-env.sh
source "$script_dir/mt5-env.sh"

source_tree=${1:?Provide the MQL5 source directory}
output_dir=${2:?Provide the output directory}
tester_config="$script_dir/../tests/strategy/tester.ini"

if [[ ! "${MT5_LOGIN:-}" =~ ^[1-9][0-9]*$ || -z "${MT5_PASSWORD:-}" || -z "${MT5_SERVER:-}" ]]; then
    printf 'Set MT5_LOGIN, MT5_PASSWORD, and MT5_SERVER for an MT5 demo account.\n' >&2
    exit 1
fi
if [[ "$MT5_PASSWORD$MT5_SERVER" == *[$'\r\n']* ]]; then
    printf 'MT5_PASSWORD and MT5_SERVER must be single-line values.\n' >&2
    exit 1
fi

strategy_dir="$output_dir/strategy"
shopt -s nullglob
mkdir -p "$strategy_dir"
strategy_dir=$(realpath "$strategy_dir")
rm -f -- "$strategy_dir"/{terminal-output.log,terminal.log,tester.log,agent.log,report.htm,report*.png}
env -u MT5_LOGIN -u MT5_PASSWORD -u MT5_SERVER \
    "$script_dir/compile.sh" "$source_tree" "$output_dir"

mt5_start_session
trap mt5_cleanup_session EXIT

mt5_dir="$work_dir/mt5"
expert_dir="$mt5_dir/MQL5/Experts/Mt5Bot"
mkdir -p "$expert_dir"
cp -- "$mt5_home/terminal64.exe" "$mt5_home/metatester64.exe" "$mt5_dir/"
cp -- "$mt5_home/metaeditor64.exe" "$mt5_dir/MetaEditor64.exe"
cp -- "$output_dir/Mt5Bot.ex5" "$expert_dir/"

config="$mt5_dir/tester.ini"
(
    # Keep the credentials in the private working directory and out of artifacts.
    umask 077
    {
        printf '[Common]\r\nLogin=%s\r\nPassword=%s\r\nServer=%s\r\nKeepPrivate=0\r\n\r\n' \
            "$MT5_LOGIN" "$MT5_PASSWORD" "$MT5_SERVER"
        sed 's/\r$//; s/$/\r/' "$tester_config"
    } > "$config"
)
unset MT5_LOGIN MT5_PASSWORD MT5_SERVER

terminal_status=0
(
    cd "$mt5_dir"
    timeout --kill-after=10s 4m xvfb-run -a -e /dev/stderr wine ./terminal64.exe \
        /portable "/config:Z:${config//\//\\}"
) > "$strategy_dir/terminal-output.log" 2>&1 || terminal_status=$?

write_journal() {
    local destination=$1
    shift
    if (( $# )); then
        iconv -f UTF-16 -t UTF-8 "$@" | tr -d '\r' > "$strategy_dir/$destination"
    fi
}

write_journal terminal.log "$mt5_dir"/logs/*.log
write_journal tester.log "$mt5_dir"/Tester/logs/*.log
write_journal agent.log "$mt5_dir"/Tester/Agent-*/logs/*.log

if [[ -s "$mt5_dir/report.htm" ]]; then
    cp -- "$mt5_dir/report.htm" "$mt5_dir"/report*.png "$strategy_dir/"
fi

if (( terminal_status != 0 )); then
    printf 'MetaTrader Strategy Tester exited with status %s. See %s.\n' "$terminal_status" "$strategy_dir" >&2
    exit 1
fi

if [[ ! -s "$strategy_dir/report.htm" || ! -s "$strategy_dir/tester.log" ]] || \
    ! grep -E -m 1 'EURUSD,M1: [1-9][0-9]* ticks, [1-9][0-9]* bars generated\..*Test passed' \
        "$strategy_dir/tester.log"; then
    printf 'The Strategy Tester did not finish the EURUSD M1 backtest with a report. See %s.\n' \
        "$strategy_dir" >&2
    exit 1
fi
