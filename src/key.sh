#!/usr/bin/env bash

[[ "${picker_key_loaded+x}" ]] && return 0
picker_key_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/ui.list.sh"
source "${PICKER_ROOT}/ui.banner.sh"
source "${PICKER_ROOT}/ui.editor.sh"
source "${PICKER_ROOT}/timer.sh"
#@META

function key::read_key() {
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
        && key::_read_esc_seq read_keys
    key::_handle_keys "$read_keys"
}

function key::_read_esc_seq() {
    local LC_ALL=C
    local esc_key='' esc_keys=''
    IFS= read -r -t 0.1 -N 1 esc_key \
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

function key::_handle_keys() {
    debug::log 'read keys: [%s]' "$1"
    # shellcheck disable=SC2254
    case "$1" in
        $g_keymap_edit_input)
            debug::log 'g_keymap_edit_input: %s' "$1"
            ui::editor::input "$1"
            timer::invoke refresh_filter 25
            ;;
        $g_keymap_confirm)
            debug::log 'g_keymap_confirm: %s' "$1"
            ;;
        $g_keymap_accept)
            debug::log 'g_keymap_accept: %s' "$1"
            ui::editor::accept
            timer::invoke refresh_filter 0
            ;;
        $g_keymap_abort)
            debug::log 'g_keymap_abort: %s' "$1"
            ui::list::toggle_tail_mode 0
            if (( g_ui_list_picking_pos == 0 )); then
                exit 130
            else
                ui::list::leave
                ui::editor::abort
            fi
            ;;
        $g_keymap_pick_below)
            debug::log 'g_keymap_pick_below: %s' "$1"
            ui::list::pick_below
            ;;
        $g_keymap_pick_above)
            debug::log 'g_keymap_pick_above: %s' "$1"
            ui::list::pick_above
            ;;
        $g_keymap_pick_page_down)
            debug::log 'g_keymap_pick_page_down: %s' "$1"
            ;;
        $g_keymap_pick_page_up)
            debug::log 'g_keymap_pick_page_up: %s' "$1"
            ;;
        $g_keymap_edit_del_word)
            debug::log 'g_keymap_edit_del_word: %s' "$1"
            ;;
        $g_keymap_edit_del_line)
            debug::log 'g_keymap_edit_del_line: %s' "$1"
            ;;
        $g_keymap_edit_back)
            debug::log 'g_keymap_edit_back: %s' "$1"
            ;;
        $g_keymap_edit_forward)
            debug::log 'g_keymap_edit_forward: %s' "$1"
            ;;
        $g_keymap_edit_home)
            debug::log 'g_keymap_edit_home: %s' "$1"
            ;;
        $g_keymap_edit_end)
            debug::log 'g_keymap_edit_end: %s' "$1"
            ;;
        $g_keymap_edit_backspace)
            debug::log 'g_keymap_edit_backspace: %s' "$1"
            ui::editor::backspace && \
                timer::invoke refresh_filter 25
            ;;
        $g_keymap_edit_delete)
            debug::log 'g_keymap_edit_delete: %s' "$1"
            ;;
        $g_keymap_multi_toggle)
            debug::log 'g_keymap_multi_toggle: %s' "$1"
            ui::list::toggle
            ;;
        $g_keymap_list_tail_mode)
            debug::log 'g_keymap_list_tail_mode: %s' "$1"
            ui::list::toggle_tail_mode
            ;;
        $g_keymap_execute)
            debug::log 'g_keymap_execute: %s' "$1"
            ;;
        '') ;;
        *) ;;
    esac
}
