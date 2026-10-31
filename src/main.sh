#!/usr/bin/env bash

[[ "${picker_main_loaded+x}" ]] && return 0
picker_main_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/init.sh"
source "${PICKER_ROOT}/args.sh"
source "${PICKER_ROOT}/ui.sh"
#@META

function main() {
    init::all
    args::read "$@"
    debug::message 'g_stdin: %s' "$g_stdin"
    debug::message 'g_opt_input: %s' "$g_opt_input"
    debug::message 'g_opt_is_multi: %s' "$g_opt_is_multi"
    debug::message 'g_opt_is_live: %s' "$g_opt_is_live"
    debug::message 'g_opt_replace_pattern: %s' "$g_opt_replace_pattern"
    debug::message 'g_opt_replace_command: %s' "$g_opt_replace_command"
    debug::message 'g_opt_filter: %s' "${g_opt_filter[*]}"
    debug::message 'g_tty: %s' "$g_tty"
    debug::message 'stty_backup: %s' "$stty_backup"
    debug::message 'stty: %s' "$(stty -g <&"$g_tty")"
    debug::message 'traps: \n%s' "$(trap -p)"
    ui::open
    loop::start
    debug::break_point 'end main'
}
