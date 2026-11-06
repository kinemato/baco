#!/usr/bin/env bash

[[ "${picker_stream_loaded+x}" ]] && return 0
picker_stream_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/utils.sh"
#@META

declare _stream_stdin_block

function stream::read_stdin_block() {
    (( g_stream_is_stdin_loading )) || return 0
    [[ -n "$_stream_stdin_block" ]] \
        && (( g_stream_is_filter_loading )) \
        && (( g_stream_filter_in )) \
        && return 0
    declare -i read_status=0
    IFS= read -r -t 0.01 -N 1024 _stream_stdin_block
    read_status="$?"
    [[ -n "$_stream_stdin_block" ]] \
        && g_stream_stdin+=( "$_stream_stdin_block" )
    if (( read_status == 1 )); then # EOF
        g_stream_is_stdin_loading=0
        IFS= g_stream_stdin_all="${g_stream_stdin[*]}"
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
            IFS= read -r -t 0.01 -N 2048 filter_block \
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
        # complete by using read -t 0.  Therefore, after reading stdin, use a
        # waiting time of 0.1 to read the output of the filter.
        IFS= read -r -t 0.01 -N 2048 filter_block \
            <&"$g_stream_filter_out"
        read_status="$?"
    fi
    if (( read_status == 0 )); then # normal read
        stream::_tidy_filter_block "$filter_block"
    elif (( read_status > 128 )); then # timeout
        # While the output pipe of the filter is empty,
        # quickly write data to the filter.
        if (( g_stream_filter_in )); then
            trap '' PIPE
            printf '%s' "$_stream_stdin_block" \
                >&"$g_stream_filter_in" \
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
    set +m
    local block=''
    if (( g_stream_is_stdin_loading )); then
        {
            IFS= printf '%s' "${g_stream_stdin[*]}"
            while IFS= read -r -N 1024 block; do
                printf '%s' "$block"
            done
            printf '%s' "$block"
        } | "${g_opt_filter[@]}" "$g_opt_query" 2>&1
    else
        printf '%s' "$g_stream_stdin_all" \
            | "${g_opt_filter[@]}" "$g_opt_query" 2>&1
    fi
}
