#!/usr/bin/env bash

[[ "${picker_init_loaded+x}" ]] && return 0
picker_init_loaded=x

source "${PICKER_ROOT}/debug.sh"
source "${PICKER_ROOT}/utils.sh"
source "${PICKER_ROOT}/ui.sh"
source "${PICKER_ROOT}/stream.sh"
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
    trap 'init::_cleanup' EXIT
    trap 'exit 129' HUP
    trap 'exit 130' INT
    trap 'exit 131' QUIT
    trap 'exit 143' TERM
    trap 'g_ui_is_size_changed=1' WINCH
    # TODO trap 'TODO' TSTP
    # TODO trap 'TODO' CONT
    trap 'g_stream_filter_buffer_wrote_size=0' USR2

    debug::log 'traps: \n%s' "$(trap -p)"
}

function init::_cleanup() {
    debug::log 'start init::_cleanup'
    trap - EXIT
    stream::stop_filter
    [[ -n $g_tty ]] || return 0
    ui::close
    [[ -n $_init_stty_backup ]] \
        && stty "$_init_stty_backup" <&"$g_tty"
    exec {g_tty}>&-
    debug::log 'end init::_cleanup'
}

function init::_stream() {
    declare -ag g_stream_filter_output=( '' )
    declare -ig g_stream_is_stdin_loading=1
    [[ -t 0 ]] && g_stream_is_stdin_loading=0
    declare -ig g_stream_is_filter_loading=0
    declare -ig g_stream_filter_buffer_wrote_size=0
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
        g_esc_dec_autowrap_on=$(tput smam 2>/dev/null)
        g_esc_dec_autowrap_off=$(tput rmam 2>/dev/null)
        g_esc_dec_show_cursor=$(tput cnorm 2>/dev/null)
        g_esc_dec_hide_cursor=$(tput civis 2>/dev/null)
        g_esc_csi_clear_to_eol=$(tput el 2>/dev/null)
        g_esc_csi_clear_to_eos=$(tput ed 2>/dev/null)
        g_esc_csi_report_cursor_pos=$(tput u7 2>/dev/null)
        g_esc_sgr_reset=$(tput sgr0 2>/dev/null)
        g_esc_sgr_bold=$(tput bold 2>/dev/null)
        g_esc_sgr_underscore=$(tput smul 2>/dev/null)
        g_esc_sgr_reverse=$(tput rev 2>/dev/null)
    fi

    # Use - instead of :- for the following behavior considerations:
    # When tput is unavailable: fall back to ANSI sequence
    # When tput is available but the output is empty
    #     (the terminal explicitly does not support alternate screens):
    #     keep it empty
    # tput is available and outputs normally: retain the value of tput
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
    g_ui_ps2='> '
    g_ui_input=''
    g_ui_sign_picking='*'
    g_ui_sign_picked='+'
    g_ui_style_picking="$g_esc_sgr_reverse"
    g_ui_banner='  (%s/%s) %s'
    declare -ig g_ui_cursor_row=1
    declare -ig g_ui_height=0
    declare -ig g_ui_width=0
    declare -ig g_ui_is_size_changed=0
    declare -ig g_ui_base_row=0
    declare -ig g_ui_base_col=0
    declare -ig g_ui_list_picking_pos=0
}

function init::_keymap() {
    g_keymap_confirm=$'@(\r)'
    g_keymap_accept=$'@(\cY|\t)'
    g_keymap_abort=$'+(\e|\cG)' # use + instead of @, for when someone presses ESC as fast as SUPERMAN
    g_keymap_execute=$'@(\ex)'
    g_keymap_pick_below=$'@(\cN|\cJ|\e\[B)'
    g_keymap_pick_above=$'@(\cP|\cK|\e\[A)'
    g_keymap_pick_page_down=$'@(\e\[6~|\ed)'
    g_keymap_pick_page_up=$'@(\e\[5~|\eu)'
    g_keymap_edit_input='[[:print:]]'
    g_keymap_edit_del_word=$'@(\cW)'
    g_keymap_edit_del_line=$'@(\cU)'
    g_keymap_edit_back=$'@(\cB|\e\[D)'
    g_keymap_edit_forward=$'@(\cF|\e\[C)'
    g_keymap_edit_home=$'@(\cA|\e\[H)'
    g_keymap_edit_end=$'@(\cE|\e\[F)'
    g_keymap_edit_backspace=$'@(\x7f|\cH)'
    g_keymap_edit_delete=$'@(\cD|\e\[3~)'
    g_keymap_multi_toggle=$'@(\cX)'
    g_keymap_list_tail_mode=$'@(\cT)'
}

function init::_default_option() {
    g_opt_replace_pattern='//*'
    g_opt_replace_command=''
    declare -ig g_opt_is_pattern_mode=1
    declare -ig g_opt_is_top_to_bottom=0
    declare -ig g_opt_height=0
    declare -ag g_opt_filter=( 'utils::filter' )
    declare -ig g_opt_is_tail_mode=0
}
