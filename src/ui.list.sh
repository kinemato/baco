#!/usr/bin/env bash

[[ "${baco_ui_list_loaded+x}" ]] && return 0
baco_ui_list_loaded=x

source "${BACO_ROOT}/debug.sh"
source "${BACO_ROOT}/ui.sh"
source "${BACO_ROOT}/message.sh"
source "${BACO_ROOT}/stream.sh"
#@META

# pos: start from 1
# index: start from 0
declare -i _ui_list_pos=0
declare -i _ui_list_height=0
declare -i _ui_list_visual_height=0
declare -i _ui_list_data_window_index=0
declare -A _ui_list_picked=()
declare -i _ui_list_is_cleared=0

function ui::list::init() {
    if (( g_opt_is_top_to_bottom )); then
        _ui_list_pos=3
    else
        _ui_list_pos=1
    fi
    _ui_list_height=$(( g_ui_height - 2 ))
    ui::list::_refresh
}

function ui::list::is_multi() {
    if (( g_ui_list_picked_count > 0 )); then
        return 0
    else
        return 1
    fi
}

function ui::list::get_picked_list() {
    # shellcheck disable=SC2178
    local -n l_get_picked_list_re="$1"
    declare -i l_get_picked_list_key=0
    declare -i l_get_picked_list_len=0
    stream::get_filter_output_size l_get_picked_list_len
    for (( l_get_picked_list_key = 0; \
        l_get_picked_list_key < l_get_picked_list_len; \
        l_get_picked_list_key++ )); do
        if (( "${_ui_list_picked[$l_get_picked_list_key]}" )); then
            l_get_picked_list_re+=( \
                "${g_stream_filter_output[$l_get_picked_list_key]}" \
            )
        fi
    done
}

function ui::list::get_picking_text() {
    declare -i l_get_picking_text_i=0
    l_get_picking_text_i=$(( g_ui_list_picking_pos - 1 ))
    if (( l_get_picking_text_i < 0 )); then
        return 1
    else
        printf -v "$1" '%s' "${g_stream_filter_output[l_get_picking_text_i]}"
        return 0
    fi
}

function ui::list::leave() {
    declare -i last_pos="$g_ui_list_picking_pos"
    g_ui_list_picking_pos=0
    ui::list::_refresh_line "$last_pos"
}

function ui::list::pick_below() {
    if ! (( g_opt_is_top_to_bottom )) && [[ -z "$1" ]]; then
        ui::list::pick_above do_not_back
        return 0
    fi
    declare -i pos="$g_ui_list_picking_pos"
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    (( filter_output_size == 0 )) && return 0
    pos=$(( pos % filter_output_size ))
    (( pos++ ))
    ui::list::pick_to "$pos"
}

function ui::list::pick_above() {
    if ! (( g_opt_is_top_to_bottom )) && [[ -z "$1" ]]; then
        ui::list::pick_below do_not_back
        return 0
    fi
    declare -i pos="$g_ui_list_picking_pos"
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    (( filter_output_size == 0 )) && return 0
    (( pos-- ))
    (( pos <= 0 )) \
        && pos="$filter_output_size"
    ui::list::pick_to "$pos"
}

function ui::list::pick_page_down() {
    if ! (( g_opt_is_top_to_bottom )) && [[ -z "$1" ]]; then
        ui::list::pick_page_up do_not_back
        return 0
    fi
    declare -i pos="$g_ui_list_picking_pos"
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    (( filter_output_size == 0 )) && return 0
    utils::min pos "$filter_output_size" $(( pos + _ui_list_height ))
    ui::list::pick_to "$pos"
}

function ui::list::pick_page_up() {
    if ! (( g_opt_is_top_to_bottom )) && [[ -z "$1" ]]; then
        ui::list::pick_page_down do_not_back
        return 0
    fi
    declare -i pos="$g_ui_list_picking_pos"
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    (( filter_output_size == 0 )) && return 0
    utils::max pos 1 $(( pos - _ui_list_height ))
    ui::list::pick_to "$pos"
}

function ui::list::pick_picked_below() {
    if ! (( g_opt_is_top_to_bottom )) && [[ -z "$1" ]]; then
        ui::list::pick_picked_above below
        return 0
    fi
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    (( filter_output_size == 0 )) && return 0
    if (( g_ui_list_picked_count == 0 )); then
        message::set_message_tmp 'nothing selected' 10
        return 0
    fi
    declare -i i
    for (( i = g_ui_list_picking_pos; i < filter_output_size; i++ )); do
        (( "${_ui_list_picked[$i]}" )) && break
    done
    if (( i >= filter_output_size )); then
        message::set_message_tmp "no more selected item ${1:-below}" 10
    else
        ui::list::pick_to $(( i + 1 ))
    fi
}

function ui::list::pick_picked_above() {
    if ! (( g_opt_is_top_to_bottom )) && [[ -z "$1" ]]; then
        ui::list::pick_picked_below above
        return 0
    fi
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    (( filter_output_size == 0 )) && return 0
    if (( g_ui_list_picked_count == 0 )); then
        message::set_message_tmp 'nothing selected' 10
        return 0
    fi
    declare -i i=$(( g_ui_list_picking_pos - 2 ))
    (( g_ui_list_picking_pos == 0 )) && i=$(( filter_output_size - 1 ))
    for (( i = i; i >= 0; i-- )); do
        (( "${_ui_list_picked[$i]}" )) && break
    done
    if (( i < 0 )); then
        message::set_message_tmp "no more selected item ${1:-above}" 10
    else
        ui::list::pick_to $(( i + 1 ))
    fi
}

function ui::list::pick_to() {
    declare -i last_pos="$g_ui_list_picking_pos"
    g_ui_list_picking_pos="$1"
    ui::list::_refresh_line "$last_pos"
    ui::list::_refresh_line "$g_ui_list_picking_pos"
}

function ui::list::toggle() {
    declare -i picking_index=$(( g_ui_list_picking_pos - 1 ))
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    declare -i i=0
    (( filter_output_size == 0 )) && return 0
    if (( picking_index < 0 )); then
        if (( g_ui_list_picked_count < filter_output_size )); then # select all
            for (( i = 0; i < filter_output_size; i++ )); do
                _ui_list_picked[$i]=1
            done
            g_ui_list_picked_count="$filter_output_size"
            ui::list::_refresh
        else # unselect all
            ui::list::clear_picked
            ui::list::_refresh
        fi
    else
        utils::reverse "_ui_list_picked[$picking_index]"
        if (( "${_ui_list_picked[$picking_index]}" )); then
            (( g_ui_list_picked_count++ ))
        else
            (( g_ui_list_picked_count-- ))
        fi
        ui::list::_refresh_line "$g_ui_list_picking_pos"
    fi
}

function ui::list::clear_picked() {
    local key=''
    for key in "${!_ui_list_picked[@]}"; do
        _ui_list_picked[$key]=0
    done
    g_ui_list_picked_count=0
}

function ui::list::_refresh_line() {
    declare -i pos="$1"
    declare -i index=$(( pos - 1 ))
    declare -i draw_i=$(( index - _ui_list_data_window_index ))
    if (( draw_i < 0 )) || (( draw_i >= _ui_list_height )); then
        ui::list::_refresh
        return 0
    fi
    ui::list::_write_line "$draw_i" "$index"
}

function ui::list::_refresh() {
    declare -i from="${1:-0}" to="${2:-$_ui_list_height}"
    declare -i i=0
    declare -i draw_i=0
    declare -i data_i=0
    declare -i picking_index=$(( g_ui_list_picking_pos - 1 ))
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size

    (( _ui_list_data_window_index >= filter_output_size )) \
        && _ui_list_data_window_index=0

    (( picking_index >= 0 )) \
        && utils::min _ui_list_data_window_index \
            "$_ui_list_data_window_index" \
            "$picking_index"

    utils::max _ui_list_data_window_index \
        "$_ui_list_data_window_index" \
        $(( g_ui_list_picking_pos - _ui_list_height ))

    utils::min _ui_list_visual_height \
        "$_ui_list_height" \
        $(( filter_output_size - _ui_list_data_window_index ))

    utils::max from 0 "$from"
    utils::min to "$to" "$_ui_list_height"
    for (( i = from; i < to; i++ )); do
        draw_i=$(( i ))
        data_i=$(( _ui_list_data_window_index + i ))
        ui::list::_write_line "$draw_i" "$data_i"
    done
}

function ui::list::lazy_refresh() {
    if (( _ui_list_is_cleared )); then
        ui::list::_refresh 0 "$_ui_list_height"
        _ui_list_is_cleared=0
    fi
    declare -i height=0
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    declare -i data_height=$(( filter_output_size - _ui_list_data_window_index ))
    utils::min height "$_ui_list_height" "$data_height"
    if (( height != _ui_list_visual_height )); then
        ui::list::_refresh "$_ui_list_visual_height" "$height"
    fi
}

function ui::list::clear() {
    _ui_list_is_cleared=1
}

function ui::list::_write_line() {
    declare -i draw_i="$1"
    declare -i data_i="$2"
    declare -i picking_index=$(( g_ui_list_picking_pos - 1 ))
    local sign_picking=''
    local sign_picked=''
    local style=''
    local text="${g_stream_filter_output[data_i]}"
    if (( picking_index == data_i )); then
        sign_picking="$g_ui_sign_picking"
        style="$g_ui_style_picking"
        text="${text//$g_esc\[*(0)m/$g_esc_sgr_reset$g_ui_style_picking}"
    else
        sign_picking=' '
    fi
    if (( ${_ui_list_picked[$data_i]} )); then
        sign_picked="$g_ui_sign_picked"
    else
        sign_picked=' '
    fi
    if (( g_opt_is_top_to_bottom )); then
        draw_i=$(( draw_i + _ui_list_pos ))
    else
        draw_i=$(( _ui_list_height - draw_i ))
    fi
    ui::mv_cl "$draw_i"
    ui::writef '%s%s%s%s ' \
        "$style" \
        "$sign_picking" \
        "$sign_picked" \
        "$text"
}
