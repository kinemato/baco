#!/usr/bin/env bash

[[ "${picker_ui_banner_loaded+x}" ]] && return 0
picker_ui_banner_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/ui.list.sh"
#@META

declare -i _ui_banner_pos=0
declare -i _ui_banner_last_size=0
declare -i _ui_banner_last_picking_pos=0
declare -i _ui_banner_is_size_change=0
_ui_banner_msg=''

function ui::banner::init() {
    if (( g_opt_is_top_to_bottom )); then
        _ui_banner_pos=2
    else
        _ui_banner_pos=$(( g_ui_height - 1 ))
    fi
    _ui_banner_is_size_change=1
}

function ui::banner::show_message(){
    _ui_banner_msg="$1"
    ui::banner::refresh
}

function ui::banner::refresh() {
    declare -i filter_output_size=0
    ui::list::get_filter_output_size filter_output_size
    ui::mv_cl "$_ui_banner_pos"
    ui::writef "%s$g_ui_banner" \
        "$g_esc_sgr_reset" \
        "$g_ui_list_picking_pos" \
        "$filter_output_size" \
        "$_ui_banner_msg"
    _ui_banner_last_picking_pos="$g_ui_list_picking_pos"
    _ui_banner_last_size="$filter_output_size"
    _ui_banner_is_size_change=0
}

function ui::banner::lazy_refresh() {
    declare -i filter_output_size=0
    ui::list::get_filter_output_size filter_output_size
    if (( _ui_banner_last_picking_pos != g_ui_list_picking_pos )) \
        || (( _ui_banner_last_size != filter_output_size )) \
        || (( _ui_banner_is_size_change )); then
        ui::banner::refresh
    fi
}
