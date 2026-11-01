#!/usr/bin/env bash

[[ "${picker_main_loaded+x}" ]] && return 0
picker_main_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/init.sh"
source "${PICKER_ROOT}/args.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/loop.sh"
#@META

function main() {
    init::all
    args::read "$@"
    debug::log 'g_stdin: %s' "$g_stdin"
    debug::log 'g_opt_input: %s' "$g_opt_input"
    debug::log 'g_opt_is_multi: %s' "$g_opt_is_multi"
    debug::log 'g_opt_is_live: %s' "$g_opt_is_live"
    debug::log 'g_opt_replace_pattern: %s' "$g_opt_replace_pattern"
    debug::log 'g_opt_replace_command: %s' "$g_opt_replace_command"
    debug::log 'g_opt_filter: %s' "${g_opt_filter[*]}"
    debug::log 'g_tty: %s' "$g_tty"
    debug::log 'stty_backup: %s' "$stty_backup"
    debug::log 'stty: %s' "$(stty -g <&"$g_tty")"
    debug::log 'traps: \n%s' "$(trap -p)"
    ui::open
    loop::start
    debug::log 'end main'
}
