#!/usr/bin/env bash

[[ "${baco_ui_editor_loaded+x}" ]] && return 0
baco_ui_editor_loaded=x

source "${BACO_ROOT}/debug.sh"
source "${BACO_ROOT}/ui.sh"
#@META

_ui_editor_origin_input=''
_ui_editor_input_buf=''
declare -i _ui_editor_pos=0
declare -i _ui_editor_shift=0
declare -i _ui_editor_is_query_change=1
declare -i _ui_editor_is_cursor_move=1

declare -a _ui_editor_query=( '' )
declare -i _ui_editor_index=0
declare -i _ui_editor_cursor_window_index=0
declare -i _ui_editor_cursor_pos=1

function ui::editor::init() {
    if (( g_opt_is_top_to_bottom )); then
        _ui_editor_pos=1
    else
        _ui_editor_pos=g_ui_height
    fi
    utils::width _ui_editor_shift "$g_ui_ps2"
    _ui_editor_is_query_change=1
}

function ui::editor::replace() {
    ui::editor::drain_input_buf
    ui::editor::get_replaced_text g_ui_input "$1"
    ui::editor::update_query
    _ui_editor_cursor_window_index=0
    _ui_editor_is_query_change=1
}

function ui::editor::input() {
    _ui_editor_input_buf+="$1"
    _ui_editor_is_query_change=1
}

function ui::editor::accept() {
    ui::editor::drain_input_buf
    _ui_editor_origin_input="$g_ui_input"
}

function ui::editor::abort() {
    _ui_editor_input_buf=''
    g_ui_input="$_ui_editor_origin_input"
    ui::editor::update_query
    (( _ui_editor_cursor_window_index > _ui_editor_index )) \
        && _ui_editor_cursor_window_index=0
    _ui_editor_is_query_change=1
}

function ui::editor::delete() {
    ui::editor::drain_input_buf
    declare -i i="$_ui_editor_index"
    (( i + 1 == "${#_ui_editor_query[@]}" )) && return 1
    unset "_ui_editor_query[$i]"
    _ui_editor_query=( "${_ui_editor_query[@]}" )
    local IFS=''
    g_ui_input="${_ui_editor_query[*]}"
    _ui_editor_origin_input="$g_ui_input"
    _ui_editor_is_query_change=1
}

function ui::editor::backspace() {
    ui::editor::drain_input_buf
    (( _ui_editor_index == 0 )) && return 1
    (( _ui_editor_index-- ))
    unset "_ui_editor_query[$_ui_editor_index]"
    _ui_editor_query=( "${_ui_editor_query[@]}" )
    local IFS=''
    g_ui_input="${_ui_editor_query[*]}"
    _ui_editor_origin_input="$g_ui_input"
    _ui_editor_is_query_change=1
}

function ui::editor::_get_next_word_index() {
    declare -i l_next_word_index_dire=$(( "$2" % 2 ))
    declare -i l_next_word_index_i=$(( _ui_editor_index + l_next_word_index_dire ))
    declare -i l_next_word_index_max=$(( "${#_ui_editor_query[@]}" - 1 ))
    if (( l_next_word_index_dire == 0
        || l_next_word_index_i < 0
        || l_next_word_index_i > l_next_word_index_max )); then
        printf -v "$1" '%d' "$_ui_editor_index"
        return 0
    fi
    declare -i l_next_word_index_head_blank=0
    local l_next_word_index_div='!"#$%&'\''()*+,./:;<=>?@[\^`{|}~'
    local l_next_word_index_c="${_ui_editor_query[l_next_word_index_i]}"
    if [[ "$l_next_word_index_c" == *["$l_next_word_index_div"]* ]]; then
        printf -v "$1" '%d' "$l_next_word_index_i"
        return 0
    elif [[ "$l_next_word_index_c" =~ ^[[:blank:]]*$ ]]; then
        l_next_word_index_head_blank=1
    else
        l_next_word_index_head_blank=0
    fi
    l_next_word_index_i=$(( l_next_word_index_i + l_next_word_index_dire ))
    while (( l_next_word_index_i >= 0
        && l_next_word_index_i <= l_next_word_index_max )); do
        l_next_word_index_c="${_ui_editor_query[l_next_word_index_i]}"
        if [[ "$l_next_word_index_c" == *["$l_next_word_index_div"]* ]]; then
            if (( l_next_word_index_head_blank )); then
                break
            else
                l_next_word_index_i=$(( l_next_word_index_i - l_next_word_index_dire ))
                break
            fi
        elif [[ "$l_next_word_index_c" =~ ^[[:blank:]]*$ ]]; then
            if ! (( l_next_word_index_head_blank )); then
                l_next_word_index_i=$(( l_next_word_index_i - l_next_word_index_dire ))
                break
            fi
        else
            l_next_word_index_head_blank=0
        fi
        l_next_word_index_i=$(( l_next_word_index_i + l_next_word_index_dire ))
    done
    (( l_next_word_index_dire < 0 )) \
        && utils::max l_next_word_index_i 0 "$l_next_word_index_i"
    (( l_next_word_index_dire > 0 )) \
        && utils::min l_next_word_index_i \
            "$l_next_word_index_max" \
            "$l_next_word_index_i"
    printf -v "$1" '%d' "$l_next_word_index_i"
}

function ui::editor::del_word() {
    ui::editor::drain_input_buf
    (( _ui_editor_index == 0 )) && return 1
    declare -i i="$_ui_editor_index" next_i=0
    ui::editor::_get_next_word_index next_i -1
    while (( i-- > next_i )); do
        unset "_ui_editor_query[$i]"
    done
    _ui_editor_index="$next_i"
    _ui_editor_query=( "${_ui_editor_query[@]}" )
    local IFS=''
    g_ui_input="${_ui_editor_query[*]}"
    _ui_editor_origin_input="$g_ui_input"
    _ui_editor_is_query_change=1
}

function ui::editor::kill_word() {
    ui::editor::drain_input_buf
    declare -i i="$_ui_editor_index" next_i=0 l="${#_ui_editor_query[@]}"
    (( i == l - 1 )) && return 1
    ui::editor::_get_next_word_index next_i 1
    while (( i < next_i )); do
        unset "_ui_editor_query[$i]"
        (( i++ ))
    done
    (( i != l - 1 )) && unset "_ui_editor_query[$i]"
    _ui_editor_query=( "${_ui_editor_query[@]}" )
    local IFS=''
    g_ui_input="${_ui_editor_query[*]}"
    _ui_editor_origin_input="$g_ui_input"
    _ui_editor_is_query_change=1
}

function ui::editor::del_line() {
    ui::editor::drain_input_buf
    (( _ui_editor_index == 0 )) && return 1
    declare -i i="$_ui_editor_index"
    while (( i-- > 0 )); do
        unset "_ui_editor_query[$i]"
    done
    _ui_editor_index=0
    _ui_editor_query=( "${_ui_editor_query[@]}" )
    local IFS=''
    g_ui_input="${_ui_editor_query[*]}"
    _ui_editor_origin_input="$g_ui_input"
    _ui_editor_is_query_change=1
}

function ui::editor::kill_line() {
    ui::editor::drain_input_buf
    declare -i i="$_ui_editor_index" l="${#_ui_editor_query[@]}"
    (( i == l - 1 )) && return 1
    while (( i < l - 1 )); do
        unset "_ui_editor_query[$i]"
        (( i++ ))
    done
    _ui_editor_query=( "${_ui_editor_query[@]}" )
    _ui_editor_index=$(( "${#_ui_editor_query[@]}" - 1 ))
    local IFS=''
    g_ui_input="${_ui_editor_query[*]}"
    _ui_editor_origin_input="$g_ui_input"
    _ui_editor_is_query_change=1
}

function ui::editor::cursor_back() {
    ui::editor::drain_input_buf
    utils::max _ui_editor_index 0 $(( _ui_editor_index - 1 ))
    _ui_editor_is_cursor_move=1
}

function ui::editor::cursor_forward() {
    ui::editor::drain_input_buf
    utils::min _ui_editor_index \
        $(( "${#_ui_editor_query[@]}" - 1 )) \
        $(( _ui_editor_index + 1 ))
    _ui_editor_is_cursor_move=1
}

function ui::editor::cursor_back_word() {
    ui::editor::drain_input_buf
    ui::editor::_get_next_word_index _ui_editor_index -1
    _ui_editor_is_cursor_move=1
}

function ui::editor::cursor_forward_word() {
    ui::editor::drain_input_buf
    ui::editor::_get_next_word_index _ui_editor_index 1
    _ui_editor_is_cursor_move=1
}

function ui::editor::cursor_home() {
    ui::editor::drain_input_buf
    _ui_editor_index=0
    _ui_editor_is_cursor_move=1
}

function ui::editor::cursor_end() {
    ui::editor::drain_input_buf
    _ui_editor_index=$(( "${#_ui_editor_query[@]}" - 1 ))
    _ui_editor_is_cursor_move=1
}

function ui::editor::_refresh() {
    ui::mv_cl "$_ui_editor_pos"
    local IFS=''
    ui::writef '%s%s ' \
        "$g_ui_ps2" \
        "${_ui_editor_query[*]:$_ui_editor_cursor_window_index}"
    ui::move "$_ui_editor_pos" "$_ui_editor_cursor_pos"
}

function ui::editor::_refresh_cursor() {
    declare -i w=0 w_cur=0 w_max=$(( g_ui_width - _ui_editor_shift - 1 ))
    if (( _ui_editor_index <= _ui_editor_cursor_window_index
        && _ui_editor_cursor_window_index > 0 )); then
        utils::max _ui_editor_cursor_window_index 0 $(( _ui_editor_index - 1 ))
        w_cur=0
        (( _ui_editor_cursor_window_index > 0 )) \
            && utils::width w_cur "${_ui_editor_query[$_ui_editor_cursor_window_index]}"
        _ui_editor_cursor_pos=$(( _ui_editor_shift + w_cur  + 1 ))
        _ui_editor_is_query_change=1
        return
    fi
    declare -i i="$_ui_editor_cursor_window_index"
    for (( i="$_ui_editor_cursor_window_index"; i < _ui_editor_index; i++ )); do
        utils::width w_cur "${_ui_editor_query[$i]}"
        w+="$w_cur"
        while (( w >= w_max && _ui_editor_cursor_window_index < i)); do
            utils::width w_cur "${_ui_editor_query[$_ui_editor_cursor_window_index]}"
            w=$(( w - w_cur ))
            _ui_editor_cursor_window_index+=1
            _ui_editor_is_query_change=1
        done
    done
    _ui_editor_cursor_pos=$(( _ui_editor_shift + w + 1 ))
    if ! (( _ui_editor_is_query_change )); then
        ui::move "$_ui_editor_pos" "$_ui_editor_cursor_pos"
    fi
}

function ui::editor::lazy_refresh() {
    ui::editor::drain_input_buf
    if (( _ui_editor_pos != g_ui_cursor_row )); then
        ui::move "$_ui_editor_pos" "$_ui_editor_cursor_pos"
    fi
    if (( _ui_editor_is_cursor_move )) \
        || (( _ui_editor_is_query_change )); then
        ui::editor::_refresh_cursor
        _ui_editor_is_cursor_move=0
    fi
    if (( _ui_editor_is_query_change )); then
        debug::log 'ui::editor::lazy_refresh: query: [%s]' "${_ui_editor_query[*]}"
        debug::log 'ui::editor::lazy_refresh: index: %d' "$_ui_editor_index"
        ui::editor::_refresh
        _ui_editor_is_query_change=0
    fi
}

function ui::editor::get_replaced_text() {
    local l_get_replaced_text=''
    if (( g_opt_is_pattern_mode )); then
        debug::log 'ui::editor::get_replaced_text: by pattern [%s]' "$g_opt_replace_pattern"
        utils::replace l_get_replaced_text \
            "$g_opt_replace_pattern" \
            "$_ui_editor_origin_input" \
            "$2"
    else
        debug::log 'ui::editor::get_replaced_text: by command [%s]' "$g_opt_replace_command"
        "$g_opt_replace_command" "$_ui_editor_origin_input" "$2"
        l_get_replaced_text="$BACO_REPLACE_RESULT"
    fi
    l_get_replaced_text="${l_get_replaced_text//$g_esc\[*(:|;|[0-9])+(m|K)/}"
    printf -v "$1" '%s' "$l_get_replaced_text"
}

function ui::editor::update_query() {
    declare -i last_l="${#_ui_editor_query[@]}" new_l=0
    utils::seg _ui_editor_query "$g_ui_input"
    _ui_editor_query+=( '' )
    new_l="${#_ui_editor_query[@]}"
    if (( new_l > last_l )); then
        _ui_editor_index+=$(( new_l - last_l ))
    fi
    utils::min _ui_editor_index "$_ui_editor_index" $(( new_l - 1 ))
}

function ui::editor::drain_input_buf() {
    [[ -z "$_ui_editor_input_buf" ]] && return 0
    declare -a arr_left=( "${_ui_editor_query[@]:0:$_ui_editor_index}" )
    declare -a arr_right=( "${_ui_editor_query[@]:$_ui_editor_index}" )
    local IFS=''
    g_ui_input="${arr_left[*]}${_ui_editor_input_buf}${arr_right[*]}"
    g_ui_input="${g_ui_input//$g_esc\[*(:|;|[0-9])+(m|K)/}"
    _ui_editor_origin_input="$g_ui_input"
    _ui_editor_input_buf=''
    ui::editor::update_query
}
