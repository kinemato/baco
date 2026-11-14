#!/usr/bin/env bash

[[ "${picker_message_loaded+x}" ]] && return 0
picker_message_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/utils.sh"
source "${PICKER_ROOT}/timer.sh"
#@META

declare -a _message_msgs=()
declare -a _message_msg_conds=()
declare -i _message_is_updated=0
_message_tmp=''
timer::register "message_rm_tmp_counter" "message::_timer_handle_rm_tmp_msg"

function message::set_message() {
    declare -i level="$1"
    local msg="$2" cond="$3"
    _message_msgs[level]="$msg"
    _message_msg_conds[level]="$cond"
    _message_is_updated=1
}

function message::set_message_tmp() {
    _message_tmp="$1"
    timer::invoke "message_rm_tmp_counter" "$2"
    _message_is_updated=1
}

function message::_timer_handle_rm_tmp_msg(){
    _message_tmp=''
    _message_is_updated=1
}

function message::_update_msg_by_cond() {
    declare -i msg_count="${#_message_msgs[@]}"
    (( msg_count <= 0 )) && return 0
    local cond="${_message_msg_conds[-1]}"
    declare -i re=0
    "$cond"
    re="$?"
    if (( re != 0 )); then # this message is over
        unset "_message_msgs[-1]"
        unset "_message_msg_conds[-1]"
        _message_is_updated=1
        message::_update_msg_by_cond
    fi
}

function message::get_message() {
    message::_update_msg_by_cond
    declare -i l_get_message_count="${#_message_msgs[@]}"
    # debug::log 'message::get_message: count: %i' "$l_get_message_count"
    local l_get_message_top=''
    (( l_get_message_count > 0 )) \
        && l_get_message_top="${_message_msgs[-1]}"
    printf -v "$1" '%s' "${_message_tmp:-$l_get_message_top}"
    # debug::log 'message::get_message: %s' "${_message_tmp:-$l_get_message_top}"
    _message_is_updated=0
}

function message::is_updated() {
    message::_update_msg_by_cond
    if (( _message_is_updated )); then
        return 0
    else
        return 1
    fi
}
