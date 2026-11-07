#!/usr/bin/env bash

[[ "${picker_loop_loaded+x}" ]] && return 0
picker_loop_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/stream.sh"
source "${PICKER_ROOT}/key.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/ui.editor.sh"
source "${PICKER_ROOT}/ui.list.sh"
source "${PICKER_ROOT}/timer.sh"
#@META

declare -i _loop_timer_live=0

function loop::start() {
    ui::list::init
    ui::editor::init
    timer::regist 'stream::run_filter'
    timer::invoke 0
    while :; do
        loop::_task_trigger_timer
        loop::_task_refresh_size
        loop::_task_read_stdin_block
        loop::_task_read_filter_block
        loop::_task_read_key
        loop::_task_draw_ui
    done
}

function loop::_task_trigger_timer() {
    timer::trigger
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
    key::read_key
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
