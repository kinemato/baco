#!/usr/bin/env bash

[[ "${baco_main_loaded+x}" ]] && return 0
baco_main_loaded=x

source "${BACO_ROOT}/debug.sh"
source "${BACO_ROOT}/init.sh"
source "${BACO_ROOT}/args.sh"
source "${BACO_ROOT}/loop.sh"
#@META

function main() {
    init::all
    args::read "$@"
    loop::start
    debug::log 'end main'
}
