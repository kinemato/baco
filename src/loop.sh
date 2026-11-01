#!/usr/bin/env bash

[[ "${picker_loop_loaded+x}" ]] && return 0
picker_loop_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/ui_editor.sh"
source "${PICKER_ROOT}/ui_list.sh"
#@META

_loop_readed_keys=''
declare -i _loop_timer_live=0

function loop::start() {
    local readed_key=''
    ui::list::init
    ui::editor::init
    while :; do
        (( g_ui_is_size_changed )) && ui::refresh_size

        _loop_readed_keys=''
        IFS= read -r -t "0.1" -N 1\
            readed_key \
            <&"$g_tty" || :
        _loop_readed_keys+="$readed_key"

        [[ "$readed_key" == "$g_esc" ]] \
            && loop::_handle_esc_keys

        loop::_handle_keys

        ui::draw
    done
}

function loop::_handle_esc_keys() {
    local LC_ALL=C
    local esc_key='' esc_keys=''
    IFS= read -r -t "0.1" -N 1\
        esc_key \
        <&"$g_tty" || :
    esc_keys+="$esc_key"
    if [[ "$esc_key" == O ]]; then
        IFS= read -r -t "0.1" -N 1 esc_key <&"$g_tty" \
            && esc_keys+="$esc_key"
    elif [[ "$esc_key" == '[' ]]; then
        while \
            IFS= read -r -t "0.1" -N 1 \
                esc_key \
                <&"$g_tty"; do
            esc_keys+="$esc_key"
            [[ "$esc_key" == $g_esc_final_byte ]] && break
        done
    fi
    _loop_readed_keys+="$esc_keys"
}

function loop::_handle_keys() {
    ui::mv_cl 3
    case "$_loop_readed_keys" in
        $g_keymap_edit_input) debug::log 'g_keymap_edit_input: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'edit_input' ;;&
        $g_keymap_confirm) debug::log 'g_keymap_confirm: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'confirm' ;;&
        $g_keymap_accept) debug::log 'g_keymap_accept: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'accept' ;;&
        $g_keymap_abort) debug::log 'g_keymap_abort: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'abort' ;;&
        $g_keymap_pick_below) debug::log 'g_keymap_pick_below: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'pick_below' ;;&
        $g_keymap_pick_above) debug::log 'g_keymap_pick_above: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'pick_above' ;;&
        $g_keymap_pick_page_down) debug::log 'g_keymap_pick_page_down: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'pick_page_down' ;;&
        $g_keymap_pick_page_up) debug::log 'g_keymap_pick_page_up: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'pick_page_up' ;;&
        $g_keymap_edit_del_word) debug::log 'g_keymap_edit_del_word: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'edit_del_word' ;;&
        $g_keymap_edit_del_line) debug::log 'g_keymap_edit_del_line: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'edit_del_line' ;;&
        $g_keymap_edit_back) debug::log 'g_keymap_edit_back: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'edit_back' ;;&
        $g_keymap_edit_forward) debug::log 'g_keymap_edit_forward: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'edit_forward' ;;&
        $g_keymap_edit_home) debug::log 'g_keymap_edit_home: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'edit_home' ;;&
        $g_keymap_edit_end) debug::log 'g_keymap_edit_end: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'edit_end' ;;&
        $g_keymap_edit_backspace) debug::log 'g_keymap_edit_backspace: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'edit_backspace' ;;&
        $g_keymap_edit_delete) debug::log 'g_keymap_edit_delete: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'edit_delete' ;;&
        $g_keymap_multi_toggle) debug::log 'g_keymap_multi_toggle: %s' "$_loop_readed_keys"; ui::mv_cl 3; ui::write 'multi_toggle' ;;&
        '') ;;
        *)
            ui::mv_cl 1
            ui::write "--- top ---"
            ui::mv_cl 2
            ui::write "key: [$(printf '%q' "${_loop_readed_keys}")]"
            ui::mv_cl $(( g_ui_height - 1 ))
            ui::write "key: [$(printf '%q' "${_loop_readed_keys}")]"
            ui::mv_cl "$g_ui_height"
            ui::write "--- bottom ---"
            debug::log 'readed key: [%s]' "$_loop_readed_keys"
            ;;
    esac
}
