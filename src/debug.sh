#!/usr/bin/env bash
# shellcheck disable=SC2059

[[ "${picker_debug_loaded+x}" ]] && return 0
picker_debug_loaded=x
#@META

declare -A _debug_watchs=()

function debug::breakpoint() {
    printf 'debug breakpoint: ' >&2
    printf "$@" >&2
    printf '\n' >&2
    read -r < /dev/tty
}

function debug::log() {
    printf 'debug log: ' >&2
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

function debug::watch_start() {
    _debug_watchs["$1"]="${EPOCHREALTIME/[.,]/}"
}

function debug::watch_stop() {
    declare -i now="${EPOCHREALTIME/[.,]/}"
    declare -i ever="${_debug_watchs[$1]}"
    declare -i cost=$(( now - ever ))
    printf 'debug watch[%s]: %d.%d\n' \
        "$1" \
        $(( cost / 1000000 )) \
        $(( cost % 1000000 )) \
        >&2
}
