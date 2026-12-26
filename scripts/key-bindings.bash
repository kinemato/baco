[[ $- =~ i ]] || return

__baco_file_widget__() {
  local selected="$(__baco_select__)"
  READLINE_LINE="${READLINE_LINE:0:READLINE_POINT}$selected${READLINE_LINE:READLINE_POINT}"
  READLINE_POINT=$((READLINE_POINT + ${#selected}))
}

__baco_select__() {
    BACO_KEYMAP_EXECUTE='' \
    BACO_DEFAULT_HEIGHT="${BACO_DEFAULT_HEIGHT:-15}" \
    BACO_DEFAULT_REPLACE_PATTERN='%%*' \
    BACO_DEFAULT_REPLACE_COMMAND='' \
        baco -- __baco_find_command__ |
            while read -r item || [[ -n "$item" ]]; do
                printf '%q ' "$item" # escape special chars
            done
}

__baco_find_command__() {
    local query="*$1*" label='-ipath'
    [[ "$query" == *[[:upper:]]* ]] && label='-path'
    find . -mindepth 1 \( \
        \( -type d \
            \( \
                -name '.git' \
                -o -name '.vs' \
                -o -name 'node_modules' \
            \) \
        \) \
        -o \
        \( -type f \
            \( \
                -name '*.swp' \
            \) \
        \) \
    \) \
    -prune \
    -o \( \
        -type f \
        "$label" "$query" \
        -printf '%P\n' \
    \) -o \( \
        -type d \
        "$label" "$query" \
        -printf '%P/\n' \
    \) 2>/dev/null
}
export -f __baco_find_command__

__baco_exec_awk() {
  if [[ -z ${__baco_awk-} ]]; then
    __baco_awk=awk
    if [[ $OSTYPE == solaris* && -x /usr/xpg4/bin/awk ]]; then
      __baco_awk=/usr/xpg4/bin/awk
    elif command -v mawk > /dev/null 2>&1; then
      local n x y z d
      IFS=' .' read -r n x y z d <<< $(command mawk -W version 2> /dev/null)
      [[ $n == mawk ]] &&
        (((x * 1000 + y) * 1000 + z >= 1003004)) 2> /dev/null &&
        ((d >= 20230302)) 2> /dev/null &&
        __baco_awk=mawk
    fi
  fi
  LC_ALL=C exec "$__baco_awk" "$@"
}

__baco_history__() {
    local script='
        /^[1-9][0-9]*\t / {
            if ( l != "" ) {
                printf "%s\n", l;
            }
            l = $0;
            sub(/\t/, " ", l);
            next;
        }
        {
            ll = $0;
            sub(/^ */, "", ll);
            l = l "↵" ll;
        }
        END {
            if ( l != "" ) {
                printf "%s\n", l;
            }
        }
    '
    local indexs=$(
        set +o pipefail
        builtin fc -lr -2147483648 2>/dev/null |
            __baco_exec_awk "$script" |
            BACO_KEYMAP_EXECUTE='' \
            BACO_DEFAULT_HEIGHT="${BACO_DEFAULT_HEIGHT:-15}" \
            BACO_DEFAULT_REPLACE_PATTERN='%%*' \
            BACO_DEFAULT_REPLACE_COMMAND='' \
                baco --query "$READLINE_LINE" |
            __baco_exec_awk '
                $1 ~ /^[1-9][0-9]*$/ {
                    printf("%s", div $1);
                    div = ",";
                }'
    )
    local output=$(builtin fc -l -2147483648 | __baco_exec_awk -v indexs="$indexs" '
        BEGIN {
            split(indexs, indexs_arr, ",");
            for(i in indexs_arr) indexs_map[indexs_arr[i]] = 1;
        }
        /^[1-9][0-9]*\t / {
            found = 0;
            if ($1 in indexs_map) {
                found=1;
                sub(/^[1-9][0-9]*\t /, "");
                print;
                next;
            }
        }
        found { print }
    ')
    READLINE_LINE="$output"
    if [[ -z "$READLINE_POINT" ]]; then
        echo "$READLINE_LINE"
    else
        READLINE_POINT=0x7fffffff
    fi
}

# CTRL-T - Paste the selected file path into the command line
if [[ ${BACO_CTRL_T_COMMAND-x} != "" ]]; then
    if [[ -n ${BACO_CTRL_T_COMMAND-} ]]; then
        echo "warning: BACO_CTRL_T_COMMAND is set to a custom command, but custom commands are not yet supported for CTRL-T" >&2
    fi
    bind -m emacs-standard -x '"\C-t": __baco_file_widget__'
    bind -m vi-command -x '"\C-t": __baco_file_widget__'
    bind -m vi-insert -x '"\C-t": __baco_file_widget__'
fi

# CTRL-R - Paste the selected command from history into the command line
if [[ ${BACO_CTRL_R_COMMAND-x} != "" ]]; then
    if [[ -n ${BACO_CTRL_R_COMMAND-} ]]; then
        echo "warning: BACO_CTRL_R_COMMAND is set to a custom command, but custom commands are not yet supported for CTRL-R" >&2
    fi
    bind -m emacs-standard -x '"\C-r": __baco_history__'
    bind -m vi-command -x '"\C-r": __baco_history__'
    bind -m vi-insert -x '"\C-r": __baco_history__'
fi
