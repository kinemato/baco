#!/usr/bin/env bash

[[ "${picker_loop_loaded+x}" ]] && return 0
picker_loop_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/ui_editor.sh"
source "${PICKER_ROOT}/ui_list.sh"
#@META

_loop_readed_key=''
declare -i _loop_timer_live=0

function loop::start() {
    ui::list::init
    ui::editor::init
    while :; do
        IFS= read -r -t 0.1 -N 1\
            _loop_readed_key \
            <&"$g_tty" || :
        loop::_handle_key
        ui::draw
    done
}

function loop::_handle_key() {
    case "$_loop_readed_key" in
        $g_esc) loop::_handle_esc_key ;;
        '') ;;
        *)
            ui::mv_cl 1 1
            ui::write "key: [$(printf '%q' "${_loop_readed_key}")]"
            debug::log 'readed key: [%s]' "$_loop_readed_key"
            ;;
    esac
}

function loop::_handle_esc_key() {
    local LC_ALL=C
    local esc_key='' esc_keys="$g_esc"
    IFS= read -r -t 0.1 -N 1\
        esc_key \
        <&"$g_tty" || :
    esc_keys+="$esc_key"
    if [[ "$esc_key" == O ]]; then
        IFS= read -r -t 0.1 -N 1 esc_key <&"$g_tty" \
            && esc_keys+="$esc_key"
    fi
    if [[ "$esc_key" == '[' ]]; then
        while \
            IFS= read -r -t 0.1 -N 1 \
                esc_key \
                <&"$g_tty"; do
            esc_keys+="$esc_key"
            [[ $esc_key == [@-~] ]] && break
        done
    fi
    case "$esc_keys" in
        *)
            ui::mv_cl 1 1
            ui::write "key: [$(printf '%q' "${esc_keys}")]"
            debug::log 'readed key: [%s]' "$esc_keys"
            ;;
    esac
}
