#!/usr/bin/env bash

[[ "${picker_init_loaded+x}" ]] && return 0
picker_init_loaded=x

source "${PICKER_ROOT}/debug.sh"
#@META

function init::default() {
    g_stdin=''
    [[ -t 0 ]] || \
        IFS= read -r -d '' g_stdin || :
    g_input=''
    g_is_multi=0
    g_is_live=0
    g_replace_pattern='//*'
    g_replace_command=''
    g_filter=('init::default_filter')
}

function init::default_filter() {
    local line
    local lines=()
    mapfile -t lines
    for line in "${lines[@]}"; do
        [[ "$line" =~ $1 ]] \
            && printf '%s\n' "$line" || :
    done
}
