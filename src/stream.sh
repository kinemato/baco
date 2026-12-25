#!/usr/bin/env bash

[[ "${baco_stream_loaded+x}" ]] && return 0
baco_stream_loaded=x

source "${BACO_ROOT}/debug.sh"
source "${BACO_ROOT}/utils.sh"
#@META

declare -a _stream_stdin=()
_stream_stdin_all=''
_stream_stdin_block=''
declare -i _stream_filter_in=0
declare -i _stream_filter_out=0
declare -i _stream_filter_pid=0
# 65536 / 4 (maximum number of bytes for wide characters)
declare -i _stream_filter_buffer_max=16384
declare -i _stream_filter_buffer_wrote_size=0
_stream_filter_out_last_line=''

function stream::read_stdin_block() {
    (( g_stream_is_stdin_loading )) || return 0
    if [[ -n "$_stream_stdin_block" ]] \
        && (( g_stream_is_filter_loading )) \
        && (( _stream_filter_in )); then
        return 0
    fi
    declare -i read_status=0
    local IFS=''
    LC_ALL=C read -r -d '' -t 0.02 _stream_stdin_block
    read_status="$?"
    if [[ -n "$_stream_stdin_block" ]]; then
        _stream_stdin+=( "$_stream_stdin_block" )
    fi
    if (( read_status == 1 )); then # EOF
        g_stream_is_stdin_loading=0
        _stream_stdin_all="${_stream_stdin[*]}"
        unset _stream_stdin
        debug::watch_stop read_stdin
    fi
    # [[ -n "$_stream_stdin_block" ]] && debug::log 'stdin_block:[%q]' "$_stream_stdin_block"
}

function stream::read_filter_block() {
    (( g_stream_is_filter_loading )) || return 0
    (( _stream_filter_out )) || return 0
    declare -i read_status=0
    local filter_block=''
    if (( g_stream_is_stdin_loading )); then
        if read -t 0 <&"$_stream_filter_out"; then
            # debug::log 'stream::read_filter_block: read when stdin loading'
            IFS= LC_ALL=C read -r -d '' -t 0.02 filter_block \
                <&"$_stream_filter_out"
            read_status="$?"
        fi
    else
        # debug::log 'stream::read_filter_block: read when stdin loaded'
        IFS= LC_ALL=C read -r -d '' -t 0.04 filter_block \
            <&"$_stream_filter_out"
        read_status="$?"
    fi
    # debug::log 'filter_block: [%q]' "$filter_block"
    stream::_tidy_filter_block "$filter_block"
    stream::_write_filter_in
    if (( read_status == 1 )); then # EOF
        if [[ -n "$_stream_filter_out_last_line" ]]; then
            g_stream_filter_output+=( "$_stream_filter_out_last_line" )
            _stream_filter_out_last_line=''
        fi
        stream::stop_filter
    fi
}

function stream::_write_filter_in() {
    if ! (( g_stream_is_stdin_loading )) \
        && [[ -z "$_stream_stdin_block" ]] \
        && (( _stream_filter_in )); then # no more write
        debug::log 'stream::read_filter_block: close filter in: %i' "$_stream_filter_in"
        exec {_stream_filter_in}>&-
        _stream_filter_in=0
    fi
    (( _stream_filter_in )) || return 0
    declare -i size_writable=$(( \
        _stream_filter_buffer_max - _stream_filter_buffer_wrote_size \
    ))
    utils::max size_writable 0 "$size_writable"
    (( size_writable )) || return 1
    local write_block="${_stream_stdin_block:0:$size_writable}"
    _stream_stdin_block="${_stream_stdin_block:$size_writable}"
    _stream_filter_buffer_wrote_size+="${#write_block}"
    trap '' PIPE
    printf '%s' "$write_block" \
        1>&"$_stream_filter_in" \
        2>/dev/null
    trap - PIPE
}

function stream::_tidy_filter_block() {
    [[ -n "$1" ]] || return 0
    local block="$1"
    declare -a lines=()
    mapfile -t lines <<<"${_stream_filter_out_last_line}${block}"
    _stream_filter_out_last_line="${lines[-1]}"
    unset 'lines[-1]'
    (( "${#lines[@]}" > 0 )) \
        && g_stream_filter_output+=( "${lines[@]}" )
}

function stream::run_filter() {
    debug::log 'stream::run_filter start'
    stream::stop_filter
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
    g_stream_filter_output=()
    _stream_filter_out_last_line=''
    g_stream_is_filter_loading=1
    _stream_stdin_block=''
    _stream_filter_buffer_wrote_size=0
    debug::log 'stream::run_filter end'
}

function stream::stop_filter() {
    debug::log 'stream stop_filter'
    g_stream_is_filter_loading=0
    if (( _stream_filter_pid )); then
        # Sometimes the process dies as soon as the pipe is closed,
        # which will cause an error here.
        kill -- "-$_stream_filter_pid" 2>/dev/null
        wait "$_stream_filter_pid"
        _stream_filter_pid=0
    fi
    if (( _stream_filter_out ));then
        exec {_stream_filter_out}<&-
        _stream_filter_out=0
    fi
    if (( _stream_filter_in )); then
        exec {_stream_filter_in}>&-
        _stream_filter_in=0
    fi
}

function stream::_filter_proc() {
    debug::watch_start filter_proc
    set +m
    local block='' IFS=''
    declare -i read_status=0
    declare -i is_reported=0
    if (( g_stream_is_stdin_loading )); then
        debug::log 'stream::_filter_proc: filter by 1'
        IFS=' '; debug::log 'stream::_filter_proc: filter cmd: [%s]' "${g_opt_filter[*]} $g_ui_input"; IFS=''
        # debug::log 'stream::_filter_proc: stdin:\n%s' "${_stream_stdin[*]}"
        {
            printf '%s' "${_stream_stdin[*]}"
            while :; do
                LC_ALL=C read -r -d '' -t 0.01 block
                read_status="$?"
                printf '%s' "$block"
                # debug::log 'stream::_filter_proc: block:\n%s' "$block"
                [[ -n "$block" ]] && is_reported=0
                if [[ -z "$block" ]] && ! (( is_reported )); then
                    # debug::log 'stream::_filter_proc: send USR2'
                    kill -USR2 $$
                    is_reported=1
                fi
                (( read_status == 1 )) && break
            done
            debug::log 'stream::_filter_proc: stdin EOF'
        } | "${g_opt_filter[@]}" "$g_ui_input" 2>&1
    else
        debug::log 'stream::_filter_proc: filter by 2'
        printf '%s' "$_stream_stdin_all" \
            | "${g_opt_filter[@]}" "$g_ui_input" 2>&1
    fi
    debug::watch_stop filter_proc
}

function stream::get_filter_output_size() {
    printf -v "$1" '%i' "${#g_stream_filter_output[@]}"
}

