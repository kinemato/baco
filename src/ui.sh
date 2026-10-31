#!/usr/bin/env bash

[[ "${picker_ui_loaded+x}" ]] && return 0
picker_ui_loaded=x

source "${PICKER_ROOT}/debug.sh"
#@META

_ui_written=''
_ui_is_opened=0

function ui::printf() {
    # shellcheck disable=SC2059
    printf "$@" >&"$g_tty"
}

function ui::write() {
    _ui_written+="$1"
}

function ui::draw() {
    ui::printf '%s' "$_ui_written"
    _ui_written=''
}

function ui::get_size() {
    declare -ig r_ui_get_size_row=0 r_ui_get_size_col=0
    read -r \
        r_ui_get_size_row \
        r_ui_get_size_col \
        < <(stty size <&"$g_tty")
    (( r_ui_get_size_row <= 0 )) \
        && r_ui_get_size_row=24
    (( r_ui_get_size_col <= 0 )) \
        && r_ui_get_size_col=80
}

function ui::open() {
    local i=0
    ui::write "$g_esc_dec_screen_open"
    ui::write "$g_esc_dec_autowrap_off"
    ui::write "$g_esc_sgr_reset"
    ui::get_size
    for (( i=0; i<r_ui_get_size_row; ++i )); do
        ui::write $'\n'
    done
    _ui_is_opened=1
    ui::draw
}

function ui::close() {
    # this func could be called in trap EXIT,
    (( _ui_is_opened )) || return 0
    ui::write "$g_esc_dec_screen_close"
    ui::write "$g_esc_dec_autowrap_on"
    ui::draw
}

function ui::move() {
    declare -i row="$1" col="$2"
    (( row <= 0 )) && row=1
    (( col <= 0 )) && col=1
    ui::write $'\e'"[${row};${col}H"
}

function ui::clear_to_end() {
    ui::write "$g_esc_csi_clear_to_end"
}

function ui::mv_cl() {
    ui::move "$@"
    ui::clear_to_end
}
