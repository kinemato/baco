#!/usr/bin/env bash

[[ "${picker_utils_loaded+x}" ]] && return 0
picker_utils_loaded=x

source "${PICKER_ROOT}/debug.sh"
#@META

function utils::die() {
    printf 'picker: ' >&2
    # shellcheck disable=SC2059
    printf "$@" >&2
    printf '\n' >&2
    exit 1
}

function utils::is_positive_integer() {
    [[ $1 =~ ^[0-9]+$ ]]
}

function utils::shrink_lines() {
    : # TODO shrink all line width to size($1)
}
