#!/usr/bin/env bash

function debug_break_point(){
    local args=("$@")
    printf 'debug break point: ' >&2
    printf "${args[@]}" >&2
    printf '\n' >&2
    read
}

function debug_message(){
    local args=("$@")
    printf 'debug message: ' >&2
    printf "${args[@]}" >&2
    printf '\n' >&2
}
