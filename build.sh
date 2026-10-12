#!/usr/bin/env bash

set -e

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$SCRIPT_DIR/src"

if [[ $1 == '--release' || $1 == '--test' ]]; then
    TARGET="$SCRIPT_DIR/release/picker"
    DEPENDENCIES_FILTER='^ *#\. +debug.sh'
    FILE_CONTENT_FILTER='(^$|^ *(# +|#!|#\.|debug_))'
    BANNER=''
    ENTRY_POINTS='\n main "${@}"\n'
else
    TARGET="$SCRIPT_DIR/debug/picker"
    DEPENDENCIES_FILTER='nothing^'
    FILE_CONTENT_FILTER='nothing^'
    BANNER='\n########## %s ##########\n'
    ENTRY_POINTS='\n main "${@}"\n'
fi

if [[ $1 == '--test' ]]; then
    TARGET="$SCRIPT_DIR/test/picker"
    ENTRY_POINTS=''
    printf '' > "$TARGET"
else
    printf '#!/usr/bin/env bash\n' > "$TARGET"
    chmod +x "$TARGET"
fi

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
        return 1
    fi
    mapfile -t dependencies < <(grep '^#\. ' "$file" | grep -vE "$DEPENDENCIES_FILTER" | sed 's/^#\. \+//')
    printf 'info: loading [%s] which dependencies are [%s]\n' "$pkg" "${dependencies[*]}" >&2
    for dp in "${dependencies[@]}"; do
        if ! _is_loaded "$dp"; then
            _load_script "$dp"
        fi
    done
    printf "$BANNER" "src/${pkg}" >> "$TARGET"
    cat "$file" | grep -vE "$FILE_CONTENT_FILTER" >> "$TARGET"
    LOADED+=("$pkg")
}

_load_script "main.sh"

printf "$ENTRY_POINTS" >> "$TARGET"

printf '%s\n' "$TARGET"
