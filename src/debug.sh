#!/usr/bin/env bash
# shellcheck disable=SC2059

[[ "${picker_debug_loaded+x}" ]] && return 0
picker_debug_loaded=x
#@META

function debug::break_point() {
    printf 'debug break point: ' >&2
    printf "$@" >&2
    read -r < /dev/tty
}

function debug::message() {
    printf 'debug message: ' >&2
    printf "$@" >&2
    printf '\n' >&2
}
