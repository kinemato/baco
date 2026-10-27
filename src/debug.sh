#!/usr/bin/env bash
# shellcheck disable=SC2059

[[ "${picker_debug_loaded+x}" ]] && return 0
picker_debug_loaded=x
#@META

function debug::break_point() {
    printf 'debug break point: ' >&2
    printf "$@" >&2
    printf '\n' >&2
    read -r < /dev/tty
}

function debug::message() {
    printf 'debug message: ' >&2
    printf "$@" >&2
    printf '\n' >&2
}

function debug::loop() {
    declare -i debug_loop_end="$1" debug_loop_i
    shift 1
    for (( debug_loop_i=0; debug_loop_i<debug_loop_end; debug_loop_i++ )); do
        printf 'loop%s/%s: ' "$debug_loop_i" "$debug_loop_end" >&2
        printf "$@" >&2
        printf '\n' >&2
        read -r < /dev/tty
    done
}
