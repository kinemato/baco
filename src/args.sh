#!/usr/bin/env bash

[[ "${baco_args_loaded+x}" ]] && return 0
baco_args_loaded=x

source "${BACO_ROOT}/debug.sh"
source "${BACO_ROOT}/utils.sh"
#@META

declare -i _args_option_index
declare -a _args_all

function args::_set_default() {
    g_opt_replace_pattern="${BACO_DEFAULT_REPLACE_PATTERN-%%*}"
    g_opt_replace_command="${BACO_DEFAULT_REPLACE_COMMAND}"
    g_opt_query="${BACO_DEFAULT_QUERY}"
    declare -ig g_opt_is_pattern_mode=1
    [[ -n "$g_opt_replace_command" ]] \
        && g_opt_is_pattern_mode=0
    declare -ig g_opt_is_top_to_bottom=1
    [[ -n "$BACO_DEFAULT_REVERSE" ]] && g_opt_is_top_to_bottom=0
    declare -ig g_opt_height="${BACO_DEFAULT_HEIGHT-0}"
    declare -ag g_opt_filter=( 'utils::filter' )
    [[ -n "$BACO_DEFAULT_FILTER" ]] && g_opt_filter=( "$BACO_DEFAULT_FILTER" )
    declare -ig g_opt_is_tail_mode="${BACO_DEFAULT_IS_TAIL_MODE-0}"
    declare -ig g_opt_is_lazy_mode="${BACO_DEFAULT_IS_LAZY_MODE-0}"
}

function args::read() {
    args::_set_default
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
    debug::log 'g_opt_is_lazy_mode: %s' "$g_opt_is_lazy_mode"
    debug::log 'g_opt_filter: %s' "${g_opt_filter[*]}"
}

function args::_read_short_options() {
    local i opt_short opt_long
    for (( i=0; i<${#1}; i++ )); do
        opt_short="${1:i:1}"
        case "$opt_short" in
            'q') opt_long='query' ;;
            'r') opt_long='replace-pattern' ;;
            'R') opt_long='replace-command' ;;
            # --reverse: long option only
            # --height: long option only
            't') opt_long='tail' ;;
            'l') opt_long='lazy' ;;
            'h') opt_long='help' ;;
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
        lazy)
            g_opt_is_lazy_mode=1
            ;;
        help)
            args::_print_help
            exit 0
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

function args::_print_help() {
    printf '%s\n' \
        'Usage: baco [OPTIONS] [--] [FILTER...]' \
        '' \
        'Interactive filtering tool written in pure Bash.' \
        '' \
        'Options:' \
        '  -q, --query STRING' \
        '        Start with STRING as the initial query.' \
        '  -r, --replace-pattern PATTERN' \
        '        Use a Bash pattern expression to decide how a picked line' \
        '        replaces the current query. The default %%* replaces the' \
        '        whole query.' \
        '  -R, --replace-command COMMAND' \
        '        Run COMMAND to build the replacement for each picked line.' \
        '        COMMAND receives the query and the picked line, and must set' \
        '        BACO_REPLACE_RESULT.' \
        '      --reverse' \
        '        Display the list from bottom to top.' \
        '      --height N' \
        '        Draw the interface in at most N lines. 0 means full screen.' \
        '  -t, --tail' \
        '        Keep following new lines appended to stdin.' \
        '  -l, --lazy' \
        '        Do not automatically execute the filter, only press <TAB> or' \
        '        Ctrl+Y to actively execute it.' \
        '  -h, --help' \
        '        Show this help message and exit.' \
        '' \
        'Arguments:' \
        '  FILTER...' \
        '        Command and arguments used to filter the input. The query is' \
        '        appended as the last argument. Defaults to a built-in' \
        '        case-insensitive matcher.' \
        '' \
        'Keys (defaults, configurable through BACO_KEYMAP_* variables):' \
        '  Enter                Confirm and print the picked line(s).' \
        '  Tab, Ctrl+Y          Accept the current query and refresh the list.' \
        '  Esc, Ctrl+G          Abort, or leave multi-selection mode.' \
        '  Alt+x                Execute a command on the picked line(s).' \
        '  Ctrl+N, Down, Alt+j  Move the cursor down.' \
        '  Ctrl+P, Up, Alt+k    Move the cursor up.' \
        '  Ctrl+V, PageDown     Move one page down.' \
        '  Alt+v, PageUp        Move one page up.' \
        '  Ctrl+X               Toggle multi-selection.' \
        '  Alt+n                Move to next selected item.' \
        '  Alt+p                Move to previous selected item.' \
        '  Ctrl+T               Toggle tail mode.'
}
