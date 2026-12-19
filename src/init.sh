#!/usr/bin/env bash

[[ "${baco_init_loaded+x}" ]] && return 0
baco_init_loaded=x

source "${BACO_ROOT}/debug.sh"
source "${BACO_ROOT}/utils.sh"
source "${BACO_ROOT}/ui.sh"
source "${BACO_ROOT}/stream.sh"
#@META

_init_stty_backup=''

function init::all() {
    shopt -s extglob
    set +m
    init::_trap
    init::_stream
    init::_tty
    init::_escape_sequence
    init::_ui
    init::_keymap
    init::_default_option
}

function init::_trap() {
    trap 'init::_trap_exit' EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 131' QUIT
    trap 'exit 143' TERM
    trap 'g_ui_is_size_changed=1' WINCH
    trap '' TSTP CONT
    trap '_stream_filter_buffer_wrote_size=0' USR2

    debug::log 'traps: \n%s' "$(trap -p)"
}

function init::_trap_exit() {
    debug::log 'start init::_trap_exit'
    trap - EXIT
    stream::stop_filter
    [[ -n $g_tty ]] || return 0
    ui::close
    [[ -n $_init_stty_backup ]] \
        && stty "$_init_stty_backup" <&"$g_tty"
    exec {g_tty}>&-
    debug::log 'end init::_trap_exit'
}

function init::_stream() {
    declare -ag g_stream_filter_output=( '' )
    declare -ig g_stream_is_stdin_loading=1
    [[ -t 0 ]] && g_stream_is_stdin_loading=0
    declare -ig g_stream_is_filter_loading=0
}

function init::_tty() {
    exec {g_tty}<>/dev/tty \
        || utils::die 'cannot open /dev/tty'
    _init_stty_backup=$(stty -g <&"$g_tty") \
        || utils::die '/dev/tty is not a terminal'
    stty -echo -icanon -ixon -iexten -icrnl isig intr '^C' min 1 time 0 \
        <&"$g_tty" \
        || utils::die 'cannot configure terminal'

    debug::log 'g_tty: %s' "$g_tty"
    debug::log 'stty_backup: %s' "$_init_stty_backup"
    debug::log 'stty: %s' "$(stty -g <&"$g_tty")"
    debug::log 'stty: %s' "$(stty -a <&"$g_tty")"
}

function init::_escape_sequence() {
    # moving the cursor is hardcoded in ui::move
    if command -v tput >/dev/null 2>&1; then
        g_esc_dec_screen_open=$(tput smcup 2>/dev/null)
        g_esc_dec_screen_close=$(tput rmcup 2>/dev/null)
    fi
    g_esc_dec_screen_open=${g_esc_dec_screen_open-$'\e[?1049h'}
    g_esc_dec_screen_close=${g_esc_dec_screen_close-$'\e[?1049l'}

    g_esc_dec_autowrap_on=${g_esc_dec_autowrap_on:-$'\e[?7h'}
    g_esc_dec_autowrap_off=${g_esc_dec_autowrap_off:-$'\e[?7l'}
    g_esc_dec_show_cursor=${g_esc_dec_show_cursor:-$'\e[?25h'}
    g_esc_dec_hide_cursor=${g_esc_dec_hide_cursor:-$'\e[?25l'}
    g_esc_csi_clear_to_eol=${g_esc_csi_clear_to_eol:-$'\e[K'}
    g_esc_csi_clear_to_eos=${g_esc_csi_clear_to_eos:-$'\e[J'}
    g_esc_csi_report_cursor_pos=${g_esc_csi_report_cursor_pos:-$'\e[6n'}
    g_esc_sgr_reset=${g_esc_sgr_reset:-$'\e[0m'}
    g_esc_sgr_bold=${g_esc_sgr_bold:-$'\e[1m'}
    g_esc_sgr_underscore=${g_esc_sgr_underscore:-$'\e[4m'}
    g_esc_sgr_reverse=${g_esc_sgr_reverse:-$'\e[7m'}

    g_esc=$'\e'
    g_esc_final_byte='[@-~]'
}

function init::_ui() {
    g_ui_ps2="${BACO_DEFAULT_PS2-> }"
    g_ui_input=''
    g_ui_sign_picking="${BACO_DEFAULT_PICKING_SIGN-*}"
    g_ui_sign_picked="${BACO_DEFAULT_PICKED_SIGN-+}"
    g_ui_style_picking="${BACO_DEFAULT_PICKING_STYLE-$g_esc_sgr_reverse}"
    g_ui_banner="${BACO_DEFAULT_BANNER-  (%s/%s) %s}"
    declare -ig g_ui_cursor_row=1
    declare -ig g_ui_height=0
    declare -ig g_ui_width=0
    declare -ig g_ui_is_size_changed=0
    declare -ig g_ui_base_row=0
    declare -ig g_ui_base_col=0
    declare -ig g_ui_list_picking_pos=0
}

function init::_keymap() {
    g_keymap_confirm="${BACO_KEYMAP_CONFIRM-$'@(\r)'}"
    g_keymap_accept="${BACO_KEYMAP_ACCEPT-$'@(\cY|\t)'}"
    g_keymap_abort="${BACO_KEYMAP_ABORT-$'+(\e|\cG)'}" # use + instead of @, for when someone presses ESC as fast as SUPERMAN
    g_keymap_execute="${BACO_KEYMAP_EXECUTE-$'@(\ex)'}"
    g_keymap_below="${BACO_KEYMAP_BELOW-$'@(\cN|\e\[B|\ej)'}"
    g_keymap_above="${BACO_KEYMAP_ABOVE-$'@(\cP|\e\[A|\ek)'}"
    g_keymap_page_down="${BACO_KEYMAP_PAGE_DOWN-$'@(\e\[6~|\cV)'}"
    g_keymap_page_up="${BACO_KEYMAP_PAGE_UP-$'@(\e\[5~|\ev)'}"
    g_keymap_input="${BACO_KEYMAP_INPUT-'[[:print:]]'}"
    g_keymap_back="${BACO_KEYMAP_BACK-$'@(\cB|\e\[D)'}"
    g_keymap_forward="${BACO_KEYMAP_FORWARD-$'@(\cF|\e\[C)'}"
    g_keymap_home="${BACO_KEYMAP_HOME-$'@(\cA|\e\[H)'}"
    g_keymap_end="${BACO_KEYMAP_END-$'@(\cE|\e\[F)'}"
    g_keymap_back_word="${BACO_KEYMAP_BACK_WORD-$'@(\eb)'}"
    g_keymap_forward_word="${BACO_KEYMAP_FORWARD_WORD-$'@(\ef)'}"
    g_keymap_backspace="${BACO_KEYMAP_BACKSPACE-$'@(\x7f|\cH)'}"
    g_keymap_delete="${BACO_KEYMAP_DELETE-$'@(\cD|\e\[3~)'}"
    g_keymap_del_word="${BACO_KEYMAP_DEL_WORD-$'@(\cW)'}"
    g_keymap_kill_word="${BACO_KEYMAP_KILL_WORD-$'@(\ed)'}"
    g_keymap_del_line="${BACO_KEYMAP_DEL_LINE-$'@(\cU)'}"
    g_keymap_kill_line="${BACO_KEYMAP_KILL_LINE-$'@(\cK)'}"
    g_keymap_multi_toggle="${BACO_KEYMAP_MULTI_TOGGLE-$'@(\cX)'}"
    g_keymap_tail_mode="${BACO_KEYMAP_TAIL_MODE-$'@(\cT)'}"
}

function init::_default_option() {
    g_opt_replace_pattern="${BACO_DEFAULT_REPLACE_PATTERN-//*}"
    g_opt_replace_command="${BACO_DEFAULT_REPLACE_COMMAND}"
    g_opt_query="${BACO_DEFAULT_QUERY}"
    declare -ig g_opt_is_pattern_mode=1
    [[ -n "$g_opt_replace_command" ]] \
        && g_opt_is_pattern_mode=0
    declare -ig g_opt_is_top_to_bottom=1
    [[ -n "$BACO_DEFAULT_REVERSE" ]] && g_opt_is_top_to_bottom=0
    declare -ig g_opt_height="${BACO_DEFAULT_HEIGHT-0}"
    declare -ag g_opt_filter=( 'utils::filter' )
    (( "${#BACO_DEFAULT_FILTER[@]}" > 0 )) \
        && g_opt_filter=( "${BACO_DEFAULT_FILTER[@]}" )
    declare -ig g_opt_is_tail_mode="${BACO_DEFAULT_IS_TAIL_MODE-0}"
}
