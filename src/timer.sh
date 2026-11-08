#!/usr/bin/env bash

[[ "${picker_timer_loaded+x}" ]] && return 0
picker_timer_loaded=x

source "${PICKER_ROOT}/debug.sh"
#@META

declare -a _timer_cmd=()
declare -i _timer_delay=0
declare -i _timer_is_invoked=0

function timer::regist() {
    _timer_cmd=( "$@" )
}

function timer::invoke() {
    _timer_delay="$1"
    _timer_is_invoked=0
    SECONDS=0
    debug::log 'timer::invoke second: %s' "$SECONDS"
}

function timer::trigger() {
    (( _timer_is_invoked )) && return 0
    (( "$SECONDS" < "$_timer_delay" )) && return 0
    debug::log 'timer::trigger second: %s' "$SECONDS"
    "${_timer_cmd[@]}"
    _timer_is_invoked=1
}
