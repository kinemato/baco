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

function utils::is_zero_or_positive_integer() {
    [[ $1 =~ ^[0-9]+$ ]]
}

function utils::filter() {
    debug::watch_start default_filter
    local line
    while IFS= read -r line; do
        [[ "$line" == *$1* ]] \
            && printf '%s\n' "$line"
    done
    [[ -n "$line" ]] \
    && [[ "$line" == *$1* ]] \
        && printf '%s' "$line"
    debug::watch_stop default_filter
    return 0
}

function utils::min() {
    local l_utils_min_re="$1"
    shift 1
    declare -i l_utils_min_v="$1" l_utils_min_new_v=0
    for l_utils_min_new_v in "$@"; do
        (( l_utils_min_v > l_utils_min_new_v )) \
            && l_utils_min_v="$l_utils_min_new_v"
    done
    printf -v "$l_utils_min_re" '%i' "$l_utils_min_v"
}

function utils::max() {
    local l_utils_max_re="$1"
    shift 1
    declare -i l_utils_max_v="$1" l_utils_max_new_v=0
    for l_utils_max_new_v in "$@"; do
        (( l_utils_max_v < l_utils_max_new_v )) \
            && l_utils_max_v="$l_utils_max_new_v"
    done
    printf -v "$l_utils_max_re" '%i' "$l_utils_max_v"
}

function utils::reverse() {
    declare -i l_utils_reverse_v="${!1}"
    if (( l_utils_reverse_v )); then
        printf -v "$1" '%i' '0'
    else
        printf -v "$1" '%i' '1'
    fi
}

function utils::replace() {
    local l_utils_replace_pat="$2"
    local l_utils_replace_from="$3"
    local l_utils_replace_to="$4"
    local l_utils_replace_re=''
    # shellcheck disable=SC2295
    case "$l_utils_replace_pat" in
        '//'*)
            l_utils_replace_pat="${l_utils_replace_pat:2}"
            l_utils_replace_re="${l_utils_replace_from//$l_utils_replace_pat/$l_utils_replace_to}"
            ;;
        '/'*)
            l_utils_replace_pat="${l_utils_replace_pat:1}"
            l_utils_replace_re="${l_utils_replace_from/$l_utils_replace_pat/$l_utils_replace_to}"
            ;;
        '##'*)
            l_utils_replace_pat="${l_utils_replace_pat:2}"
            l_utils_replace_re="$l_utils_replace_to${l_utils_replace_from##$l_utils_replace_pat}"
            ;;
        '#'*)
            l_utils_replace_pat="${l_utils_replace_pat:1}"
            l_utils_replace_re="$l_utils_replace_to${l_utils_replace_from#$l_utils_replace_pat}"
            ;;
        '%%'*)
            l_utils_replace_pat="${l_utils_replace_pat:2}"
            l_utils_replace_re="${l_utils_replace_from%%$l_utils_replace_pat}$l_utils_replace_to"
            ;;
        '%'*)
            l_utils_replace_pat="${l_utils_replace_pat:1}"
            l_utils_replace_re="${l_utils_replace_from%$l_utils_replace_pat}$l_utils_replace_to"
            ;;
        *) return 1;;
    esac
    printf -v "$1" '%s' "$l_utils_replace_re"
    return 0
}

function utils::shrink_lines() {
    : # TODO shrink all line width to size($1)
}
