# baco

An interactive command-line filtering and selection tool written in pure Bash.

## Features

- **Real-time streaming filtering**: Filters input on the fly as stdin is read, allowing interactive selection before the input stream finishes.
  ![feature-realtime](pictures/feature-realtime.gif)
- **Built-in and custom filtering**: Uses Bash's built-in `extglob` (with smartcase) for filtering by default, and can be customized to use other default filters.
  ![feature-default-filter](pictures/feature-default-filter.gif)
- **Selection fill and replacement**: Fills or replaces the current input box with the highlighted candidate as you navigate; supports Bash pattern expressions or custom commands to control how replacement works.
  ![feature-replace.gif](pictures/feature-replace.gif)
- **Single and multi-selection**: Supports confirming a single item or toggling multi-selection / select-all via keybindings.
  ![feature-multi.gif](pictures/feature-multi.gif)
- **Tail mode**: Continuously follows new lines appended to stdin, making it useful for live logs.
  ![feature-tail.gif](pictures/feature-tail.gif)
- **In-place command execution**: Prompts for and runs a command against the selected item(s) without leaving the interface.
  ![feature-execute.gif](pictures/feature-execute.gif)
- **Bash keybindings integration**: Provides `fzf`-like `Ctrl+T` (file selection) and `Ctrl+R` (command history search, including multi-line history).
  ![feature-keybind.gif](pictures/feature-keybind.gif)
- **Inline display**: Supports both a full-screen interface and an inline interface occupying a portion of the terminal window.
  ![feature-inline.gif](pictures/feature-inline.gif)

## Requirements

### baco core

- Bash 4.3+
- stty
- A terminal environment with `/dev/tty`

### Bash keybindings integration

- All requirements of `baco` core
- `coreutils`

### Build

- All requirements of `baco` core
- `coreutils`

## Installation

### Option 1: Use the pre-packaged standalone script

The repository already includes a bundled standalone executable script at [`release/baco`](./release/baco), which has no dependencies on other source files. Copy it to any directory in your `PATH` and make sure it is executable:

```bash
cp release/baco ~/bin/baco
chmod +x ~/bin/baco
```

### Option 2: Rebuild from source

If you modify any source files under `src/`, run [`build.sh`](./build.sh) from the repository root to regenerate [`release/baco`](./release/baco):

```bash
./build.sh
```

### Enable Bash keybindings (`Ctrl+T` / `Ctrl+R`)

Make sure `baco` is in your `PATH`, then source [`scripts/key-bindings.bash`](./scripts/key-bindings.bash) in your `~/.bashrc`:

```bash
source /path/to/baco/scripts/key-bindings.bash
```

## Basic Usage

```bash
<input_stream> | baco [OPTIONS] [--] [CUSTOM_FILTER...]
```

Examples:

```bash
# Filter and select files in the current directory using at most 15 lines
ls -la | baco --height 15

# Start with an initial query and display the list bottom-to-top
git branch | baco --reverse -q feat

# Start in tail mode to follow live logs
tail -f app.log | baco -t

# Start in lazy mode to some risky operations
tail -f app.log | baco -q cat -l -- eval

# Use an external filter command (the current query is appended as the last argument)
find . -type f | baco -- grep -i

# When the filter itself can both generate and filter data, run it dynamically
baco -q '*' -- find . -type f -name

# Simple file explorer
function __baco_explorer_filter__() {
    local path="${1%/*}" pat="${1##*/}" root_path="${1:+/}"
    ls -Ap --color=always -- "${path:-$root_path}" | utils::filter "$pat"
}
export -f __baco_explorer_filter__
function baco-explorer() {
    baco "$@" -q "${PWD%/}/" -r '%%*([^/])' -- __baco_explorer_filter__
}
vim "$( baco-explorer )"
```

## Command-line Options

| Option                          | Description                                                                                                                                                                         |
| ------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `-q, --query STRING`            | Initial query string                                                                                                                                                                |
| `-r, --replace-pattern PATTERN` | Use a Bash pattern expression to decide how a picked line replaces the current query (defaults to `%%*`, replacing the entire query; supports `//`, `/`, `##`, `#`, `%%`, `%`)      |
| `-R, --replace-command COMMAND` | Use a custom command or function to generate the replacement text; receives the original query and the picked line as arguments, and must write the result to `BACO_REPLACE_RESULT` |
| `--reverse`                     | Display the list from bottom to top (input box at the bottom)                                                                                                                       |
| `--height N`                    | Draw the interface inline using at most `N` lines; `0` means full screen (default `0`)                                                                                              |
| `-t, --tail`                    | Start in tail mode to continuously follow new lines appended to stdin                                                                                                               |
| `-l, --lazy`                    | Start in lazy mode to run filter manually                                                                                                                                           |
| `-h, --help`                    | Show help message and exit                                                                                                                                                          |

## Keybindings

### List Navigation and Mode Switching

| Key                    | Action                                                                                                                                                           |
| ---------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Enter`                | Confirm and print the selected result (prints the current input box without a trailing newline in single-select mode, or one line per item in multi-select mode) |
| `Tab`, `Ctrl+Y`        | Accept the current replaced text as the new query and refresh the list                                                                                           |
| `Esc`, `Ctrl+G`        | If a line is currently picked, unpick it and restore the original query; otherwise abort and exit (exit code `130`)                                              |
| `Ctrl+N`, `↓`, `Alt+j` | Move the cursor down one line                                                                                                                                    |
| `Ctrl+P`, `↑`, `Alt+k` | Move the cursor up one line                                                                                                                                      |
| `Ctrl+V`, `PageDown`   | Move down one page                                                                                                                                               |
| `Alt+v`, `PageUp`      | Move up one page                                                                                                                                                 |
| `Ctrl+X`               | Toggle multi-selection on the picked line; when no line is picked, toggle select-all / unselect-all                                                              |
| `Alt+n`                | Move to next selected item.                                                                                                                                      |
| `Alt+p`                | Move to previous selected item.                                                                                                                                  |
| `Ctrl+T`               | Toggle tail mode                                                                                                                                                 |
| `Alt+x`                | Prompt for and execute an external command (passes picked lines via stdin in multi-select mode, or as the last argument in single-select mode)                   |

### Line Editing

| Key                   | Action                                 |
| --------------------- | -------------------------------------- |
| `Ctrl+B`, `←`         | Move cursor left                       |
| `Ctrl+F`, `→`         | Move cursor right                      |
| `Ctrl+A`, `Home`      | Move to the beginning of the line      |
| `Ctrl+E`, `End`       | Move to the end of the line            |
| `Alt+b`               | Move backward one word                 |
| `Alt+f`               | Move forward one word                  |
| `Backspace`, `Ctrl+H` | Delete the character before the cursor |
| `Ctrl+D`, `Delete`    | Delete the character at the cursor     |
| `Ctrl+W`              | Delete the word before the cursor      |
| `Alt+d`               | Delete the word after the cursor       |
| `Ctrl+U`              | Delete to the beginning of the line    |
| `Ctrl+K`              | Delete to the end of the line          |

## Environment Variables

Default options, UI appearance, and keybindings can be overridden via environment variables:

### Defaults and Appearance

- `BACO_DEFAULT_QUERY`: Default initial query
- `BACO_DEFAULT_HEIGHT`: Default interface height (default `0`)
- `BACO_DEFAULT_REVERSE`: Enable `--reverse` by default when non-empty
- `BACO_DEFAULT_IS_TAIL_MODE`: Enable tail mode by default when set to `1`
- `BACO_DEFAULT_IS_LAZY_MODE`: Enable lazy mode by default when set to `1`
- `BACO_DEFAULT_REPLACE_PATTERN`: Default replacement pattern (default `%%*`)
- `BACO_DEFAULT_REPLACE_COMMAND`: Default replacement command (takes precedence over replacement pattern when set)
- `BACO_DEFAULT_FILTER`: Default filter command array
- `BACO_DEFAULT_PS2`: Input prompt string (default `> `)
- `BACO_DEFAULT_PICKING_SIGN`: Marker for the currently highlighted line (default `*`)
- `BACO_DEFAULT_PICKED_SIGN`: Marker for multi-selected lines (default `+`)
- `BACO_DEFAULT_PICKING_STYLE`: ANSI style for the currently highlighted line (default reverse video)
- `BACO_DEFAULT_BANNER`: Status banner format string (default `  (%s/%s) %s`)

### Keybinding Customization

All interactive keybindings can be overridden via `BACO_KEYMAP_*` environment variables (using Bash `extglob` patterns). Available variables:

- `BACO_KEYMAP_CONFIRM`, `BACO_KEYMAP_ACCEPT`, `BACO_KEYMAP_ABORT`, `BACO_KEYMAP_EXECUTE`
- `BACO_KEYMAP_BELOW`, `BACO_KEYMAP_ABOVE`, `BACO_KEYMAP_PAGE_DOWN`, `BACO_KEYMAP_PAGE_UP`
- `BACO_KEYMAP_MULTI_TOGGLE`, `BACO_KEYMAP_TAIL_MODE`
- Line editing: `BACO_KEYMAP_INPUT`, `BACO_KEYMAP_BACK`, `BACO_KEYMAP_FORWARD`, `BACO_KEYMAP_HOME`, `BACO_KEYMAP_END`, `BACO_KEYMAP_BACK_WORD`, `BACO_KEYMAP_FORWARD_WORD`, `BACO_KEYMAP_BACKSPACE`, `BACO_KEYMAP_DELETE`, `BACO_KEYMAP_DEL_WORD`, `BACO_KEYMAP_KILL_WORD`, `BACO_KEYMAP_DEL_LINE`, `BACO_KEYMAP_KILL_LINE`

Setting `BACO_CTRL_T_COMMAND=""` or `BACO_CTRL_R_COMMAND=""` to an empty string before sourcing [`scripts/key-bindings.bash`](./scripts/key-bindings.bash) disables the corresponding shell keybinding.
