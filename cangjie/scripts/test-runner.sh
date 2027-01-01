#!/usr/bin/env bash
# Compile and run one exchange's Cangjie tests.
# Usage:
#   bash cangjie/scripts/test-runner.sh <exchange-id> [--request|--response|--idTests|--baseTests ...]
#   bash cangjie/scripts/test-runner.sh --idTests            # default brokerId set
#   bash cangjie/scripts/test-runner.sh --baseTests          # offline runtime selftest + official base tests
# With no --request/--response/--idTests flags the runner executes the live public
# unified-method tests (loadMarkets/fetchCurrencies/fetchTicker/fetchTickers/fetchOrderBook/
# fetchTrades/fetchOHLCV/fetchStatus/fetchTime). Called by `node run-tests --cangjie ...`.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/env.sh"

EXCHANGE_ID=""
RUN_ARGS=()
for arg in "$@"; do
    case "$arg" in
        --*)
            RUN_ARGS+=("$arg")
            ;;
        *)
            if [ -z "$EXCHANGE_ID" ]; then
                EXCHANGE_ID="$arg"
            else
                RUN_ARGS+=("$arg")
            fi
            ;;
    esac
done

HAS_BASE=false
HAS_BASE_WS=false
HAS_ID=false
HAS_WS=false
NEED_FIXTURES=false
if [ "${#RUN_ARGS[@]}" -gt 0 ]; then
    for arg in "${RUN_ARGS[@]}"; do
        case "$arg" in
            --baseTests|--baseTest) HAS_BASE=true ;;
            --ws) HAS_BASE_WS=true ;;
            --idTests|--idTest) HAS_ID=true ;;
            --wsTests|--wsTest) HAS_WS=true ;;
            --request|--requestTests|--response|--responseTests) NEED_FIXTURES=true ;;
        esac
    done
fi

if [ "$HAS_BASE" = true ] && [ "$HAS_BASE_WS" = true ]; then
    if ! bash "$SCRIPT_DIR/selftest.sh"; then
        echo "[TEST_FAILURE][CANGJIE] base WS tests failed."
        exit 1
    fi
    # Cangjie-native WS base suite: ArrayCache/ArrayCacheBy* semantics, WsOrderBook/Counted/Indexed
    # operations, Client futures/resolve/reject/close/throttle/headers, URL guard and close cleanup.
    BASE_WS_OUT="$CJ_REPO_ROOT/cangjie/target/base_ws_tests"
    mkdir -p "$BASE_WS_OUT"
    WS_BASE_SRCS=()
    while IFS= read -r _cj_src; do
        if [ -n "$_cj_src" ]; then
            WS_BASE_SRCS+=("$_cj_src")
        fi
    done < <(cj_runtime_sources)
    WS_BASE_SRCS+=(
        "$CJ_REPO_ROOT/cangjie/tests/base_test_support.cj"
        "$CJ_REPO_ROOT/cangjie/tests/base_ws_test_manual.cj"
    )
    if ! "$CJC_BIN" "${WS_BASE_SRCS[@]}" -o "$BASE_WS_OUT/base_ws_tests" -lcurl -Woff unused --error-count-limit all; then
        echo "[TEST_FAILURE][CANGJIE] base WS tests failed."
        exit 1
    fi
    set +e
    "$BASE_WS_OUT/base_ws_tests" 2>"$BASE_WS_OUT/base_ws_tests.stderr"
    WS_BASE_STATUS=$?
    set -e
    if [ "$WS_BASE_STATUS" -ne 0 ]; then
        if [ -s "$BASE_WS_OUT/base_ws_tests.stderr" ]; then
            cat "$BASE_WS_OUT/base_ws_tests.stderr" >&2
        fi
        echo "[TEST_FAILURE][CANGJIE] base WS tests failed."
        exit "$WS_BASE_STATUS"
    fi
    echo "base WS tests passed!"
    echo "[INFO][CANGJIE][TEST_SUCCESS] base WS tests passed."
    exit 0
fi

if [ "$HAS_BASE" = true ]; then
    if ! bash "$SCRIPT_DIR/selftest.sh"; then
        echo "[TEST_FAILURE][CANGJIE] base REST tests failed."
        exit 1
    fi
    # Official base tests: transpile ts/src/test/base/test.*.ts (enabled by tests.init.ts) and
    # run them together with the hand-written equivalents in cangjie/tests/base_test_manual.cj.
    BASE_OUT="$CJ_REPO_ROOT/cangjie/target/base_tests"
    if ! (cd "$CJ_REPO_ROOT" && npx tsx build/cangjieBaseTests.ts); then
        echo "[TEST_FAILURE][CANGJIE] base REST tests failed."
        exit 1
    fi
    BASE_SRCS=()
    while IFS= read -r _cj_src; do
        if [ -n "$_cj_src" ]; then
            BASE_SRCS+=("$_cj_src")
        fi
    done < <(cj_runtime_sources)
    for _cj_gen in "$BASE_OUT"/gen/*.cj; do
        BASE_SRCS+=("$_cj_gen")
    done
    BASE_SRCS+=(
        "$BASE_OUT/runner.cj"
        "$CJ_REPO_ROOT/cangjie/tests/base_test_support.cj"
        "$CJ_REPO_ROOT/cangjie/tests/base_test_manual.cj"
    )
    if ! "$CJC_BIN" "${BASE_SRCS[@]}" -o "$BASE_OUT/base_tests" -lcurl -Woff unused --error-count-limit all; then
        echo "[TEST_FAILURE][CANGJIE] base REST tests failed."
        exit 1
    fi
    set +e
    "$BASE_OUT/base_tests" 2>"$BASE_OUT/base_tests.stderr"
    BASE_STATUS=$?
    set -e
    if [ "$BASE_STATUS" -ne 0 ]; then
        if [ -s "$BASE_OUT/base_tests.stderr" ]; then
            cat "$BASE_OUT/base_tests.stderr" >&2
        fi
        echo "[TEST_FAILURE][CANGJIE] base REST tests failed."
        exit "$BASE_STATUS"
    fi
    echo "base REST tests passed!"
    echo "[INFO][CANGJIE][TEST_SUCCESS] base REST tests passed."
    exit 0
fi

if [ "$HAS_ID" = true ] && [ -z "$EXCHANGE_ID" ]; then
    read -r -a IDS <<< "${CANGJIE_ID_EXCHANGES:-binance okx cryptocom bybit kucoin kucoinfutures bitget mexc htx woo bingx phemex blofin hyperliquid coinbaseinternational coinbase woofipro xt paradex hashkey cryptomus derive modetrade backpack toobit weex foxbit bithumb extended bit2me}"
    ID_FAILED=0
    for id in "${IDS[@]}"; do
        if ! bash "$SCRIPT_DIR/test-runner.sh" "$id" "${RUN_ARGS[@]}"; then
            ID_FAILED=1
        fi
    done
    if [ "$ID_FAILED" -ne 0 ]; then
        exit 1
    fi
    echo "[INFO][CANGJIE][TEST_SUCCESS] brokerId tests passed."
    exit 0
fi

case "$EXCHANGE_ID" in
    ''|*[!A-Za-z0-9]*)
        echo "test-runner: usage: bash cangjie/scripts/test-runner.sh <exchange-id> [--request|--response|--wsTests|--idTests|--baseTests]" >&2
        exit 2
        ;;
esac

if [ "$HAS_WS" = true ]; then
    if [ ! -f "$CJ_SRC/${EXCHANGE_ID}_pro.cj" ]; then
        echo "test-runner: missing generated pro source $CJ_SRC/${EXCHANGE_ID}_pro.cj (run npm run pre-transpile-cj && npm run transpileCJPro)" >&2
        exit 1
    fi
elif [ ! -f "$CJ_SRC/${EXCHANGE_ID}.cj" ]; then
    echo "test-runner: missing generated source $CJ_SRC/${EXCHANGE_ID}.cj (run npm run pre-transpile-cj && npx tsx build/cangjieTranspiler.ts ${EXCHANGE_ID})" >&2
    exit 1
fi

lower_first() {
    local value="$1"
    local first="${value:0:1}"
    local rest="${value:1}"
    printf '%s%s' "$(printf '%s' "$first" | tr 'A-Z' 'a-z')" "$rest"
}

# Collect the Cangjie exchange class closure in derived -> base order so the dispatcher picks
# the most-derived method signatures first (aliases extend their parent exchange class).
CHAIN_FILES=()
current="$EXCHANGE_ID"
if [ "$HAS_WS" = true ]; then
    current="${EXCHANGE_ID}_pro"
fi
while :; do
    file="$CJ_SRC/${current}.cj"
    if [ ! -f "$file" ]; then
        echo "test-runner: missing class source $file" >&2
        exit 1
    fi
    CHAIN_FILES+=("$file")
    line="$(grep -m1 '^public open class ' "$file" 2>/dev/null || true)"
    parent=""
    case "$line" in
        *'<: '*)
            parent="$(printf '%s' "$line" | sed -E 's/.*<: *([A-Za-z0-9_]+).*/\1/')"
            ;;
    esac
    if [ -z "$parent" ] || [ "$parent" = "Exchange" ]; then
        break
    fi
    case "$parent" in
        *Pro)
            pro_base="${parent%Pro}"
            pro_name="$(lower_first "$pro_base")_pro.cj"
            pro_file="$CJ_SRC/$pro_name"
            if [ ! -f "$pro_file" ]; then
                echo "test-runner: missing Pro parent source $pro_file" >&2
                exit 1
            fi
            current="${pro_name%.cj}"
            ;;
        *Api)
            api_base="${parent%Api}"
            api_name="$(lower_first "$api_base")_api.cj"
            api_file="$CJ_SRC/$api_name"
            if [ ! -f "$api_file" ]; then
                echo "test-runner: missing API source $api_file" >&2
                exit 1
            fi
            CHAIN_FILES+=("$api_file")
            break
            ;;
        *)
            current="$(lower_first "$parent")"
            ;;
    esac
done

OUT_DIR="${CJ_TEST_OUT:-$CJ_REPO_ROOT/cangjie/target/tests}"
mkdir -p "$OUT_DIR"
DISPATCH="$OUT_DIR/dispatch_${EXCHANGE_ID}.cj"
BIN="$OUT_DIR/test_${EXCHANGE_ID}"

# Feed the fixture JSON + generated Cangjie sources to the dispatcher generator on stdin.
# Live unified-method and --idTests runs do not need static fixture methods in the dispatcher.
{
    printf 'ID=%s\n' "$EXCHANGE_ID"
    if [ "$HAS_WS" = true ]; then
        fixture="$CJ_REPO_ROOT/ts/src/test/static/ws/$EXCHANGE_ID.json"
        if [ -f "$fixture" ]; then
            printf '===CCXT_CJ_FIXTURE_BEGIN=== ws\n'
            cat "$fixture"
            printf '\n===CCXT_CJ_FIXTURE_END===\n'
        fi
    elif [ "$NEED_FIXTURES" = true ]; then
        for kind in request response; do
            fixture="$CJ_REPO_ROOT/ts/src/test/static/$kind/$EXCHANGE_ID.json"
            if [ -f "$fixture" ]; then
                printf '===CCXT_CJ_FIXTURE_BEGIN=== %s\n' "$kind"
                cat "$fixture"
                printf '\n===CCXT_CJ_FIXTURE_END===\n'
            fi
        done
    fi
    for file in "${CHAIN_FILES[@]}" "$CJ_SRC/exchange_base.cj"; do
        printf '===CCXT_CJ_SOURCE_BEGIN=== %s\n' "$(basename "$file")"
        cat "$file"
        printf '\n===CCXT_CJ_SOURCE_END===\n'
    done
} | (cd "$CJ_REPO_ROOT" && npx tsx build/cangjieTestDispatch.ts) > "$DISPATCH"

SRCS=()
while IFS= read -r source; do
    if [ -n "$source" ]; then
        SRCS+=("$source")
    fi
done < <(cj_runtime_sources)
SRCS+=("${CHAIN_FILES[@]}")

if ! "$CJC_BIN" "${SRCS[@]}" "$DISPATCH" "$CJ_REPO_ROOT/cangjie/tests/test_runner.cj" -o "$BIN" -lcurl -Woff unused --error-count-limit all; then
    echo "test-runner: compile failed for ${EXCHANGE_ID}" >&2
    exit 1
fi

export CCXT_ROOT="$CJ_REPO_ROOT"
cd "$CJ_REPO_ROOT"
STDERR_LOG="$OUT_DIR/test_${EXCHANGE_ID}.stderr"
set +e
if [ "${#RUN_ARGS[@]}" -gt 0 ]; then
    "$BIN" "$EXCHANGE_ID" "${RUN_ARGS[@]}" 2>"$STDERR_LOG"
else
    "$BIN" "$EXCHANGE_ID" 2>"$STDERR_LOG"
fi
STATUS=$?
set -e
# Cangjie's spawn runtime prints exception stack traces even when the Future receiver catches
# them (e.g. request fixtures that stop after sign()). Keep that noise out of the successful
# run-tests stream; surface it if the runner exits non-zero.
if [ "$STATUS" -ne 0 ] && [ -s "$STDERR_LOG" ]; then
    cat "$STDERR_LOG" >&2
fi
exit "$STATUS"