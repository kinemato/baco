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

function utils::filter() {
    local line
    while IFS= read -r line; do
        [[ "$line" == *$1* ]] \
            && printf '%s\n' "$line"
    done
    [[ -n "$line" ]] \
    && [[ "$line" == *$1* ]] \
        && printf '%s' "$line"
    return 0
}

function utils::min() {
    local re="$1"
    shift 1
    declare -i v="$1" new_v=0
    for new_v in "$@"; do
        (( v > new_v )) && v="$new_v"
    done
    printf -v "$re" '%i' "$v"
}

function utils::max() {
    local re="$1"
    shift 1
    declare -i v="$1" new_v=0
    for new_v in "$@"; do
        (( v < new_v )) && v="$new_v"
    done
    printf -v "$re" '%i' "$v"
}

function utils::reverse() {
    declare -i v="${!1}"
    if (( v )); then
        printf -v "$1" '%i' '0'
    else
        printf -v "$1" '%i' '1'
    fi
}

function utils::shrink_lines() {
    : # TODO shrink all line width to size($1)
}
