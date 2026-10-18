#!/usr/bin/env bash

[[ "${picker_main_loaded+x}" ]] && return 0
picker_main_loaded=x

source "${PICKER_ROOT}/init.sh"
source "${PICKER_ROOT}/args.sh"
#@META

function main() {
    init::default
    args::read "$@"
    debug::message 'stdin: %s' "$g_stdin"
    debug::message '\n\tg_input: %s\n\tg_is_multi: %s\n\tg_replace_pattern: %s\n\tg_replace_command: %s' \
        "$g_input" "$g_is_multi" "$g_replace_pattern" "$g_replace_command" # debug::del_this_line
    debug::message 'filter: %s' "${g_filter[*]}"
}
