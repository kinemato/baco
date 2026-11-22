#!/usr/bin/env bash

[[ "${picker_ui_editor_loaded+x}" ]] && return 0
picker_ui_editor_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/ui.sh"
#@META

_ui_editor_origin_input=''
declare -i _ui_editor_pos=0
declare -i _ui_editor_width=0
declare -i _ui_editor_is_input_change=0

function ui::editor::init() {
    if (( g_opt_is_top_to_bottom )); then
        _ui_editor_pos=1
    else
        _ui_editor_pos=g_ui_height
    fi
    _ui_editor_width=$(( g_ui_width - "${#g_ui_ps2}" ))
    _ui_editor_is_input_change=1
}

function ui::editor::replace() {
    ui::editor::get_repleced_text g_ui_input "$1"
    _ui_editor_is_input_change=1
}

function ui::editor::input() {
    g_ui_input+="$1"
    _ui_editor_origin_input="$g_ui_input"
    _ui_editor_is_input_change=1
}

function ui::editor::accept() {
    _ui_editor_origin_input="$g_ui_input"
}

function ui::editor::abort() {
    g_ui_input="$_ui_editor_origin_input"
    _ui_editor_is_input_change=1
}

function ui::editor::backspace() {
    [[ -z "$g_ui_input" ]] && return 1
    g_ui_input="${g_ui_input%?}"
    _ui_editor_origin_input="$g_ui_input"
    _ui_editor_is_input_change=1
    return 0
}

function ui::editor::refresh() {
    ui::mv_cl "$_ui_editor_pos"
    ui::writef '%s%s' \
        "$g_ui_ps2" \
        "$g_ui_input"
    _ui_editor_is_input_change=0
}

function ui::editor::lazy_refresh() {
    if (( _ui_editor_is_input_change )) \
        || (( _ui_editor_pos != g_ui_cursor_row )); then
        ui::editor::refresh
    fi
}

function ui::editor::get_repleced_text() {
    local l_get_replaced_text=''
    if (( g_opt_is_pattern_mode )); then
        debug::log 'ui::editor::get_repleced_text: by pattern [%s]' "$g_opt_replace_pattern"
        utils::replace l_get_replaced_text \
            "$g_opt_replace_pattern" \
            "$_ui_editor_origin_input" \
            "$2"
    else
        debug::log 'ui::editor::get_repleced_text: by command [%s]' "$g_opt_replace_command"
        "$g_opt_replace_command" "$_ui_editor_origin_input" "$2"
        l_get_replaced_text="$PICKER_REPLACE_RESULT"
    fi
    printf -v "$1" '%s' "$l_get_replaced_text"
}
