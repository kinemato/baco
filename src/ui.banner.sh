#!/usr/bin/env bash

[[ "${picker_ui_banner_loaded+x}" ]] && return 0
picker_ui_banner_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/message.sh"
source "${PICKER_ROOT}/stream.sh"
#@META

declare -i _ui_banner_pos=0
declare -i _ui_banner_last_size=0
declare -i _ui_banner_last_picking_pos=0
declare -i _ui_banner_is_size_change=0

function ui::banner::init() {
    if (( g_opt_is_top_to_bottom )); then
        _ui_banner_pos=2
    else
        _ui_banner_pos=$(( g_ui_height - 1 ))
    fi
    _ui_banner_is_size_change=1
}

function ui::banner::_refresh() {
    declare -i filter_output_size=0
    local msg=''
    message::get_message msg
    stream::get_filter_output_size filter_output_size
    ui::mv_cl "$_ui_banner_pos"
    ui::writef "$g_ui_banner" \
        "$g_ui_list_picking_pos" \
        "$filter_output_size" \
        "$msg"
    _ui_banner_last_picking_pos="$g_ui_list_picking_pos"
    _ui_banner_last_size="$filter_output_size"
    _ui_banner_is_size_change=0
}

function ui::banner::lazy_refresh() {
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    if (( _ui_banner_last_picking_pos != g_ui_list_picking_pos )) \
        || (( _ui_banner_last_size != filter_output_size )) \
        || (( _ui_banner_is_size_change )) \
        || message::is_updated; then
        ui::banner::_refresh
    fi
}
