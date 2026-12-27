#!/usr/bin/env bash

[[ "${baco_key_loaded+x}" ]] && return 0
baco_key_loaded=x

source "${BACO_ROOT}/debug.sh"
source "${BACO_ROOT}/tty.sh"
source "${BACO_ROOT}/ui.sh"
source "${BACO_ROOT}/ui.list.sh"
source "${BACO_ROOT}/ui.banner.sh"
source "${BACO_ROOT}/ui.editor.sh"
source "${BACO_ROOT}/timer.sh"
source "${BACO_ROOT}/message.sh"
#@META

_key_all=''
declare -i _key_index=0
_key_cmd=''
_key_cmd_multi=''

function key::read_key() {
    _key_all=''
    _key_index=0
    if (( g_stream_is_stdin_loading )) \
        || (( g_stream_is_filter_loading )); then
        key::_read_tty_in _ 0 && key::_read_tty_in _key_all
    else
        key::_read_tty_in _key_all 0.05
    fi
    local key='' keys=''
    while key::_get_next key; do
        keys="$key"
        [[ "$keys" == "$g_esc" ]] \
            && key::_read_esc_seq keys
        key::_handle_keys "$keys"
    done
}

function key::_read_tty_in() {
    local l_read_tty_in_t='0.01'
    [[ -n "$2" ]] && l_read_tty_in_t="$2"
    if [[ "$l_read_tty_in_t" == '0' ]]; then
        read -t 0 <&"$g_tty"
        return "$?"
    fi
    local l_read_tty_in_keys=''
    IFS= LC_ALL=C read -r -t "$l_read_tty_in_t" l_read_tty_in_keys <&"$g_tty"
    printf -v "$1" '%s' "$l_read_tty_in_keys"
    if [[ -n "$l_read_tty_in_keys" ]]; then
        debug::log 'key::_read_tty_in block: [%q]' "$l_read_tty_in_keys"
        return 0
    else
        return 1
    fi
}

function key::_get_next() {
    declare -i l_get_next_last_index=$(( "${#_key_all}" - 1 ))
    local l_get_next_append=''
    if (( l_get_next_last_index < _key_index )); then
        [[ -z "$2" ]] && return 1
        key::_read_tty_in l_get_next_append "$2"
        _key_all+="$l_get_next_append"
    fi
    l_get_next_last_index=$(( "${#_key_all}" - 1 ))
    (( l_get_next_last_index < _key_index )) && return 1
    printf -v "$1" '%s' "${_key_all:$_key_index:1}"
    (( _key_index++ ))
    return 0
}

function key::_read_esc_seq() {
    local LC_ALL=C
    local l_read_esc_seq_key='' l_read_esc_seq_keys=''
    key::_get_next l_read_esc_seq_key 0.1 || return 0
    l_read_esc_seq_keys+="$l_read_esc_seq_key"
    if [[ "$l_read_esc_seq_key" == O ]]; then
        key::_get_next l_read_esc_seq_key 0.1 \
            && l_read_esc_seq_keys+="$l_read_esc_seq_key"
    elif [[ "$l_read_esc_seq_key" == '[' ]]; then
        while key::_get_next l_read_esc_seq_key 0.1; do
            l_read_esc_seq_keys+="$l_read_esc_seq_key"
            # shellcheck disable=SC2053
            [[ "$l_read_esc_seq_key" == $g_esc_final_byte ]] && break
        done
    fi
    printf -v "$1" '%s' "${g_esc}${l_read_esc_seq_keys}"
}

function key::_handle_keys() {
    debug::log 'read keys: [%q]' "$1"
    # shellcheck disable=SC2254
    case "$1" in
        '') ;;
        $g_keymap_input)
            debug::log 'g_keymap_input: %q' "$1"
            timer::unregister tail_mode
            ui::editor::input "$1"
            key::_lazy_refresh_filter
            ;;
        $g_keymap_confirm)
            debug::log 'g_keymap_confirm: %q' "$1"
            ui::editor::drain_input_buf
            ui::close
            if ui::list::is_multi; then
                declare -a picked
                ui::list::get_picked_list picked
                local v='' replaced=''
                for v in "${picked[@]}"; do
                    ui::editor::get_replaced_text replaced "$v"
                    printf '%s\n' "$replaced"
                done
            else
                printf '%s' "$g_ui_input"
            fi
            exit 0
            ;;
        $g_keymap_accept)
            debug::log 'g_keymap_accept: %q' "$1"
            ui::editor::accept
            timer::invoke refresh_filter 0
            ;;
        $g_keymap_abort)
            debug::log 'g_keymap_abort: %q' "$1"
            timer::unregister tail_mode
            if (( g_ui_list_picking_pos == 0 )); then
                exit 130
            else
                ui::list::leave
                ui::editor::abort
            fi
            ;;
        $g_keymap_below)
            debug::log 'g_keymap_below: %q' "$1"
            timer::unregister tail_mode
            ui::list::pick_below
            local picking_text=''
            ui::list::get_picking_text picking_text \
                && ui::editor::replace "$picking_text"
            ;;
        $g_keymap_above)
            debug::log 'g_keymap_above: %q' "$1"
            timer::unregister tail_mode
            ui::list::pick_above
            local picking_text=''
            ui::list::get_picking_text picking_text \
                && ui::editor::replace "$picking_text"
            ;;
        $g_keymap_page_down)
            debug::log 'g_keymap_page_down: %q' "$1"
            timer::unregister tail_mode
            ui::list::pick_page_down
            local picking_text=''
            ui::list::get_picking_text picking_text \
                && ui::editor::replace "$picking_text"
            ;;
        $g_keymap_page_up)
            debug::log 'g_keymap_page_up: %q' "$1"
            timer::unregister tail_mode
            ui::list::pick_page_up
            local picking_text=''
            ui::list::get_picking_text picking_text \
                && ui::editor::replace "$picking_text"
            ;;
        $g_keymap_picked_below)
            debug::log 'g_keymap_picked_below: %q' "$1"
            timer::unregister tail_mode
            ui::list::pick_picked_below
            local picking_text=''
            ui::list::get_picking_text picking_text \
                && ui::editor::replace "$picking_text"
            ;;
        $g_keymap_picked_above)
            debug::log 'g_keymap_picked_above: %q' "$1"
            timer::unregister tail_mode
            ui::list::pick_picked_above
            local picking_text=''
            ui::list::get_picking_text picking_text \
                && ui::editor::replace "$picking_text"
            ;;
        $g_keymap_back)
            debug::log 'g_keymap_back: %q' "$1"
            ui::editor::cursor_back
            ;;
        $g_keymap_forward)
            debug::log 'g_keymap_forward: %q' "$1"
            ui::editor::cursor_forward
            ;;
        $g_keymap_home)
            debug::log 'g_keymap_home: %q' "$1"
            ui::editor::cursor_home
            ;;
        $g_keymap_end)
            debug::log 'g_keymap_end: %q' "$1"
            ui::editor::cursor_end
            ;;
        $g_keymap_back_word)
            debug::log 'g_keymap_back_word: %q' "$1"
            ui::editor::cursor_back_word
            ;;
        $g_keymap_forward_word)
            debug::log 'g_keymap_forward_word: %q' "$1"
            ui::editor::cursor_forward_word
            ;;
        $g_keymap_backspace)
            debug::log 'g_keymap_backspace: %q' "$1"
            timer::unregister tail_mode
            ui::editor::backspace \
                && key::_lazy_refresh_filter
            ;;
        $g_keymap_delete)
            debug::log 'g_keymap_delete: %q' "$1"
            timer::unregister tail_mode
            ui::editor::delete \
                && key::_lazy_refresh_filter
            ;;
        $g_keymap_del_word)
            debug::log 'g_keymap_del_word: %q' "$1"
            timer::unregister tail_mode
            ui::editor::del_word \
                && key::_lazy_refresh_filter
            ;;
        $g_keymap_kill_word)
            debug::log 'g_keymap_kill_word: %q' "$1"
            timer::unregister tail_mode
            ui::editor::kill_word \
                && key::_lazy_refresh_filter
            ;;
        $g_keymap_del_line)
            debug::log 'g_keymap_del_line: %q' "$1"
            timer::unregister tail_mode
            ui::editor::del_line \
                && key::_lazy_refresh_filter
            ;;
        $g_keymap_kill_line)
            debug::log 'g_keymap_kill_line: %q' "$1"
            timer::unregister tail_mode
            ui::editor::kill_line \
                && key::_lazy_refresh_filter
            ;;
        $g_keymap_multi_toggle)
            debug::log 'g_keymap_multi_toggle: %q' "$1"
            ui::list::toggle
            ;;
        $g_keymap_tail_mode)
            debug::log 'g_keymap_tail_mode: %q' "$1"
            if timer::is_register tail_mode ; then
                timer::unregister tail_mode
            else
                key::start_tail_mode
            fi
            ;;
        $g_keymap_execute)
            debug::log 'g_keymap_execute: %q' "$1"
            key::_handle_execute
            ;;
        *) ;;
    esac
}

function key::_handle_execute() {
    ui::editor::drain_input_buf
    ui::close
    tty::stty_restore
    local cmd='' message=''
    local readline_flag='-e'
    local re
    utils::is_version 5 3 0 && readline_flag='-E'
    trap '' SIGINT
    if ui::list::is_multi; then
        message='Please input command (the selected items will be passed as stdin)'
        ui::printf '\n%s\n' "$message"
        re="$(
            trap - SIGINT
            read "${readline_flag?}" -i "$_key_cmd_multi" -r \
                -p "$g_ui_ps2" _key_cmd_multi \
                <&"$g_tty" 1>&"$g_tty" 2>&"$g_tty"
            printf '%s,%s' "$?" "$_key_cmd_multi"
        )"
        if (( "${re%%,*}" == 0 )); then
            _key_cmd_multi="${re#*,}"
            if [[ -n "${_key_cmd_multi//[[:blank:]]/}" ]]; then
                ( trap - SIGINT; eval "$_key_cmd_multi" ) < <(
                    trap - SIGINT
                    declare -a picked
                    ui::list::get_picked_list picked
                    local v='' replaced=''
                    for v in "${picked[@]}"; do
                        ui::editor::get_replaced_text replaced "$v"
                        printf '%s\n' "$replaced"
                    done
                )
            fi
        fi
    else
        message='Please input command (the entered text will be passed as the last argument)'
        ui::printf '\n%s\n' "$message"
        re="$(
            trap - SIGINT
            read "${readline_flag?}" -i "$_key_cmd" -r \
                -p "$g_ui_ps2" _key_cmd \
                <&"$g_tty" 1>&"$g_tty" 2>&"$g_tty"
            printf '%s,%s' "$?" "$_key_cmd"
        )"
        if (( "${re%%,*}" == 0 )); then
            _key_cmd="${re#*,}"
            if [[ -n "${_key_cmd//[[:blank:]]/}" ]]; then
                ( trap - SIGINT; eval "$_key_cmd \"\$g_ui_input\"" ) <&"$g_tty"
            fi
        fi
    fi
    trap - SIGINT
    tty::stty_configure
    ui::printf '\n%s\n' "Press any key to continue..."
    read -r -n 1 _ <&"$g_tty" 1>/dev/null 2>/dev/null
    ui::init_base_col_row
    ui::open
    kill -WINCH $$
}

function key::start_tail_mode() {
    timer::register tail_mode key::_tail_mode_handle
    message::set_message \
        1 \
        'tailing...' \
        'key::_msg_cond_tailing'
    timer::invoke tail_mode 5
}

function key::_tail_mode_handle() {
    declare -i filter_output_size=0
    stream::get_filter_output_size filter_output_size
    if (( g_ui_list_picking_pos != filter_output_size )); then
        ui::list::pick_to "$filter_output_size"
        local picking_text=''
        ui::list::get_picking_text picking_text \
            && ui::editor::replace "$picking_text"
    fi
    timer::invoke tail_mode 5
}

function key::_msg_cond_tailing() {
    if timer::is_register tail_mode ; then
        return 0
    else
        return 1
    fi
}

function key::_lazy_refresh_filter() {
    (( g_opt_is_lazy_mode )) || timer::invoke refresh_filter 5
}
