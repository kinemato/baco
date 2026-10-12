#!/usr/bin/env bash
# shellcheck shell=bash

[[ "${PICKER_INIT_LOADED+x}" ]] && return 0
PICKER_INIT_LOADED=x

source "${PICKER_ROOT}/debug.sh"
#@META

function init_default(){
    : && debug_message 'foobar'
}
