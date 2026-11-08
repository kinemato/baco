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
    timer::regist 'loop::_timer_handle'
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

function loop::_timer_handle() {
    stream::run_filter
}

function loop::_task_trigger_timer() {
    timer::trigger
}

function loop::_task_refresh_size() {
    (( g_ui_is_size_changed )) || return 0
    ui::refresh_size
    ui::list::init
    ui::editor::init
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
    ui::list::lazy_refresh
    ui::editor::refresh
    ui::draw
}
