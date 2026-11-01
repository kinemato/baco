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
            [[ $esc_key == [@-~] ]] && break
        done
    fi
    _loop_readed_keys+="$esc_keys"
}

function loop::_handle_keys() {
    case "$_loop_readed_keys" in
        '') ;;
        *)
            ui::mv_cl 1
            ui::write "--- top ---"
            ui::mv_cl 2
            ui::write "key: [$(printf '%q' "${_loop_readed_keys}")]"
            ui::mv_cl "$g_ui_height"
            ui::write "--- bottom ---"
            debug::log 'readed key: [%s]' "$_loop_readed_keys"
            ;;
    esac
}
