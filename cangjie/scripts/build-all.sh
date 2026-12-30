#!/usr/bin/env bash
# Compile every generated REST and Pro exchange to static libraries in parallel.
# Usage: bash cangjie/scripts/build-all.sh [jobs]    (default jobs: ${JOBS:-4})
# Enumerates ts/src/*.ts (REST) and ts/src/pro/*.ts (Pro), skipping abstract helpers.
# Outputs: ${CJ_OUT:-cangjie/target/ci}/libs/*.a, logs/*.txt, summary.txt
# Exits non-zero if any build fails.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/env.sh"

JOBS="${JOBS:-4}"
if [ "$#" -ge 1 ]; then
    case "$1" in
        ''|*[!0-9]*)
            echo "build-all: expected an optional numeric job count, got '$1'" >&2
            exit 2
            ;;
    esac
    JOBS="$1"
fi
if [ "$JOBS" -lt 1 ]; then
    JOBS=1
fi

OUT_DIR="${CJ_OUT:-$CJ_REPO_ROOT/cangjie/target/ci}"
LIBS_DIR="$OUT_DIR/libs"
LOGS_DIR="$OUT_DIR/logs"
mkdir -p "$LIBS_DIR" "$LOGS_DIR"

is_plain_id() {
    case "$1" in
        ''|*[!A-Za-z0-9]*) return 1 ;;
    esac
    return 0
}

REST_IDS=()
for source in "$CJ_REPO_ROOT"/ts/src/*.ts; do
    if [ ! -f "$source" ]; then
        continue
    fi
    exchange_id="$(basename "$source" .ts)"
    case "$exchange_id" in
        abstract|abstract.*) continue ;;
    esac
    if ! is_plain_id "$exchange_id"; then
        continue
    fi
    REST_IDS+=("$exchange_id")
done

PRO_IDS=()
for source in "$CJ_REPO_ROOT"/ts/src/pro/*.ts; do
    if [ ! -f "$source" ]; then
        continue
    fi
    exchange_id="$(basename "$source" .ts)"
    case "$exchange_id" in
        abstract|abstract.*) continue ;;
    esac
    if ! is_plain_id "$exchange_id"; then
        continue
    fi
    PRO_IDS+=("$exchange_id")
done

if [ "${#REST_IDS[@]}" -eq 0 ] && [ "${#PRO_IDS[@]}" -eq 0 ]; then
    echo "build-all: no exchange sources found under ts/src" >&2
    exit 1
fi

ALL_IDS_FILE="$OUT_DIR/build-ids.txt"
: > "$ALL_IDS_FILE"
if [ "${#REST_IDS[@]}" -gt 0 ]; then
    printf '%s\n' "${REST_IDS[@]}" >> "$ALL_IDS_FILE"
fi
if [ "${#PRO_IDS[@]}" -gt 0 ]; then
    printf '%s\n' "${PRO_IDS[@]}" >> "$ALL_IDS_FILE"
fi
sort -u "$ALL_IDS_FILE" -o "$ALL_IDS_FILE"

missing=0
while IFS= read -r exchange_id; do
    if [ ! -f "$CJ_SRC/${exchange_id}.cj" ] || [ ! -f "$CJ_SRC/${exchange_id}_api.cj" ]; then
        echo "build-all: missing generated sources for '$exchange_id' ($CJ_SRC/${exchange_id}_api.cj); run npm run pre-transpile-cj && npm run transpileCJRest" >&2
        missing=1
    fi
    if [ -f "$CJ_REPO_ROOT/ts/src/pro/${exchange_id}.ts" ] && [ ! -f "$CJ_SRC/${exchange_id}_pro.cj" ]; then
        echo "build-all: missing generated pro source for '$exchange_id' ($CJ_SRC/${exchange_id}_pro.cj); run npm run transpileCJPro" >&2
        missing=1
    fi
done < "$ALL_IDS_FILE"
if [ "$missing" -ne 0 ]; then
    exit 1
fi

TOTAL_EXCHANGES="$(wc -l < "$ALL_IDS_FILE" | tr -d ' ')"
SUMMARY="$OUT_DIR/summary.txt"
WORKER_STDERR="$OUT_DIR/worker-stderr.txt"
: > "$SUMMARY"
: > "$WORKER_STDERR"

set +e
xargs -P "$JOBS" -n 1 bash "$SCRIPT_DIR/build-exchange.sh" < "$ALL_IDS_FILE" > "$SUMMARY" 2> "$WORKER_STDERR"
XARGS_STATUS=$?
set -e

cat "$SUMMARY"
if [ -s "$WORKER_STDERR" ]; then
    echo "--- worker stderr ---" >&2
    cat "$WORKER_STDERR" >&2
fi

OK_COUNT="$(grep -c '^OK ' "$SUMMARY" || true)"
FAIL_COUNT="$(grep -c '^FAIL ' "$SUMMARY" || true)"
echo "build-all: ${TOTAL_EXCHANGES} exchanges (REST + existing Pro), ${OK_COUNT} libs OK, ${FAIL_COUNT} libs FAIL (jobs=${JOBS}, out=${OUT_DIR})"

if [ "$FAIL_COUNT" -ne 0 ] || [ "$XARGS_STATUS" -ne 0 ] || [ "$OK_COUNT" -eq 0 ]; then
    echo "Failed builds:"
    grep '^FAIL ' "$SUMMARY" || true
    while IFS= read -r result_line; do
        case "$result_line" in
            'FAIL '*)
                label="${result_line#FAIL }"
                label="${label%% *}"
                log="$LOGS_DIR/${label}.txt"
                if [ -f "$log" ]; then
                    echo "--- ${label} compiler log (tail) ---"
                    tail -n 25 "$log"
                fi
                ;;
        esac
    done < "$SUMMARY"
    exit 1
fi
echo "build-all: OK"