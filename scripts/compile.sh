#!/usr/bin/env bash
set -euo pipefail

source_tree=${1:-/src/MQL5}
output_dir=${2:-/out}
toolchain_dir=${3:-/opt/mt5}
entrypoint=Experts/Mt5Bot/Mt5Bot.mq5
work_dir=$(mktemp -d)
export HOME="$work_dir/home"
export WINEPREFIX="$work_dir/prefix"
trap 'wineserver -k 2>/dev/null || true; rm -rf -- "$work_dir"' EXIT

mkdir -p "$HOME" "$output_dir"
rm -f -- "$output_dir"/{Mt5Bot.ex5,compile.log,metaeditor-output.log,toolchain.txt,SHA256SUMS}

if [[ ! -f "$source_tree/$entrypoint" ]]; then
    printf 'EA source is missing: %s\n' "$source_tree/$entrypoint" >&2
    exit 1
fi

# Give MetaEditor a writable portable installation. Keep the checkout read-only.
mt5_dir="$work_dir/mt5"
mkdir -p "$mt5_dir"
cp -R "$toolchain_dir/." "$mt5_dir/"
cp -R "$source_tree/." "$mt5_dir/MQL5/"

source_file="$mt5_dir/MQL5/$entrypoint"
compiled_file=${source_file%.mq5}.ex5
compiler_log=${source_file%.mq5}.log
rm -f -- "$compiled_file" "$compiler_log"

(
    wine --version
    cd "$toolchain_dir"
    sha256sum metaeditor64.exe
) > "$output_dir/toolchain.txt"

# Z: maps to the Linux filesystem in the fresh Wine prefix.
windows_mql5="Z:${mt5_dir//\//\\}\\MQL5"
windows_source="Z:${source_file//\//\\}"
compiler_status=0
timeout --kill-after=10s 2m xvfb-run -a -e /dev/stderr wine "$mt5_dir/metaeditor64.exe" \
    /portable "/compile:$windows_source" "/include:$windows_mql5" /log \
    > "$output_dir/metaeditor-output.log" 2>&1 || compiler_status=$?

if [[ -s "$compiler_log" ]]; then
    # MetaEditor writes a UTF-16 log with a BOM. Keep a readable log for CI.
    bom=$(od -An -N2 -tx1 "$compiler_log" | tr -d ' \n')
    case "$bom" in
        fffe|feff) iconv -f UTF-16 -t UTF-8 "$compiler_log" ;;
        *) cat "$compiler_log" ;;
    esac | tr -d '\r' > "$output_dir/compile.log"
    cat "$output_dir/compile.log"
fi

# MetaEditor can return 1 after a successful compile.
if (( compiler_status > 1 )); then
    cat "$output_dir/metaeditor-output.log" >&2
    printf 'MetaEditor invocation failed with status %s.\n' "$compiler_status" >&2
    exit 1
fi

if [[ ! -s "$output_dir/compile.log" ]]; then
    cat "$output_dir/metaeditor-output.log" >&2
    printf 'MetaEditor did not write a compiler log.\n' >&2
    exit 1
fi

result=$(awk '/^[[:space:]]*Result:/ { result = $0 } END { print result }' "$output_dir/compile.log")
if [[ ! "$result" =~ ^[[:space:]]*Result:[[:space:]]+0[[:space:]]errors,[[:space:]]+[0-9]+[[:space:]]warnings(,|$) ]] \
    || [[ ! -s "$compiled_file" ]]; then
    printf 'Compilation requires a zero-error result and a fresh EX5.\n' >&2
    exit 1
fi

cp -- "$compiled_file" "$output_dir/Mt5Bot.ex5"
(cd "$output_dir" && sha256sum Mt5Bot.ex5 > SHA256SUMS)
