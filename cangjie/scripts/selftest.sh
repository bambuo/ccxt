#!/usr/bin/env bash
# Compile and run the offline Cangjie runtime selftest (cangjie/src/selftest.cj).
# Usage: bash cangjie/scripts/selftest.sh
# Output directory: ${CJ_OUT:-${TMPDIR:-/tmp}/ccxt-cangjie}
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/env.sh"

OUT_DIR="${CJ_OUT:-${TMPDIR:-/tmp}/ccxt-cangjie}"
mkdir -p "$OUT_DIR"
BIN="$OUT_DIR/selftest"

SOURCES=()
while IFS= read -r _cj_src; do
    if [ -n "$_cj_src" ]; then
        SOURCES+=("$_cj_src")
    fi
done < <(cj_runtime_sources)
SOURCES+=("$CJ_SRC/selftest.cj")

"$CJC_BIN" "${SOURCES[@]}" -o "$BIN" -lcurl -Woff unused --error-count-limit all

set +e
RUN_OUTPUT="$("$BIN" 2>&1)"
RUN_STATUS=$?
set -e
printf '%s\n' "$RUN_OUTPUT"
if [ "$RUN_STATUS" -ne 0 ]; then
    echo "selftest.sh: FAIL (selftest exited ${RUN_STATUS})" >&2
    exit "$RUN_STATUS"
fi
case "$RUN_OUTPUT" in
    *"selftest: all ok"*)
        echo "selftest.sh: OK"
        ;;
    *)
        echo "selftest.sh: FAIL (missing 'selftest: all ok' in output)" >&2
        exit 1
        ;;
esac