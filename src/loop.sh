#!/usr/bin/env bash

[[ "${picker_loop_loaded+x}" ]] && return 0
picker_loop_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/stream.sh"
source "${PICKER_ROOT}/key.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/ui.list.sh"
source "${PICKER_ROOT}/ui.banner.sh"
source "${PICKER_ROOT}/ui.editor.sh"
source "${PICKER_ROOT}/timer.sh"
#@META

timer::register refresh_filter 'loop::_timer_handle_refresh_filter'

function loop::start() {
    ui::list::init
    ui::banner::init
    ui::editor::init
    ui::editor::accept
    timer::invoke refresh_filter 0
    (( g_opt_is_tail_mode )) && ui::list::toggle_tail_mode 1
    while :; do
        loop::_task_trigger_timer
        loop::_task_refresh_size
        loop::_task_read_stdin_block
        loop::_task_read_filter_block
        loop::_task_read_key
        loop::_task_draw_ui
    done
}

function loop::_timer_handle_refresh_filter() {
    debug::log 'loop _timer_handle'
    ui::list::leave
    ui::list::clear_picked
    stream::run_filter
    ui::banner::show_message_until \
        'loading...' \
        'loop::_banner_loading_msg_cond'
    # toggle twice to refresh
    ui::list::toggle_tail_mode
    ui::list::toggle_tail_mode
}

function loop::_banner_loading_msg_cond() {
    if (( g_stream_is_filter_loading )); then
        return 0
    else
        return 1
    fi
}

function loop::_task_trigger_timer() {
    timer::trigger
}

function loop::_task_refresh_size() {
    (( g_ui_is_size_changed )) || return 0
    ui::refresh_size
    ui::list::init
    ui::banner::init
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
    ui::banner::lazy_refresh
    ui::editor::refresh
    ui::draw
}
