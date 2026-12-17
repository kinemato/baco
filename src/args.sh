#!/usr/bin/env bash

[[ "${picker_args_loaded+x}" ]] && return 0
picker_args_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/utils.sh"
#@META

declare -i _args_option_index
declare -a _args_all

function args::read() {
    local arg
    _args_all=("$@")
    for (( _args_option_index=0; \
            _args_option_index<${#_args_all[@]}; \
            _args_option_index++ )); do
        arg="${_args_all[_args_option_index]}"
        case "$arg" in
            --)
                _args_option_index+=1
                break
                ;;
            --*=*)
                args::_read_long_options_with_arg "${arg#--}"
                ;;
            --*)
                args::_read_long_options '' "${arg#--}"
                ;;
            -*)
                args::_read_short_options "${arg#-}"
                ;;
            *) break ;;
        esac
    done
    shift $_args_option_index
    (( ${#@} > 0 )) \
        && g_opt_filter=("$@") || :

    debug::log 'g_opt_query: %s' "$g_opt_query"
    debug::log 'g_opt_is_pattern_mode: %s' "$g_opt_is_pattern_mode"
    debug::log 'g_opt_replace_pattern: %s' "$g_opt_replace_pattern"
    debug::log 'g_opt_replace_command: %s' "$g_opt_replace_command"
    debug::log 'g_opt_is_tail_mode: %s' "$g_opt_is_tail_mode"
    debug::log 'g_opt_filter: %s' "${g_opt_filter[*]}"
}

function args::_read_short_options() {
    local i opt_short opt_long
    for (( i=0; i<${#1}; i++ )); do
        opt_short="${1:i:1}"
        case "$opt_short" in
            q) opt_long='query' ;;
            r) opt_long='replace-pattern' ;;
            R) opt_long='replace-command' ;;
            # --reverse: long option only
            h) opt_long='height' ;;
            t) opt_long='tail' ;;
            *) opt_long='' ;;
        esac
        args::_read_long_options "$opt_short" "$opt_long"
    done
}

function args::_read_long_options_with_arg() {
    local opt="${1%%=*}" arg="=${1#*=}"
    args::_read_long_options '' "$opt" "$arg"
}

function args::_read_long_options() {
    local opt_short="$1" opt_long="$2" arg="$3"
    local opt_name="${opt_short:-$opt_long}"
    case "$opt_long" in
        query)
            if [[ -n "$arg" ]]; then
                g_opt_query="${arg:1}"
            else
                args::_get_opt_arg "$opt_name" 1
                g_opt_query="${_args_all[_args_option_index]}"
            fi
            ;;
        replace-pattern)
            if [[ -n "$arg" ]]; then
                g_opt_replace_pattern="${arg:1}"
            else
                args::_get_opt_arg "$opt_name" 1
                g_opt_replace_pattern="${_args_all[_args_option_index]}"
            fi
            utils::replace _ "$g_opt_replace_pattern" '' '' \
                || utils::die \
                    'wrong option -- %s: %s is not a pattern' \
                    "$opt_name" "$g_opt_replace_pattern"
            g_opt_is_pattern_mode=1
            ;;
        replace-command)
            if [[ -n "$arg" ]]; then
                g_opt_replace_command="${arg:1}"
            else
                args::_get_opt_arg "$opt_name" 1
                g_opt_replace_command="${_args_all[_args_option_index]}"
            fi
            g_opt_is_pattern_mode=0
            ;;
        reverse) # long option only
            utils::reverse g_opt_is_top_to_bottom
            ;;
        height)
            local h=''
            if [[ -n "$arg" ]]; then
                h="${arg:1}"
                h="${h:-0}"
            else
                args::_get_opt_arg "$opt_name" 1
                h="${_args_all[_args_option_index]}"
            fi
            # prevent from expression injection
            utils::is_zero_or_positive_integer "$h" \
                || utils::die \
                    'wrong option -- %s: %s is not 0 or a positive integer' \
                    "$opt_name" "$h"
            g_opt_height="$h"
            ;;
        tail)
            g_opt_is_tail_mode=1
            ;;
        *)
            utils::die 'unknown option -- %s' "$opt_name"
            ;;
    esac
}

function args::_get_opt_arg() {
    declare -i arg_count="$2"
    (( arg_count )) || arg_count=1
    _args_option_index+="$arg_count"
    (( _args_option_index >= ${#_args_all[@]} )) \
        && utils::die 'wrong option -- %s: needs %s argument' \
            "$1" "$arg_count"
}
