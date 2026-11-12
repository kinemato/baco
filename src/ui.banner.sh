#!/usr/bin/env bash

[[ "${picker_ui_banner_loaded+x}" ]] && return 0
picker_ui_banner_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/timer.sh"
#@META

declare -i _ui_banner_pos=0
declare -i _ui_banner_last_size=0
declare -i _ui_banner_last_picking_pos=0
declare -i _ui_banner_is_size_change=0
declare -i _ui_banner_is_msg_change=0
declare -a _ui_banner_msg_stack=()
declare -a _ui_banner_msg_cond_stack=()
_ui_banner_msg_tmp=''
timer::register "banner_tmp_msg_counter" "ui::banner::_timer_handle_rm_tmp_msg"

function ui::banner::init() {
    if (( g_opt_is_top_to_bottom )); then
        _ui_banner_pos=2
    else
        _ui_banner_pos=$(( g_ui_height - 1 ))
    fi
    _ui_banner_is_size_change=1
}

function ui::banner::show_message_until(){
    local msg="$1" stop_condition="$2"
    if utils::is_zero_or_positive_integer "$stop_condition"; then
        ui::banner::_tmp_msg "$msg" "$stop_condition"
    else
        ui::banner::_condition_msg "$msg" "$stop_condition"
    fi
    ui::banner::refresh
}

function ui::banner::_condition_msg() {
    _ui_banner_msg_stack+=( "$1" )
    _ui_banner_msg_cond_stack+=( "$2" )
    _ui_banner_is_msg_change=1
}

function ui::banner::_tmp_msg() {
    _ui_banner_msg_tmp="$1"
    timer::invoke "banner_tmp_msg_counter" "$2"
    _ui_banner_is_msg_change=1
}

function ui::banner::_timer_handle_rm_tmp_msg(){
    _ui_banner_msg_tmp=''
    _ui_banner_is_msg_change=1
}

function ui::banner::refresh() {
    declare -i filter_output_size=0
    declare -i top=$(( "${#_ui_banner_msg_stack[@]}" - 1 ))
    local msg_stack_top=''
    (( top >= 0 )) \
        && msg_stack_top="${_ui_banner_msg_stack[$top]}"
    local msg="${_ui_banner_msg_tmp:-$msg_stack_top}"
    stream::get_filter_output_size filter_output_size
    ui::mv_cl "$_ui_banner_pos"
    ui::writef "%s$g_ui_banner" \
        "$g_esc_sgr_reset" \
        "$g_ui_list_picking_pos" \
        "$filter_output_size" \
        "$msg"
    _ui_banner_last_picking_pos="$g_ui_list_picking_pos"
    _ui_banner_last_size="$filter_output_size"
    _ui_banner_is_size_change=0
    _ui_banner_is_msg_change=0
}

function ui::banner::lazy_refresh() {
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    ui::banner::_update_msg_by_cond
    if (( _ui_banner_last_picking_pos != g_ui_list_picking_pos )) \
        || (( _ui_banner_last_size != filter_output_size )) \
        || (( _ui_banner_is_size_change )) \
        || (( _ui_banner_is_msg_change )); then
        ui::banner::refresh
    fi
}

function ui::banner::_update_msg_by_cond() {
    declare -i top=$(( "${#_ui_banner_msg_stack[@]}" - 1 ))
    # debug::log 'ui::banner::_update_msg_by_cond msg_stack_top: %s' "$top"
    (( top < 0 )) && return 0
    local cond="${_ui_banner_msg_cond_stack[$top]}"
    declare -i re=0
    "$cond"
    re="$?"
    if (( re != 0 )); then # this message is over
        unset "_ui_banner_msg_stack[$top]"
        unset "_ui_banner_msg_cond_stack[$top]"
        _ui_banner_is_msg_change=1
        ui::banner::_update_msg_by_cond
    fi
}
