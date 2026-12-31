#!/usr/bin/env bash
# Run Cangjie static offline fixture tests for a set of exchanges.
# Usage:
#   bash cangjie/scripts/test-offline.sh request [exchange ...]
#   bash cangjie/scripts/test-offline.sh response [exchange ...]
#   bash cangjie/scripts/test-offline.sh both [exchange ...]
# Defaults to the representative parity set (override via args or CANGJIE_OFFLINE_EXCHANGES).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -lt 1 ]; then
    echo "usage: bash cangjie/scripts/test-offline.sh <request|response|both> [exchange ...]" >&2
    exit 2
fi

MODE="$1"
shift
case "$MODE" in
    request|response|both) ;;
    *)
        echo "test-offline: unknown mode '$MODE' (expected request, response or both)" >&2
        exit 2
        ;;
esac

if [ "$#" -gt 0 ]; then
    IDS=("$@")
else
    read -r -a IDS <<< "${CANGJIE_OFFLINE_EXCHANGES:-bitstamp coinbase kraken bitvavo bithumb bitso okx extended delta hollaex}"
fi

FAILED=0
for id in "${IDS[@]}"; do
    if [ "$MODE" = "both" ]; then
        if ! bash "$SCRIPT_DIR/test-runner.sh" "$id" "--requestTests" "--responseTests"; then
            FAILED=1
        fi
    else
        if ! bash "$SCRIPT_DIR/test-runner.sh" "$id" "--${MODE}Tests"; then
            FAILED=1
        fi
    fi
done

if [ "$FAILED" -ne 0 ]; then
    exit 1
fi
exit 0