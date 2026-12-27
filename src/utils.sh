#!/usr/bin/env bash

[[ "${baco_utils_loaded+x}" ]] && return 0
baco_utils_loaded=x

source "${BACO_ROOT}/debug.sh"
#@META

declare -A _utils_width_cache=()

function utils::is_version() {
    declare -i x="$1" y="$2" z="$3"
    (( "${BASH_VERSINFO[0]}" < x )) && return 1
    (( "${BASH_VERSINFO[0]}" > x )) && return 0
    (( "${BASH_VERSINFO[1]}" < y )) && return 1
    (( "${BASH_VERSINFO[1]}" > y )) && return 0
    (( "${BASH_VERSINFO[2]}" < z )) && return 1
    (( "${BASH_VERSINFO[2]}" > z )) && return 0
    return 0
}

function utils::die() {
    printf 'baco: ' >&2
    # shellcheck disable=SC2059
    printf "$@" >&2
    printf '\n' >&2
    exit 1
}

function utils::is_zero_or_positive_integer() {
    [[ "$1" =~ ^[0-9]+$ ]]
}

function utils::plain() {
    printf -v "$1" '%s' "${2//$g_esc\[*(:|;|[0-9])@(m|K)/}"
}

function utils::filter() {
    local line line_cmp pat="$1"
    shopt -u nocasematch
    if ! [[ "$pat" == *[[:upper:]]* ]]; then
        shopt -s nocasematch
    fi
    while IFS= read -r line; do
        utils::plain line_cmp "$line"
        [[ "$line_cmp" == *$pat* ]] && printf '%s\n' "$line"
    done
    utils::plain line_cmp "$line"
    [[ "$line_cmp" == *$pat* ]] && printf '%s' "$line"
    shopt -u nocasematch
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
    local l_utils_replace_to=''
    utils::plain l_utils_replace_to "$4"
    local l_utils_replace_re=''
    # shellcheck disable=SC2295
    case "$l_utils_replace_pat" in
        '') l_utils_replace_re="$l_utils_replace_from";;
        '//'*)
            l_utils_replace_pat="${l_utils_replace_pat:2}"
            l_utils_replace_re="${l_utils_replace_from//$l_utils_replace_pat/"$l_utils_replace_to"}"
            ;;
        '/'*)
            l_utils_replace_pat="${l_utils_replace_pat:1}"
            l_utils_replace_re="${l_utils_replace_from/$l_utils_replace_pat/"$l_utils_replace_to"}"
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

function utils::seg() {
    # shellcheck disable=SC2178
    local -n l_seg_re="$1"
    l_seg_re=()
    local l_seg_c='' l_seg_s='' l_seg_cluster=''
    utils::plain l_seg_s "$2"
    declare -i l_seg_i=0 l_seg_code=0 l_seg_last_code=0 l_seg_2th_last_code=0
    for (( l_seg_i = 0; l_seg_i < "${#l_seg_s}"; l_seg_i++ )); do
        l_seg_c="${l_seg_s:l_seg_i:1}"
        printf -v l_seg_code '%d' "'$l_seg_c"
        printf -v l_seg_last_code '%d' "'${l_seg_cluster: -1}"
        printf -v l_seg_2th_last_code '%d' "'${l_seg_cluster: -2:1}"
        # last cluster end with zero-width ligature
        if (( l_seg_last_code == 0x200D )); then
            l_seg_cluster+="$l_seg_c"
            continue
        fi
        # regional indicator symbols
        if ((
            (l_seg_code >= 0x1F1E6 && l_seg_code <= 0x1F1FF)
            && (l_seg_last_code >= 0x1F1E6 && l_seg_last_code <= 0x1F1FF)
            && !(l_seg_2th_last_code >= 0x1F1E6 && l_seg_2th_last_code <= 0x1F1FF)
        )); then
            l_seg_cluster+="$l_seg_c"
            continue
        fi
        if (( l_seg_code == 0x200D
            || l_seg_code == 0x20E3
            || (l_seg_code >= 0x0300 && l_seg_code <= 0x036F)
            || (l_seg_code >= 0x1AB0 && l_seg_code <= 0x1AFF)
            || (l_seg_code >= 0x1DC0 && l_seg_code <= 0x1DFF)
            || (l_seg_code >= 0x20D0 && l_seg_code <= 0x20FF)
            || (l_seg_code >= 0xFE20 && l_seg_code <= 0xFE2F)
            || (l_seg_code >= 0xFE00 && l_seg_code <= 0xFE0F)
            || l_seg_code == 0x3099
            || l_seg_code == 0x309A
            || (l_seg_code >= 0x1F3FB && l_seg_code <= 0x1F3FF) )); then
            l_seg_cluster+="$l_seg_c"
            continue
        fi
        [[ -n "$l_seg_cluster" ]] \
            && l_seg_re+=( "$l_seg_cluster" )
        l_seg_cluster="$l_seg_c"
    done
    [[ -n "$l_seg_cluster" ]] \
        && l_seg_re+=( "$l_seg_cluster" )
}

function utils::width() {
    local l_width_s="$2" l_width_c=''
    declare -i l_width_w=0 l_width_code=0
    declare -a l_width_list=()
    local l_width_fix2='⌚⌛〈〉⏩⏪⏫⏬⏰⏳◽◾☔☕♈♉♊♋♌♍♎♏♐♑♒♓♿⚓⚡⚪⚫⚽⚾⛄⛅⛎⛔⛪⛲⛳⛵⛺⛽✅✊✋✨❌❎❓❔❕❗➕➖➗➰➿⬛⬜⭐⭕'
    if [[ "$l_width_s" =~ ^[\ -~]*$ ]]; then # pure ascii
        printf -v "$1" '%d' "${#l_width_s}"
        return 0
    fi
    if [[ -n "${_utils_width_cache[$l_width_s]}" ]]; then
        printf -v "$1" '%d' "${_utils_width_cache[$l_width_s]}"
        return 0
    fi
    utils::seg l_width_list "$l_width_s"
    for l_width_c in "${l_width_list[@]}"; do
        printf -v l_width_code '%d' "'${l_width_c:0:1}"
        if (( (l_width_code >= 0x1100 && l_width_code <= 0x115F)
            || (l_width_code >= 0xAC00 && l_width_code <= 0xD7A3)
            || (l_width_code >= 0x2E80 && l_width_code <= 0xA4CF && l_width_code != 0x303F)
            || (l_width_code >= 0xF900 && l_width_code <= 0xFAFF)
            || (l_width_code >= 0xFE30 && l_width_code <= 0xFE6F)
            || (l_width_code >= 0x20000 && l_width_code <= 0x3FFFD)
            || (l_width_code >= 0xFF01 && l_width_code <= 0xFF60)
            || (l_width_code >= 0xFFE0 && l_width_code <= 0xFFE6)
            || (l_width_code >= 0x1F1E6 && l_width_code <= 0x1F1FF)
            || (l_width_code >= 0x1F300 && l_width_code <= 0x1F64F)
            || (l_width_code >= 0x1F680 && l_width_code <= 0x1F6FF)
            || (l_width_code >= 0x1F7E0 && l_width_code <= 0x1F7EB)
            || (l_width_code >= 0x1F900 && l_width_code <= 0x1FAFF)
            || (l_width_code >= 0x1F191 && l_width_code <= 0x1F19A) )) \
            || [[ "$l_width_c" == *$'\uFE0F'* ]] \
            || [[ $l_width_fix2 == *"${l_width_c:0:1}"* ]]; then
            l_width_w+=2
        elif (( l_width_code < 0x20
            || (l_width_code >= 0x7F && l_width_code < 0xA0)
            || l_width_code == 0xFEFF
            || (l_width_code >= 0x200B && l_width_code <= 0x200F)
            || l_width_code == 0x20E3
            || (l_width_code >= 0x0300 && l_width_code <= 0x036F)
            || (l_width_code >= 0x1AB0 && l_width_code <= 0x1AFF)
            || (l_width_code >= 0x1DC0 && l_width_code <= 0x1DFF)
            || (l_width_code >= 0x20D0 && l_width_code <= 0x20FF)
            || (l_width_code >= 0xFE20 && l_width_code <= 0xFE2F)
            || (l_width_code >= 0xFE00 && l_width_code <= 0xFE0F)
            || l_width_code == 0x3099
            || l_width_code == 0x309A
            || (l_width_code >= 0x1F3FB && l_width_code <= 0x1F3FF) )); then
            : # zero-width
        else
            l_width_w+=1
        fi
    done
    _utils_width_cache["$l_width_s"]="$l_width_w"
    printf -v "$1" '%d' "$l_width_w"
}
