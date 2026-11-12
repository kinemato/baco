#!/usr/bin/env bash

[[ "${picker_stream_loaded+x}" ]] && return 0
picker_stream_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/utils.sh"
#@META

declare -a _stream_stdin=()
_stream_stdin_all=''
declare -i _stream_stdin_all_size=0
declare -i _stream_stdin_estimate=0
_stream_stdin_block=''
declare -i _stream_filter_in=0
declare -i _stream_filter_out=0
declare -i _stream_filter_pid=0

function stream::read_stdin_block() {
    (( g_stream_is_stdin_loading )) || return 0
    if [[ -n "$_stream_stdin_block" ]] \
        && (( g_stream_is_filter_loading )) \
        && (( _stream_filter_in )); then
        return 0
    fi
    declare -i read_status=0
    local IFS=''
    read -r -d '' -t 0.01 _stream_stdin_block
    read_status="$?"
    if [[ -n "$_stream_stdin_block" ]]; then
        _stream_stdin+=( "$_stream_stdin_block" )
        _stream_stdin_all_size+="${#_stream_stdin_block}"
    fi
    if (( read_status == 1 )); then # EOF
        g_stream_is_stdin_loading=0
        _stream_stdin_all="${_stream_stdin[*]}"
        _stream_stdin_all_size=0
        unset _stream_stdin
        debug::log 'stream::read_stdin_block: close stdin'
    fi
    # [[ -n "$_stream_stdin_block" ]] && debug::log 'stdin_block:\n%s' "$_stream_stdin_block"
}

function stream::read_filter_block() {
    (( g_stream_is_filter_loading )) || return 0
    declare -i read_status=0
    local filter_block=''
    if (( g_stream_is_stdin_loading )); then
        if read -t 0 <&"$_stream_filter_out"; then
            # debug::log 'stream::read_filter_block: read when stdin loading'
            IFS= read -r -d '' -t 0.01 filter_block \
                <&"$_stream_filter_out"
            read_status="$?"
        fi
    else
        # debug::log 'stream::read_filter_block: read when stdin loaded'
        IFS= read -r -d '' -t 0.01 filter_block \
            <&"$_stream_filter_out"
        read_status="$?"
    fi
    if ! read -t 0 <&"$_stream_filter_out"; then # filter out clear
        # While the output pipe of the filter is empty,
        # quickly write data to the filter.
        if (( _stream_stdin_estimate <= 0 )); then
            if (( _stream_filter_in )); then
                # [[ -n  "$_stream_stdin_block" ]] && debug::log 'stream::read_filter_block: _stream_stdin_block:\n%s' "$_stream_stdin_block"
                # debug::log 'stream::read_filter_block: write into filter_in'
                trap '' PIPE
                printf '%s' "$_stream_stdin_block" \
                    1>&"$_stream_filter_in" \
                    2>/dev/null
                trap - PIPE
                _stream_stdin_block=''
                # debug::log 'stream::read_filter_block: g_stream_is_stdin_loading: %s' "$g_stream_is_stdin_loading"
                if ! (( g_stream_is_stdin_loading )); then
                    debug::log 'stream::read_filter_block: close filter in: %i' "$_stream_filter_in"
                    exec {_stream_filter_in}>&-
                    _stream_filter_in=0
                fi
            fi
        else
            _stream_stdin_estimate=$(( _stream_stdin_estimate - "${#_stream_stdin_block}" ))
        fi
    fi
    stream::_tidy_filter_block "$filter_block"
    if (( read_status == 1 )); then # EOF
        stream::stop_filter
    fi
}

function stream::_tidy_filter_block() {
    [[ -n "$1" ]] || return 0
    local block="$1"
    declare -i last_index=$(( "${#g_stream_filter_output[@]}" - 1 ))
    local last_line="${g_stream_filter_output[last_index]}"
    unset "g_stream_filter_output[$last_index]"
    declare -a lines=()
    mapfile -t lines <<<"${last_line}${block}"
    g_stream_filter_output+=( "${lines[@]}" )
}

function stream::run_filter() {
    debug::log 'stream::run_filter start'
    stream::stop_filter
    g_callback_before_exit=( 'stream::stop_filter' )
    set -m
    coproc _stream_filter_proc { stream::_filter_proc; }
    set +m
    declare -i filter_proc_out="${_stream_filter_proc[0]}"
    declare -i filter_proc_in="${_stream_filter_proc[1]}"
    exec {_stream_filter_out}<&"$filter_proc_out"
    exec {_stream_filter_in}>&"$filter_proc_in"
    exec {filter_proc_out}<&-
    exec {filter_proc_in}>&-
    # shellcheck disable=SC2154
    _stream_filter_pid="$_stream_filter_proc_PID"
    g_stream_filter_output=( '' )
    g_stream_is_filter_loading=1
    _stream_stdin_estimate=_stream_stdin_all_size
    debug::log 'stream::run_filter end'
}

function stream::stop_filter() {
    debug::log 'stream stop_filter'
    g_stream_is_filter_loading=0
    _stream_stdin_block=''
    if (( _stream_filter_out ));then
        exec {_stream_filter_out}<&-
        _stream_filter_out=0
    fi
    if (( _stream_filter_in )); then
        exec {_stream_filter_in}>&-
        _stream_filter_in=0
    fi
    if (( _stream_filter_pid )); then
        # Sometimes the process dies as soon as the pipe is closed,
        # which will cause an error here.
        kill -- "-$_stream_filter_pid" 2>/dev/null
        wait "$_stream_filter_pid"
        _stream_filter_pid=0
    fi

    "${g_callback_filter_loaded[@]}"
}

function stream::_filter_proc() {
    debug::log 'stream::_filter_proc start'
    set +m
    local block='' IFS=''
    declare -i read_status=0
    if (( g_stream_is_stdin_loading )); then
        debug::log 'stream::_filter_proc: filter by 1'
        IFS=' '; debug::log 'stream::_filter_proc: filter cmd: [%s]' "${g_opt_filter[*]} $g_ui_input"; IFS=''
        # debug::log 'stream::_filter_proc: stdin:\n%s' "${_stream_stdin[*]}"
        {
            printf '%s' "${_stream_stdin[*]}"
            while :; do
                read -r -d '' -t 0.05 block
                read_status="$?"
                printf '%s' "$block"
                # [[ -n  "$block" ]] && debug::log 'stream::_filter_proc: block:\n%s' "$block"
                # TODO add a pipe to give feedback on how much coproc have read
                (( read_status == 1 )) && break
            done
            debug::log 'stream::_filter_proc: stdin EOF'
        } | "${g_opt_filter[@]}" "$g_ui_input"
    else
        debug::log 'stream::_filter_proc: filter by 2'
        printf '%s' "$_stream_stdin_all" \
            | "${g_opt_filter[@]}" "$g_ui_input"
    fi
    debug::log 'stream::_filter_proc end'
}

function stream::get_filter_output_size() {
    declare -i size="${#g_stream_filter_output[@]}"
    [[ -z "${g_stream_filter_output[size - 1]}" ]] \
        && (( size-- ))
    printf -v "$1" '%i' "$size"
}

