#!/usr/bin/env bash

[[ "${picker_ui_editor_loaded+x}" ]] && return 0
picker_ui_editor_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/ui.sh"
#@META

function ui::editor::init() {
    : # TODO
}
