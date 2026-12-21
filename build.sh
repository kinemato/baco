#!/usr/bin/env bash

set -e

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$SCRIPT_DIR/src"

TARGET="$(mktemp)"
trap 'rm -f "$TARGET"' EXIT

printf '#!/usr/bin/env bash\n' > "$TARGET"
cat "$SCRIPT_DIR/LICENSE" | sed 's/^/# /' >> "$TARGET"

LOADED=()

function _is_loaded(){
    local loading_file="$1"
    for ld in "${LOADED[@]}"; do
        if [ "$ld" = "$loading_file" ]; then
            return 0
        fi
    done
    return 1
}

function _load_script(){
    local pkg="$1"
    local file="$SRC_DIR/$pkg"
    local dependencies
    if ! [[ -r "$file" ]]; then
        printf 'error: %s is unreadable\n' "$file" >&2
        exit 1
    fi
    mapfile -t dependencies < <( \
        sed -n '0,/^#@META$/p' "$file" | \
        grep '^source ' | \
        grep -v '/debug\.sh"$' | \
        sed -E 's/(^source .*\/)(.*\.sh)("$)/\2/'
    )
    printf 'info: loading [%s] whose dependencies are [%s]\n' "$pkg" "${dependencies[*]}" >&2
    for dp in "${dependencies[@]}"; do
        if ! _is_loaded "$dp"; then
            _load_script "$dp"
        fi
    done
    sed -n '0,/^#@META$/d; p' "$file" | \
        sed -E 's/(^ *)(.*debug::.*$)/\1:/' >> "$TARGET"
    LOADED+=("$pkg")
}

_load_script "baco"

mv "$TARGET" "$SCRIPT_DIR/release/baco"
chmod +x "$SCRIPT_DIR/release/baco"
printf '%s\n'  "$SCRIPT_DIR/release/baco"
