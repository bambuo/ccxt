#!/usr/bin/env bash
# Compile one Cangjie exchange (REST inheritance chain, plus the Pro closure when
# cangjie/src/<id>_pro.cj exists) into a static library.
# Usage: bash cangjie/scripts/build-exchange.sh <exchange-id>
# Outputs: ${CJ_OUT:-cangjie/target/ci}/libs/<id>.a, [<id>_pro.a]
# Logs:    ${CJ_OUT:-cangjie/target/ci}/logs/<id>.txt, [<id>_pro.txt]
# Prints one line per built library: "OK <label>" or "FAIL <label>".
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/env.sh"

if [ "$#" -ne 1 ]; then
    echo "usage: bash cangjie/scripts/build-exchange.sh <exchange-id>" >&2
    exit 2
fi
EXCHANGE_ID="$1"
case "$EXCHANGE_ID" in
    ''|*[!A-Za-z0-9]*)
        echo "build-exchange: invalid exchange id '$EXCHANGE_ID'" >&2
        exit 2
        ;;
esac

if [ ! -f "$CJ_SRC/${EXCHANGE_ID}.cj" ]; then
    echo "build-exchange: missing $CJ_SRC/${EXCHANGE_ID}.cj (run the Cangjie transpiler, e.g. npm run pre-transpile-cj && npm run transpileCJRest)" >&2
    exit 1
fi

OUT_DIR="${CJ_OUT:-$CJ_REPO_ROOT/cangjie/target/ci}"
LIBS_DIR="$OUT_DIR/libs"
LOGS_DIR="$OUT_DIR/logs"
mkdir -p "$LIBS_DIR" "$LOGS_DIR"

SRCS=()

class_parent() {
    local file="$1"
    local line
    line="$(grep -m1 '^public open class ' "$file" 2>/dev/null || true)"
    case "$line" in
        *'<: '*)
            printf '%s' "$line" | sed -E 's/.*<: *([A-Za-z0-9_]+).*/\1/'
            ;;
        *)
            printf ''
            ;;
    esac
}

lower_first() {
    local value="$1"
    local first="${value:0:1}"
    local rest="${value:1}"
    printf '%s%s' "$(printf '%s' "$first" | tr 'A-Z' 'a-z')" "$rest"
}

load_runtime_sources() {
    SRCS=()
    local source
    while IFS= read -r source; do
        if [ -n "$source" ]; then
            SRCS+=("$source")
        fi
    done < <(cj_runtime_sources)
}

contains_source() {
    local needle="$1"
    local item
    for item in "${SRCS[@]}"; do
        if [ "$item" = "$needle" ]; then
            return 0
        fi
    done
    return 1
}

collect_rest() {
    local current="$1"
    while :; do
        local file="$CJ_SRC/${current}.cj"
        if [ ! -f "$file" ]; then
            break
        fi
        if contains_source "$file"; then
            break
        fi
        local api="$CJ_SRC/${current}_api.cj"
        if [ ! -f "$api" ]; then
            echo "build-exchange: missing generated API source $api (run the Cangjie transpiler first)" >&2
            return 1
        fi
        SRCS+=("$api" "$file")
        local parent
        parent="$(class_parent "$file")"
        if [ -z "$parent" ] || [ "$parent" = "Exchange" ]; then
            break
        fi
        case "$parent" in
            *Api)
                break
                ;;
        esac
        current="$(lower_first "$parent")"
        if [ ! -f "$CJ_SRC/${current}.cj" ]; then
            echo "build-exchange: missing parent source for class $parent ($CJ_SRC/${current}.cj)" >&2
            return 1
        fi
    done
    return 0
}

collect_pro() {
    local current="$1"
    local file="$CJ_SRC/${current}_pro.cj"
    if [ ! -f "$file" ]; then
        echo "build-exchange: missing pro source $file" >&2
        return 1
    fi
    if contains_source "$file"; then
        return 0
    fi
    SRCS+=("$file")
    if [ -f "$CJ_SRC/${current}.cj" ]; then
        if ! collect_rest "$current"; then
            return 1
        fi
    fi
    local parent
    parent="$(class_parent "$file")"
    if [ -z "$parent" ]; then
        echo "build-exchange: cannot determine parent class of $file" >&2
        return 1
    fi
    case "$parent" in
        *Pro)
            local base="${parent%Pro}"
            if ! collect_pro "$(lower_first "$base")"; then
                return 1
            fi
            ;;
        *)
            if ! collect_rest "$(lower_first "$parent")"; then
                return 1
            fi
            ;;
    esac
    return 0
}

compile_lib() {
    local label="$1"
    local output="$2"
    local log="$3"
    rm -f "$output"
    if "$CJC_BIN" "${SRCS[@]}" --output-type=staticlib -o "$output" -lcurl -Woff unused --error-count-limit all > "$log" 2>&1; then
        echo "OK $label"
        return 0
    fi
    echo "FAIL $label (log: $log)"
    return 1
}

FAILED=0

load_runtime_sources
if ! collect_rest "$EXCHANGE_ID"; then
    echo "FAIL ${EXCHANGE_ID} (source collection failed)"
    exit 1
fi
if ! compile_lib "$EXCHANGE_ID" "$LIBS_DIR/${EXCHANGE_ID}.a" "$LOGS_DIR/${EXCHANGE_ID}.txt"; then
    FAILED=1
fi

if [ -f "$CJ_SRC/${EXCHANGE_ID}_pro.cj" ]; then
    load_runtime_sources
    if ! collect_pro "$EXCHANGE_ID"; then
        echo "FAIL ${EXCHANGE_ID}_pro (source collection failed)"
        FAILED=1
    elif ! compile_lib "${EXCHANGE_ID}_pro" "$LIBS_DIR/${EXCHANGE_ID}_pro.a" "$LOGS_DIR/${EXCHANGE_ID}_pro.txt"; then
        FAILED=1
    fi
fi

if [ "$FAILED" -ne 0 ]; then
    exit 1
fi
exit 0