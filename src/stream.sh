#!/usr/bin/env bash

[[ "${picker_stream_loaded+x}" ]] && return 0
picker_stream_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/utils.sh"
#@META

_stream_stdin_block=''

function stream::read_stdin_block() {
    (( g_stream_is_stdin_loading )) || return 0
    if [[ -n "$_stream_stdin_block" ]] \
        && (( g_stream_is_filter_loading )) \
        && (( g_stream_filter_in )); then
        return 0
    fi
    declare -i read_status=0
    local IFS=''
    read -r -t 0.01 -N 128 _stream_stdin_block
    read_status="$?"
    [[ -n "$_stream_stdin_block" ]] \
        && g_stream_stdin+=( "$_stream_stdin_block" )
    if (( read_status == 1 )); then # EOF
        g_stream_is_stdin_loading=0
        g_stream_stdin_all="${g_stream_stdin[*]}"
        unset g_stream_stdin
    fi
    [[ -n "$_stream_stdin_block" ]] && debug::log 'stdin_block:\n%s' "$_stream_stdin_block"
}

function stream::read_filter_block() {
    (( g_stream_is_filter_loading )) || return 0
    declare -i read_status=0
    local filter_block=''
    if (( g_stream_is_stdin_loading )); then
        if read -t 0 <&"$g_stream_filter_out"; then
            debug::log 'stream::read_filter_block: read when stdin loading'
            IFS= read -r -t 0.1 -N 128 filter_block \
                <&"$g_stream_filter_out"
            read_status="$?"
        else
            # When stdin is loading and filter does not output any output,
            # it is regarded as timeout.
            read_status=129
        fi
    else
        # If the number of characters happens to be an integer multiple of
        # 2048, it will never be possible to determine whether the reading is
        # complete by using read -t 0. Therefore, after reading stdin, use a
        # waiting time of 0.01 to read the output of the filter.
        IFS= read -r -t 0.1 -N 128 filter_block \
            <&"$g_stream_filter_out"
        read_status="$?"
    fi
    if (( read_status == 0 )); then # normal read
        debug::log 'stream::read_filter_block: normal read'
        stream::_tidy_filter_block "$filter_block"
    elif (( read_status > 128 )); then # timeout
        # While the output pipe of the filter is empty,
        # quickly write data to the filter.
        if (( g_stream_filter_in )); then
            [[ -n  "$_stream_stdin_block" ]] && debug::log 'stream::read_filter_block: _stream_stdin_block:\n%s' "$_stream_stdin_block"
            trap '' PIPE
            printf '%s' "$_stream_stdin_block" \
                1>&"$g_stream_filter_in" \
                2>/dev/null
            trap - PIPE
            _stream_stdin_block=''
            if ! (( g_stream_is_stdin_loading )); then
                exec {g_stream_filter_in}>&-
                g_stream_filter_in=0
            fi
        fi
        stream::_tidy_filter_block "$filter_block"
    else # EOF
        stream::_tidy_filter_block "$filter_block"
        g_stream_is_filter_loading=0
    fi
}

function stream::_tidy_filter_block() {
    local block="$1"
    declare -i last_index=$(( "${#g_stream_filter[@]}" - 1 ))
    while [[ "$block" == *$'\n'* ]]; do
        g_stream_filter["$last_index"]+="${block%%$'\n'*}"
        g_stream_filter+=( '' )
        (( last_index++ ))
        block="${block#*$'\n'}"
    done
    g_stream_filter["$last_index"]+="$block"
}

function stream::run_filter() {
    debug::log 'stream::run_filter start'
    stream::stop_filter
    set -m
    coproc _stream_filter_proc { stream::_filter_proc; }
    set +m
    exec {g_stream_filter_out}<&"${_stream_filter_proc[0]}"
    exec {g_stream_filter_in}<&"${_stream_filter_proc[1]}"
    # shellcheck disable=SC2154
    g_stream_filter_pid="$_stream_filter_proc_PID"
    g_stream_filter=( '' )
    g_stream_is_filter_loading=1
    debug::log 'stream::run_filter end'
}

function stream::stop_filter() {
    g_stream_is_filter_loading=0
    _stream_stdin_block=''
    # Although it's basically impossible to reach 0 here,
    # but I might not be able to sleep at night without this judgment.
    if (( g_stream_filter_pid )) \
        && [[ -v _stream_filter_proc ]]; then
        exec {g_stream_filter_in}>&-
        g_stream_filter_in=0
        kill -- "-$g_stream_filter_pid"
        wait "$g_stream_filter_pid"
    fi
}

function stream::_filter_proc() {
    debug::log 'stream::_filter_proc start'
    set +m
    local block='' IFS=''
    declare -i read_status=0
    if (( g_stream_is_stdin_loading )); then
        debug::log 'stream::_filter_proc: filter by 1'
        # debug::log 'stream::_filter_proc: stdin:\n%s' "${g_stream_stdin[*]}"
        {
            printf '%s' "${g_stream_stdin[*]}"
            while :; do
                read -r -t 0.1 -N 1024 block
                read_status="$?"
                printf '%s' "$block"
                # [[ -n  "$block" ]] && debug::log 'stream::_filter_proc: block:\n%s' "$block"
                (( read_status == 1 )) && break
            done
        } | "${g_opt_filter[@]}" "$g_opt_query" 2>&1
    else
        debug::log 'stream::_filter_proc: filter by 2'
        printf '%s' "$g_stream_stdin_all" \
            | "${g_opt_filter[@]}" "$g_opt_query" 2>&1
    fi
    debug::log 'stream::_filter_proc end'
}
