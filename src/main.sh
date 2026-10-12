#!/usr/bin/env bash
# shellcheck shell=bash

[[ "${PICKER_MAIN_LOADED+x}" ]] && return 0
PICKER_MAIN_LOADED=x

source "${PICKER_ROOT}/init.sh"
#@META

function main(){
    init_default
}
