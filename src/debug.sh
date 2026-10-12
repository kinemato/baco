#!/usr/bin/env bash
# shellcheck shell=bash
# shellcheck disable=SC2059

[[ "${PICKER_DEBUG_LOADED+x}" ]] && return 0
PICKER_DEBUG_LOADED=x
#@META

function debug_break_point(){
    local args=("$@")
    printf 'debug break point: ' >&2
    printf "${args[@]}" >&2
    read -r < /dev/tty
}

function debug_message(){
    local args=("$@")
    printf 'debug message: ' >&2
    printf "${args[@]}" >&2
    printf '\n' >&2
}
