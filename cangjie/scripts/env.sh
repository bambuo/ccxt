#!/usr/bin/env bash
# Shared Cangjie toolchain environment for cangjie/scripts/*.sh.
# Source this file from bash: `. "$SCRIPT_DIR/env.sh"`
#
# Resolution order for the compiler:
#   $CJC  ->  cjc on PATH  ->  $CANGJIE_HOME/bin/cjc,
#           ->  $HOME/Library/Cangjie/1.2.1/bin/cjc, $HOME/.cangjie/1.2.1/bin/cjc
# The version is checked against `cjc-version` in cangjie/cjpm.toml.

CJ_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CJ_REPO_ROOT="$(cd "$CJ_SCRIPT_DIR/../.." && pwd)"
CJ_SRC="$CJ_REPO_ROOT/cangjie/src"
CJ_PKG_TOML="$CJ_REPO_ROOT/cangjie/cjpm.toml"

_cj_find_cjc() {
    if [ -n "${CJC:-}" ]; then
        printf '%s' "$CJC"
        return
    fi
    local on_path=""
    on_path="$(command -v cjc 2>/dev/null || true)"
    if [ -n "$on_path" ]; then
        printf '%s' "$on_path"
        return
    fi
    if [ -n "${CANGJIE_HOME:-}" ] && [ -x "$CANGJIE_HOME/bin/cjc" ]; then
        printf '%s' "$CANGJIE_HOME/bin/cjc"
        return
    fi
    if [ -n "${HOME:-}" ]; then
        local candidate=""
        for candidate in \
            "$HOME/Library/Cangjie/1.2.1/bin/cjc" \
            "$HOME/.cangjie/1.2.1/bin/cjc"; do
            if [ -x "$candidate" ]; then
                printf '%s' "$candidate"
                return
            fi
        done
    fi
}

CJC_BIN="$(_cj_find_cjc)"
if [ -z "$CJC_BIN" ] || [ ! -x "$CJC_BIN" ]; then
    echo "cangjie: cannot find cjc (set CJC=/path/to/cjc, add it to PATH, or install SDK 1.2.1)" >&2
    exit 1
fi
export CJC_BIN

CJ_EXPECTED_VERSION="1.2.1"
if [ -f "$CJ_PKG_TOML" ]; then
    _cj_parsed_version="$(sed -nE 's/^[[:space:]]*cjc-version[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "$CJ_PKG_TOML" | head -1)"
    if [ -n "$_cj_parsed_version" ]; then
        CJ_EXPECTED_VERSION="$_cj_parsed_version"
    fi
fi
CJ_VERSION_OUTPUT="$("$CJC_BIN" --version 2>&1 || true)"
case "$CJ_VERSION_OUTPUT" in
    *"Cangjie Compiler: ${CJ_EXPECTED_VERSION}"*) ;;
    *)
        echo "cangjie: cjc version mismatch: expected ${CJ_EXPECTED_VERSION} (from cangjie/cjpm.toml), got: ${CJ_VERSION_OUTPUT}" >&2
        if [ "${CJ_ALLOW_VERSION_MISMATCH:-0}" != "1" ]; then
            exit 1
        fi
        ;;
esac
export CJ_EXPECTED_VERSION

# Locate the SDK root bundled with this cjc (contains envsetup.sh, runtime/, tools/).
CJ_SDK_ROOT=""
if [ -f "$(dirname "$CJC_BIN")/../envsetup.sh" ]; then
    CJ_SDK_ROOT="$(cd "$(dirname "$CJC_BIN")/.." && pwd)"
elif [ -n "${CANGJIE_HOME:-}" ] && [ -d "$CANGJIE_HOME" ]; then
    CJ_SDK_ROOT="$CANGJIE_HOME"
fi
export CJ_SDK_ROOT

# Find the platform-specific runtime library directory (e.g. darwin_aarch64_cjnative,
# linux_x86_64_cjnative) without hard-coding the host architecture.
_cj_platform_dir() {
    local base="$1"
    if [ ! -d "$base" ]; then
        return
    fi
    local arch osname candidate d
    arch="$(uname -m)"
    case "$arch" in
        arm64) arch="aarch64" ;;
        amd64) arch="x86_64" ;;
    esac
    case "$(uname -s)" in
        Darwin) osname="darwin" ;;
        Linux) osname="linux" ;;
        *) osname="unknown" ;;
    esac
    candidate="$base/${osname}_${arch}_cjnative"
    if [ -d "$candidate" ]; then
        printf '%s' "$candidate"
        return
    fi
    for d in "$base"/*_cjnative; do
        if [ -d "$d" ]; then
            printf '%s' "$d"
            return
        fi
    done
}

if [ -n "$CJ_SDK_ROOT" ]; then
    _cj_runtime_lib="$(_cj_platform_dir "$CJ_SDK_ROOT/runtime/lib")"
    if [ -z "$_cj_runtime_lib" ]; then
        _cj_runtime_lib="$(_cj_platform_dir "$CJ_SDK_ROOT/lib")"
    fi
    _cj_lib_path=""
    if [ -n "$_cj_runtime_lib" ]; then
        _cj_lib_path="$_cj_runtime_lib"
    fi
    if [ -d "$CJ_SDK_ROOT/tools/lib" ]; then
        _cj_lib_path="${_cj_lib_path:+${_cj_lib_path}:}$CJ_SDK_ROOT/tools/lib"
    fi
    if [ -n "$_cj_lib_path" ]; then
        case "$(uname -s)" in
            Darwin)
                # Compiled test binaries use @rpath/libcangjie-runtime.dylib; mirror envsetup.sh's fallback path.
                DYLD_FALLBACK_LIBRARY_PATH="${_cj_lib_path}${DYLD_FALLBACK_LIBRARY_PATH:+:${DYLD_FALLBACK_LIBRARY_PATH}}"
                export DYLD_FALLBACK_LIBRARY_PATH
                ;;
            *)
                LD_LIBRARY_PATH="${_cj_lib_path}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
                export LD_LIBRARY_PATH
                ;;
        esac
    fi
fi

# On macOS the linker needs SDKROOT to resolve system libraries (including libcurl).
if [ "$(uname -s)" = "Darwin" ] && [ -z "${SDKROOT:-}" ] && command -v xcrun >/dev/null 2>&1; then
    _cj_sdkroot="$(xcrun --sdk macosx --show-sdk-path 2>/dev/null || true)"
    if [ -n "$_cj_sdkroot" ]; then
        SDKROOT="$_cj_sdkroot"
        export SDKROOT
    fi
fi

# Make the compiler we picked win over any other SDK on PATH.
PATH="$(dirname "$CJC_BIN"):${PATH:-/usr/bin:/bin}"
if [ -n "$CJ_SDK_ROOT" ] && [ -d "$CJ_SDK_ROOT/tools/bin" ]; then
    PATH="${PATH}:$CJ_SDK_ROOT/tools/bin"
fi
export PATH

CJ_RUNTIME_LIST="$CJ_SCRIPT_DIR/runtime-files.txt"

# Print the canonical hand-written runtime source list (absolute paths, one per line).
# cangjie/scripts/runtime-files.txt is the single source of truth shared by every script.
cj_runtime_sources() {
    local line
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            ''|\#*) continue ;;
        esac
        printf '%s/%s\n' "$CJ_SRC" "$line"
    done < "$CJ_RUNTIME_LIST"
}