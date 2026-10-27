#!/usr/bin/env bash

[[ "${picker_init_loaded+x}" ]] && return 0
picker_init_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/utils.sh"
source "${PICKER_ROOT}/ui.sh"
#@META

function init::all() {
    init::_trap
    init::_tty
    init::_escape_sequence
    init::_default_option
}

function init::_trap() {
    trap init::_cleanup EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 143' TERM
}

function init::_cleanup() {
    debug::break_point 'in init::_cleanup'
    trap - EXIT
    [[ -n $g_tty ]] || return 0
    ui::close || :
    [[ -n $picker_stty_backup ]] \
        && stty "$picker_stty_backup" <&"$g_tty"
    exec {g_tty}>&-
}

function init::_tty() {
    exec {g_tty}<>/dev/tty \
        || utils::die 'cannot open /dev/tty'
    picker_stty_backup=$(stty -g <&"$g_tty") \
        || utils::die '/dev/tty is not a terminal'
    stty -echo -icanon -ixon -iexten isig intr '^C' min 1 time 0 <&"$g_tty" \
        || utils::die 'cannot configure terminal'
}

function init::_escape_sequence() {
    : # TODO
}

function init::_default_option() {
    g_stdin=''
    [[ -t 0 ]] || \
        IFS= read -r -d '' g_stdin || :
    g_input=''
    g_opt_is_multi=0
    g_opt_is_live=0
    g_opt_replace_pattern='//*'
    g_opt_replace_command=''
    g_opt_filter=('init::_default_filter')
}

function init::_default_filter() {
    local line
    local lines=()
    mapfile -t lines
    for line in "${lines[@]}"; do
        [[ "$line" =~ $1 ]] \
            && printf '%s\n' "$line" || :
    done
}
