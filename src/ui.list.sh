#!/usr/bin/env bash

[[ "${picker_ui_list_loaded+x}" ]] && return 0
picker_ui_list_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/ui.sh"
#@META

# pos: start from 1
# index: start from 0
declare -i _ui_list_pos=0
declare -i _ui_list_height=0
declare -i _ui_list_visual_height=0
declare -i _ui_list_data_index=0
declare -i _ui_list_picking_pos=0
declare -A _ui_list_picked=()

function ui::list::init() {
    if (( g_opt_is_reverse )); then
        _ui_list_pos=2
    else
        _ui_list_pos=1
    fi
    _ui_list_height=$(( g_ui_height - 1 ))
    ui::list::refresh
}

function ui::list::leave() {
    declare -i last_pos="$_ui_list_picking_pos"
    _ui_list_picking_pos=0
    ui::list::refresh_line "$last_pos"
}

function ui::list::pick_below() {
    declare -i last_pos="$_ui_list_picking_pos"
    _ui_list_picking_pos=$(( _ui_list_picking_pos % "${#g_stream_filter_output[@]}" ))
    (( _ui_list_picking_pos++ ))
    ui::list::refresh_line "$last_pos"
    ui::list::refresh_line "$_ui_list_picking_pos"
}

function ui::list::pick_above() {
    declare -i last_pos="$_ui_list_picking_pos"
    (( _ui_list_picking_pos-- ))
    (( _ui_list_picking_pos <= 0 )) \
        && _ui_list_picking_pos="${#g_stream_filter_output[@]}"
    ui::list::refresh_line "$last_pos"
    ui::list::refresh_line "$_ui_list_picking_pos"
}

function ui::list::toggle() {
    declare -i picking_index=$(( _ui_list_picking_pos - 1 ))
    if (( ${_ui_list_picked[$picking_index]} )); then
        _ui_list_picked[$(( _ui_list_picking_pos - 1 ))]=0
    else
        _ui_list_picked[$(( _ui_list_picking_pos - 1 ))]=1
    fi
    ui::list::refresh_line "$_ui_list_picking_pos"
}

function ui::list::refresh_line() {
    declare -i pos="$1"
    declare -i visual_pos=$(( pos - _ui_list_data_index ))
    if (( visual_pos < 1 )) || (( visual_pos > _ui_list_height )); then
        ui::list::refresh
        return 0
    fi
    declare -i index=$(( pos - 1 ))
    ui::list::_write_line "$visual_pos" "$index"
}

function ui::list::refresh() {
    declare -i i=0
    declare -i draw_p=0
    declare -i data_i=0
    declare -i picking_index=$(( _ui_list_picking_pos - 1 ))

    (( _ui_list_data_index >= "${#g_stream_filter_output[@]}" )) \
        && _ui_list_data_index=0

    (( "$picking_index" >= 0 )) \
        && utils::min _ui_list_data_index \
            "$_ui_list_data_index" \
            "$picking_index"

    utils::max _ui_list_data_index \
        "$_ui_list_data_index" \
        $(( _ui_list_picking_pos - _ui_list_height ))

    utils::min _ui_list_visual_height \
        "$_ui_list_height" \
        $(( "${#g_stream_filter_output[@]}" - _ui_list_data_index ))

    for (( i=0; i<_ui_list_visual_height; i++ )); do
        draw_p=$(( _ui_list_pos + i ))
        data_i=$(( _ui_list_data_index + i ))
        ui::list::_write_line "$draw_p" "$data_i"
    done
    ui::mv_cl $(( _ui_list_pos + i ))
    ui::write "$g_esc_csi_clear_to_eos"
}

function ui::list::lazy_refresh() {
    declare -i height=0
    utils::min height \
        "$_ui_list_height" \
        $(( "${#g_stream_filter_output[@]}" - _ui_list_data_index ))
    if (( height != _ui_list_visual_height )); then
        ui::list::refresh
    fi
}

function ui::list::_write_line() {
    declare -i draw_p="$1"
    declare -i data_i="$2"
    declare -i picking_index=$(( _ui_list_picking_pos - 1 ))
    local sign_picking=''
    local sign_picked=''
    local style=''
    if (( picking_index == data_i )); then
        sign_picking="$g_ui_sign_picking"
        style="$g_esc_sgr_reverse"
    else
        sign_picking=' '
        style="$g_esc_sgr_reset"
    fi
    if (( ${_ui_list_picked["$data_i"]} )); then
        sign_picked="$g_ui_sign_picked"
    else
        sign_picked=' '
    fi
    ui::mv_cl "$draw_p"
    ui::writef '%s%s%s%s' \
        "$style" \
        "$sign_picking" \
        "$sign_picked" \
        "${g_stream_filter_output[$data_i]}"
}
