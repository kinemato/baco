#!/usr/bin/env bash

[[ "${picker_main_loaded+x}" ]] && return 0
picker_main_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/init.sh"
source "${PICKER_ROOT}/args.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/loop.sh"
#@META

function main() {
    init::all
    args::read "$@"
    init::stdin # TODO change to async in distant future
    ui::open
    loop::start
    debug::log 'end main'
}
