#!/usr/bin/env bash

[[ "${baco_loop_loaded+x}" ]] && return 0
baco_loop_loaded=x

source "${BACO_ROOT}/debug.sh"
source "${BACO_ROOT}/stream.sh"
source "${BACO_ROOT}/key.sh"
source "${BACO_ROOT}/ui.sh"
source "${BACO_ROOT}/ui.list.sh"
source "${BACO_ROOT}/ui.banner.sh"
source "${BACO_ROOT}/ui.editor.sh"
source "${BACO_ROOT}/timer.sh"
#@META

timer::register refresh_filter 'loop::_timer_handle_refresh_filter'

function loop::_timer_handle_refresh_filter() {
    ui::list::leave
    ui::list::clear_picked
    ui::list::clear
    ui::editor::abort
    stream::run_filter
    message::set_message \
        0 \
        'loading...' \
        'loop::_msg_cond_loading'
}

function loop::_msg_cond_loading() {
    if (( g_stream_is_filter_loading )); then
        return 0
    else
        return 1
    fi
}

function loop::start() {
    ui::init_base_col_row
    ui::open
    ui::list::init
    ui::banner::init
    ui::editor::init
    ui::editor::input "$g_opt_query"
    ui::editor::accept
    ui::editor::cursor_end
    (( g_opt_is_lazy_mode )) || timer::invoke refresh_filter 0
    (( g_opt_is_tail_mode )) && key::start_tail_mode
    debug::watch_start read_stdin
    while :; do
        loop::_task_trigger_timer
        loop::_task_read_stdin_block
        loop::_task_read_filter_block
        loop::_task_read_key
        loop::_task_refresh_size
        loop::_task_draw_ui
    done
}

function loop::_task_trigger_timer() {
    timer::trigger
}

function loop::_task_refresh_size() {
    (( g_ui_is_size_changed )) || return 0
    g_ui_is_size_changed=0
    ui::refresh_size
    ui::move 1
    ui::write "${g_esc_sgr_reset}${g_esc_csi_clear_to_eos}"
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
    ui::editor::lazy_refresh
    ui::draw
}
