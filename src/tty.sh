#!/usr/bin/env bash

[[ "${baco_tty_loaded+x}" ]] && return 0
baco_tty_loaded=x

source "${BACO_ROOT}/debug.sh"
#@META

_tty_stty_backup=''

function tty::open() {
    exec {g_tty}<>/dev/tty \
        || utils::die 'cannot open /dev/tty'
    debug::log 'g_tty: %s' "$g_tty"
}

function tty::stty_configure() {
    [[ -n $g_tty ]] || return 0
    _tty_stty_backup=$(stty -g <&"$g_tty") \
        || utils::die '/dev/tty is not a terminal'
    stty -echo -icanon -ixon -iexten -icrnl isig intr '^C' min 1 time 0 \
        <&"$g_tty" \
        || utils::die 'cannot configure terminal'
    debug::log 'stty_backup: %s' "$_tty_stty_backup"
    debug::log 'stty: %s' "$(stty -g <&"$g_tty")"
    debug::log 'stty: %s' "$(stty -a <&"$g_tty")"
}

function tty::stty_restore() {
    [[ -n "$g_tty" ]] || return 0
    [[ -n "$_tty_stty_backup" ]] || return 0
    [[ -n $_tty_stty_backup ]] \
        && stty "$_tty_stty_backup" <&"$g_tty" \
        || utils::die 'cannot to restore terminal settings'
}

function tty::close() {
    [[ -n $g_tty ]] || return 0
    exec {g_tty}>&-
    g_tty=
}
