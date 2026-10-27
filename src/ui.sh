#!/usr/bin/env bash

[[ "${picker_ui_loaded+x}" ]] && return 0
picker_ui_loaded=x

source "${PICKER_ROOT}/debug.sh"
#@META

function ui::open() {
    : # TODO
}

function ui::close() {
    : # TODO
    debug::break_point 'in ui::close'
}

function ui::clean() {
    : # TODO
}
