#!/usr/bin/env bash

[[ "${picker_timer_loaded+x}" ]] && return 0
picker_timer_loaded=x

source "${PICKER_ROOT}/debug.sh"
#@META

declare -A _timer_cmds=()
declare -A _timer_delays=()
declare -A _timer_is_invokeds=()

function timer::register() {
    _timer_cmds["$1"]="$2"
    _timer_delays["$1"]=0
    _timer_is_invokeds["$1"]=1
}

function timer::is_register() {
    [[ -n "${_timer_cmds["$1"]}" ]]
}

function timer::unregister() {
    unset "_timer_cmds[$1]"
    unset "_timer_delays[$1]"
    unset "_timer_is_invokeds[$1]"
}

function timer::invoke() {
    [[ -v _timer_cmds["$1"] ]] || return 1
    _timer_delays["$1"]="$2"
    _timer_is_invokeds["$1"]=0
}

function timer::trigger() {
    local cmd='' key=''
    declare -i delay=0
    declare -i is_invoked=0
    for key in "${!_timer_cmds[@]}"; do
        cmd="${_timer_cmds[$key]}"
        delay="${_timer_delays[$key]}"
        is_invoked="${_timer_is_invokeds[$key]}"
        (( is_invoked )) && continue
        if (( "$delay" > 0 ));then
            _timer_delays["$key"]=$(( delay - 1 ))
            continue
        fi
        _timer_is_invokeds["$key"]=1
        "$cmd"
    done
}
