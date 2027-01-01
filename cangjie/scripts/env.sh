#!/usr/bin/env bash
# Shared Cangjie toolchain environment for cangjie/scripts/*.sh.
# Source this file from bash: `. "$SCRIPT_DIR/env.sh"`
#
# Resolution order for the compiler:
#   $CJC  ->  the first of (cjc on PATH, $CANGJIE_HOME/bin/cjc,
#             $HOME/Library/Cangjie/<cjc-version>/bin/cjc, $HOME/.cangjie/<cjc-version>/bin/cjc)
#             whose `--version` matches `cjc-version` in cangjie/cjpm.toml (or the first existing
#             one when none matches, which then fails the version check below).
# An explicit `$CJC` is always honored, even with a mismatched version.

CJ_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CJ_REPO_ROOT="$(cd "$CJ_SCRIPT_DIR/../.." && pwd)"
CJ_SRC="$CJ_REPO_ROOT/cangjie/src"
CJ_PKG_TOML="$CJ_REPO_ROOT/cangjie/cjpm.toml"

CJ_EXPECTED_VERSION="1.2.1"
if [ -f "$CJ_PKG_TOML" ]; then
    _cj_parsed_version="$(sed -nE 's/^[[:space:]]*cjc-version[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "$CJ_PKG_TOML" | head -1)"
    if [ -n "$_cj_parsed_version" ]; then
        CJ_EXPECTED_VERSION="$_cj_parsed_version"
    fi
fi

_cj_cjc_matches() {
    local bin="$1"
    case "$("$bin" --version 2>&1 || true)" in
        *"Cangjie Compiler: ${CJ_EXPECTED_VERSION}"*) return 0 ;;
        *) return 1 ;;
    esac
}

_cj_find_cjc() {
    if [ -n "${CJC:-}" ]; then
        printf '%s' "$CJC"
        return
    fi
    local first=""
    local candidate=""
    local home="${HOME:-}"
    local cj_home="${CANGJIE_HOME:-}"
    for candidate in \
        "$(command -v cjc 2>/dev/null || true)" \
        "${cj_home:+$cj_home/bin/cjc}" \
        "${home:+$home/Library/Cangjie/${CJ_EXPECTED_VERSION}/bin/cjc}" \
        "${home:+$home/.cangjie/${CJ_EXPECTED_VERSION}/bin/cjc}"; do
        if [ -z "$candidate" ] || [ ! -x "$candidate" ]; then
            continue
        fi
        if [ -z "$first" ]; then
            first="$candidate"
        fi
        if _cj_cjc_matches "$candidate"; then
            printf '%s' "$candidate"
            return
        fi
    done
    if [ -n "$first" ]; then
        printf '%s' "$first"
    fi
}

CJC_BIN="$(_cj_find_cjc)"
if [ -z "$CJC_BIN" ] || [ ! -x "$CJC_BIN" ]; then
    echo "cangjie: cannot find cjc (set CJC=/path/to/cjc, add it to PATH, or install SDK ${CJ_EXPECTED_VERSION})" >&2
    exit 1
fi
export CJC_BIN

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
# cjc resolves the standard library and runtime through CANGJIE_HOME; align it with the selected
# compiler so an SDK pinned elsewhere in the user's shell profile cannot feed another stdlib.
if [ -n "$CJ_SDK_ROOT" ]; then
    CANGJIE_HOME="$CJ_SDK_ROOT"
    export CANGJIE_HOME
fi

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