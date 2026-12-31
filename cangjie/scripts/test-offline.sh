#!/usr/bin/env bash
# Run Cangjie static offline fixture tests for a set of exchanges.
# Usage:
#   bash cangjie/scripts/test-offline.sh request [exchange ...]
#   bash cangjie/scripts/test-offline.sh response [exchange ...]
#   bash cangjie/scripts/test-offline.sh both [exchange ...]
#   bash cangjie/scripts/test-offline.sh ws [exchange ...]
# Defaults to the representative parity set (override via args, CANGJIE_OFFLINE_EXCHANGES
# for request/response and CANGJIE_WS_EXCHANGES for ws).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "$#" -lt 1 ]; then
    echo "usage: bash cangjie/scripts/test-offline.sh <request|response|both|ws> [exchange ...]" >&2
    exit 2
fi

MODE="$1"
shift
case "$MODE" in
    request|response|both|ws) ;;
    *)
        echo "test-offline: unknown mode '$MODE' (expected request, response, both or ws)" >&2
        exit 2
        ;;
esac

if [ "$#" -gt 0 ]; then
    IDS=("$@")
elif [ "$MODE" = "ws" ]; then
    read -r -a IDS <<< "${CANGJIE_WS_EXCHANGES:-bitstamp coinbase kraken bitvavo bithumb bybit okx gate binance paradex foxbit blofin bit2me}"
else
    read -r -a IDS <<< "${CANGJIE_OFFLINE_EXCHANGES:-bitstamp coinbase kraken bitvavo bithumb bitso okx extended delta hollaex}"
fi

FAILED=0
for id in "${IDS[@]}"; do
    if [ "$MODE" = "both" ]; then
        if ! bash "$SCRIPT_DIR/test-runner.sh" "$id" "--requestTests" "--responseTests"; then
            FAILED=1
        fi
    elif [ "$MODE" = "ws" ]; then
        if ! bash "$SCRIPT_DIR/test-runner.sh" "$id" "--wsTests"; then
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