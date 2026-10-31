#!/usr/bin/env bash

[[ "${picker_args_loaded+x}" ]] && return 0
picker_args_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/utils.sh"
#@META

function args::read() {
    local arg args=("$@")
    declare -i opt_i
    for (( opt_i=0; opt_i<${#args[@]}; opt_i++ )); do
        arg="${args[opt_i]}"
        case "$arg" in
            --)
                opt_i+=1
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
    shift $opt_i
    (( ${#@} > 0 )) \
        && g_opt_filter=("$@") || :
}

function args::_read_short_options() {
    local i opt_short opt_long
    for (( i=0; i<${#1}; i++ )); do
        opt_short="${1:i:1}"
        case "$opt_short" in
            i) opt_long='input' ;;
            m) opt_long='multi' ;;
            l) opt_long='live' ;;
            r) opt_long='replace-pattern' ;;
            R) opt_long='replace-command' ;;
            *) opt_long='' ;;
        esac
        args::_read_long_options "$opt_short" "$opt_long"
    done
}

function args::_read_long_options() {
    local opt_short="$1" opt_long="$2"
    local opt_name="${opt_short:-$opt_long}"
    case "$opt_long" in
        input)
            opt_i+=1
            (( opt_i >= ${#args[@]} )) \
                && utils::die 'option "%s" need a argument' "$opt_name"
            g_opt_input="${args[opt_i]}"
            ;;
        multi)
            g_opt_is_multi=1
            ;;
        live)
            g_opt_is_live=1
            ;;
        reverse) # only long
            g_opt_is_reverse=1
            ;;
        replace-pattern)
            opt_i+=1
            (( opt_i >= ${#args[@]} )) \
                && utils::die 'option "%s" need a argument' "$opt_name"
            g_opt_replace_command=''
            g_opt_replace_pattern="${args[opt_i]}"
            ;;
        replace-command)
            opt_i+=1
            (( opt_i >= ${#args[@]} )) \
                && utils::die 'option "%s" need a argument' "$opt_name"
            g_opt_replace_command="${args[opt_i]}"
            g_opt_replace_pattern=''
            ;;
        *)
            utils::die 'unknown option -- %s' "$opt_name"
            ;;
    esac
}
