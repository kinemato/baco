#!/usr/bin/env bash

[[ "${baco_ui_loaded+x}" ]] && return 0
baco_ui_loaded=x

source "${BACO_ROOT}/debug.sh"
source "${BACO_ROOT}/utils.sh"
#@META

_ui_written=''
declare -i _ui_is_opened=0

function ui::printf() {
    # shellcheck disable=SC2059
    printf "$@" >&"$g_tty"
}

function ui::write() {
    _ui_written+="$1"
}

function ui::writef() {
    local v=''
    # shellcheck disable=SC2059
    printf -v v "$@"
    _ui_written+="$v"
}

function ui::draw() {
    [[ -z "$_ui_written" ]] && return 0
    ui::printf '%s%s%s' \
        "$g_esc_dec_hide_cursor" \
        "$_ui_written" \
        "$g_esc_dec_show_cursor"
    _ui_written=''
}

function ui::overwrite() {
    _ui_written="$1"
}

function ui::refresh_size() {
    debug::log 'start ui::refresh_size'
    local i=0 real_height="$g_opt_height"
    read -r \
        g_ui_height \
        g_ui_width \
        < <(stty size <&"$g_tty")
    (( g_ui_height <= 0 || g_ui_width <= 0)) \
        && utils::die 'cannot get terminal size'
    (( real_height == 0 || g_ui_height < real_height )) \
        && real_height="$g_ui_height"
    for (( i=0; i<g_ui_base_row + real_height - g_ui_height; ++i )); do
        ui::mv_cl "$g_ui_height"
        ui::write $'\n'
    done
    (( g_ui_base_row -= i ))
    g_ui_height="$real_height"

    debug::log 'g_ui_height: %s' "$g_ui_height"
    debug::log 'g_ui_width: %s' "$g_ui_width"
}

function ui::init_base_col_row(){
    local LC_ALL=C reply=''
    ui::printf '%s' "$g_esc_csi_report_cursor_pos"
    while ! [[ "$reply" =~ "${g_esc}["([0-9]+)';'([0-9]+)$ ]]; do
        # shellcheck disable=SC2034
        IFS= read -r -d 'R' reply <&"$g_tty"
    done
    g_ui_base_row="${BASH_REMATCH[1]}"
    g_ui_base_col="${BASH_REMATCH[2]}"
    if (( g_ui_base_col == 1 )); then
        (( g_ui_base_row-- ))
        g_ui_base_col=0
    else
        g_ui_base_col=0
    fi
}

function ui::open() {
    (( _ui_is_opened )) && return 0
    ui::overwrite ""
    (( g_opt_height )) \
        || ui::write "$g_esc_dec_screen_open"
    ui::write "$g_esc_dec_autowrap_off"
    ui::write "$g_esc_sgr_reset"
    ui::refresh_size
    _ui_is_opened=1
    ui::draw

    debug::log 'cursor reply: %q' "$reply"
    debug::log 'g_ui_base_row: %s' "$g_ui_base_row"
    debug::log 'g_ui_base_col: %s' "$g_ui_base_col"
}

function ui::close() {
    # this func could be called in trap EXIT
    [[ -n $g_tty ]] || return 0
    (( _ui_is_opened )) || return 0
    ui::overwrite ""
    ui::move 1
    ui::write "${g_esc_sgr_reset}${g_esc_csi_clear_to_eos}"
    (( g_opt_height )) \
        || ui::write "$g_esc_dec_screen_close"
    ui::write "$g_esc_dec_autowrap_on"
    _ui_is_opened=0
    ui::draw
}

function ui::move() {
    declare -i row="$1" col="$2"
    (( row <= 0 )) && row=1
    (( col <= 0 )) && col=1
    g_ui_cursor_row="$row"
    ui::write $'\e'"[$(( g_ui_base_row + row ));$(( g_ui_base_col + col ))H"
}

function ui::clear_to_end() {
    ui::write "${g_esc_sgr_reset}${g_esc_csi_clear_to_eol}"
}

function ui::mv_cl() {
    ui::move "$@"
    ui::clear_to_end
}
