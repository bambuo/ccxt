#!/usr/bin/env bash
# Run Cangjie static offline fixture tests for a set of exchanges.
# Usage:
#   bash cangjie/scripts/test-offline.sh request [exchange ...]
#   bash cangjie/scripts/test-offline.sh response [exchange ...]
#   bash cangjie/scripts/test-offline.sh both [exchange ...]
#   bash cangjie/scripts/test-offline.sh ws [exchange ...]
# Defaults to the curated parity set (override via args, CANGJIE_OFFLINE_EXCHANGES
# for request/response and CANGJIE_WS_EXCHANGES for ws). `CANGJIE_OFFLINE_EXCHANGES=all`
# or the single argument `all` expands to every exchange with a static fixture.
# CANGJIE_TEST_JOBS=N runs N exchanges concurrently (default 1).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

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

expand_all_ids() {
    if [ "$MODE" = "ws" ]; then
        ls "$REPO_ROOT"/ts/src/test/static/ws/*.json 2>/dev/null | sed 's#.*/##;s#\.json##' | sort -u | tr '\n' ' '
    else
        {
            ls "$REPO_ROOT"/ts/src/test/static/request/*.json
            ls "$REPO_ROOT"/ts/src/test/static/response/*.json
        } 2>/dev/null | sed 's#.*/##;s#\.json##' | sort -u | tr '\n' ' '
    fi
}

if [ "$#" -gt 0 ]; then
    if [ "$#" -eq 1 ] && [ "$1" = "all" ]; then
        read -r -a IDS <<< "$(expand_all_ids)"
    else
        IDS=("$@")
    fi
elif [ "$MODE" = "ws" ]; then
    WS_SPEC="${CANGJIE_WS_EXCHANGES:-bitstamp coinbase kraken bitvavo bithumb bybit okx gate binance paradex foxbit blofin bit2me}"
    if [ "$WS_SPEC" = "all" ]; then
        read -r -a IDS <<< "$(expand_all_ids)"
    else
        read -r -a IDS <<< "$WS_SPEC"
    fi
else
    OFFLINE_SPEC="${CANGJIE_OFFLINE_EXCHANGES:-bitstamp coinbase kraken bitvavo bithumb bitso okx extended delta hollaex gate bybit bitget polymarket grvt hyperliquid whitebit paradex kucoin bingx htx aster mexc weex toobit phemex woo}"
    if [ "$OFFLINE_SPEC" = "all" ]; then
        read -r -a IDS <<< "$(expand_all_ids)"
    else
        read -r -a IDS <<< "$OFFLINE_SPEC"
    fi
fi

if [ "${#IDS[@]}" -eq 0 ]; then
    echo "test-offline: no exchanges selected" >&2
    exit 1
fi

run_case() {
    local id="$1"
    if [ "$MODE" = "both" ]; then
        bash "$SCRIPT_DIR/test-runner.sh" "$id" "--requestTests" "--responseTests"
    elif [ "$MODE" = "ws" ]; then
        bash "$SCRIPT_DIR/test-runner.sh" "$id" "--wsTests"
    else
        bash "$SCRIPT_DIR/test-runner.sh" "$id" "--${MODE}Tests"
    fi
}

FAILED=0
JOBS="${CANGJIE_TEST_JOBS:-1}"
if ! [[ "$JOBS" =~ ^[0-9]+$ ]] || [ "$JOBS" -lt 1 ]; then
    echo "test-offline: CANGJIE_TEST_JOBS must be a positive integer" >&2
    exit 2
fi

if [ "$JOBS" -eq 1 ] || [ "${#IDS[@]}" -eq 1 ]; then
    for id in "${IDS[@]}"; do
        if ! run_case "$id"; then
            FAILED=1
        fi
    done
else
    TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/cj-offline.XXXXXX")"
    trap 'rm -rf "$TMP_DIR"' EXIT
    offset=0
    count="${#IDS[@]}"
    while [ "$offset" -lt "$count" ]; do
        batch_ids=()
        slot=0
        while [ "$slot" -lt "$JOBS" ] && [ "$offset" -lt "$count" ]; do
            id="${IDS[$offset]}"
            offset=$((offset + 1))
            slot=$((slot + 1))
            batch_ids+=("$id")
            (
                set +e
                run_case "$id" > "$TMP_DIR/$id.log" 2>&1
                status=$?
                echo "$status" > "$TMP_DIR/$id.status"
            ) &
        done
        wait || true
        for id in "${batch_ids[@]}"; do
            if [ -f "$TMP_DIR/$id.log" ]; then
                cat "$TMP_DIR/$id.log"
            fi
            status=1
            if [ -f "$TMP_DIR/$id.status" ]; then
                read -r status < "$TMP_DIR/$id.status" || true
            fi
            if [ "$status" != "0" ]; then
                FAILED=1
            fi
        done
    done
fi

if [ "$FAILED" -ne 0 ]; then
    exit 1
fi
exit 0