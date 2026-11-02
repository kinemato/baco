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
    debug::log 'g_opt_is_live: %s' "$g_opt_is_live"
    debug::log 'g_opt_replace_pattern: %s' "$g_opt_replace_pattern"
    debug::log 'g_opt_replace_command: %s' "$g_opt_replace_command"
    debug::log 'g_opt_filter: %s' "${g_opt_filter[*]}"
}

function args::_read_short_options() {
    local i opt_short opt_long
    for (( i=0; i<${#1}; i++ )); do
        opt_short="${1:i:1}"
        case "$opt_short" in
            q) opt_long='query' ;;
            l) opt_long='live' ;;
            r) opt_long='replace-pattern' ;;
            R) opt_long='replace-command' ;;
            # --reverse: long option only
            # --height: long option only
            *) opt_long='' ;;
        esac
        args::_read_long_options "$opt_short" "$opt_long"
    done
}

function args::_read_long_options() {
    local opt_short="$1" opt_long="$2"
    local opt_name="${opt_short:-$opt_long}"
    case "$opt_long" in
        query)
            args::_get_opt_arg "$opt_name" 1
            g_opt_query="${_args_all[_args_option_index]}"
            ;;
        live)
            g_opt_is_live=1
            ;;
        replace-pattern)
            args::_get_opt_arg "$opt_name" 1
            g_opt_replace_command=''
            g_opt_replace_pattern="${_args_all[_args_option_index]}"
            ;;
        replace-command)
            args::_get_opt_arg "$opt_name" 1
            g_opt_replace_command="${_args_all[_args_option_index]}"
            g_opt_replace_pattern=''
            ;;
        reverse) # long option only
            g_opt_is_reverse=1
            ;;
        height) # long option only
            args::_get_opt_arg "$opt_name" 1
            # prevent from expression injection
            utils::is_positive_integer "${_args_all[_args_option_index]}" \
                || utils::die \
                    'wrong option -- %s: %s is not a number' \
                    "$opt_name" "${_args_all[_args_option_index]}"
            g_opt_height="${_args_all[_args_option_index]}"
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
