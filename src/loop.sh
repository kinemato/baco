#!/usr/bin/env bash

[[ "${picker_loop_loaded+x}" ]] && return 0
picker_loop_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/stream.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/ui.editor.sh"
source "${PICKER_ROOT}/ui.list.sh"
#@META

declare -i _loop_timer_live=0

function loop::start() {
    ui::list::init
    ui::editor::init
    while :; do
        loop::_task_refresh_size
        loop::_task_read_stdin_block
        loop::_task_read_filter_block
        loop::_task_read_key
        loop::_task_draw_ui
    done
}

function loop::_task_refresh_size() {
    (( g_ui_is_size_changed )) && ui::refresh_size
}


function loop::_task_read_stdin_block() {
    stream::read_stdin_block
}

function loop::_task_read_filter_block() {
    stream::read_filter_block
}

function loop::_task_read_key() {
    local read_key='' read_keys=''
    if (( g_stream_is_stdin_loading )) \
        || (( g_stream_is_filter_loading )); then
        read -t 0 read_key <&"$g_tty" || return 0
        IFS= read -r -N 1 read_key <&"$g_tty"
    else
        # In order to prevent the CPU from idling, wait for 0.01s
        IFS= read -r -t 0.01 -N 1 \
            read_key <&"$g_tty" \
            || return 0
    fi
    read_keys+="$read_key"
    [[ "$read_key" == "$g_esc" ]] \
        && loop::_read_key__esc_seq read_keys
    loop::_read_key__handle "$read_keys"
}

function loop::_read_key__esc_seq() {
    local LC_ALL=C
    local esc_key='' esc_keys=''
    IFS= read -r -t 0.1 -N 1\
        esc_key \
        <&"$g_tty" || return 0
    esc_keys+="$esc_key"
    if [[ "$esc_key" == O ]]; then
        IFS= read -r -t 0.1 -N 1 esc_key <&"$g_tty" \
            && esc_keys+="$esc_key"
    elif [[ "$esc_key" == '[' ]]; then
        while \
            IFS= read -r -t 0.1 -N 1 \
                esc_key \
                <&"$g_tty"; do
            esc_keys+="$esc_key"
            # shellcheck disable=SC2053
            [[ "$esc_key" == $g_esc_final_byte ]] && break
        done
    fi
    printf -v "$1" '%s' "${g_esc}${esc_keys}"
}

function loop::_read_key__handle() {
    ui::mv_cl 3
    # shellcheck disable=SC2254
    case "$1" in
        $g_keymap_edit_input) debug::log 'g_keymap_edit_input: %s' "$1"; ui::mv_cl 3; ui::write 'edit_input' ;;&
        $g_keymap_confirm) debug::log 'g_keymap_confirm: %s' "$1"; ui::mv_cl 3; ui::write 'confirm' ;;&
        $g_keymap_accept)
            stream::run_filter
            ;;
        $g_keymap_abort) debug::log 'g_keymap_abort: %s' "$1"; ui::mv_cl 3; ui::write 'abort' ;;&
        $g_keymap_pick_below) debug::log 'g_keymap_pick_below: %s' "$1"; ui::mv_cl 3; ui::write 'pick_below' ;;&
        $g_keymap_pick_above) debug::log 'g_keymap_pick_above: %s' "$1"; ui::mv_cl 3; ui::write 'pick_above' ;;&
        $g_keymap_pick_page_down) debug::log 'g_keymap_pick_page_down: %s' "$1"; ui::mv_cl 3; ui::write 'pick_page_down' ;;&
        $g_keymap_pick_page_up) debug::log 'g_keymap_pick_page_up: %s' "$1"; ui::mv_cl 3; ui::write 'pick_page_up' ;;&
        $g_keymap_edit_del_word) debug::log 'g_keymap_edit_del_word: %s' "$1"; ui::mv_cl 3; ui::write 'edit_del_word' ;;&
        $g_keymap_edit_del_line) debug::log 'g_keymap_edit_del_line: %s' "$1"; ui::mv_cl 3; ui::write 'edit_del_line' ;;&
        $g_keymap_edit_back) debug::log 'g_keymap_edit_back: %s' "$1"; ui::mv_cl 3; ui::write 'edit_back' ;;&
        $g_keymap_edit_forward) debug::log 'g_keymap_edit_forward: %s' "$1"; ui::mv_cl 3; ui::write 'edit_forward' ;;&
        $g_keymap_edit_home) debug::log 'g_keymap_edit_home: %s' "$1"; ui::mv_cl 3; ui::write 'edit_home' ;;&
        $g_keymap_edit_end) debug::log 'g_keymap_edit_end: %s' "$1"; ui::mv_cl 3; ui::write 'edit_end' ;;&
        $g_keymap_edit_backspace) debug::log 'g_keymap_edit_backspace: %s' "$1"; ui::mv_cl 3; ui::write 'edit_backspace' ;;&
        $g_keymap_edit_delete) debug::log 'g_keymap_edit_delete: %s' "$1"; ui::mv_cl 3; ui::write 'edit_delete' ;;&
        $g_keymap_multi_toggle) debug::log 'g_keymap_multi_toggle: %s' "$1"; ui::mv_cl 3; ui::write 'multi_toggle' ;;&
        '') ;;
        *)
            ui::mv_cl 1
            ui::write "--- top ---"
            ui::mv_cl 2
            ui::write "key: [$(printf '%q' "$1")]"
            ui::mv_cl $(( g_ui_height - 1 ))
            ui::write "key: [$(printf '%q' "$1")]"
            ui::mv_cl "$g_ui_height"
            ui::write "--- bottom ---"
            debug::log 'read key: [%s]' "$1"
            ;;
    esac
}

function loop::_task_draw_ui() {
    local i=4
    for line in "${g_stream_filter[@]}"; do
        ui::mv_cl $i
        ui::write "$line"
        (( i++ ))
    done
    ui::draw
}
