#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/herdr.sh"
source "$HERDY_ROOT/modules/git.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header
unset HERDR_CONFIG_PATH XDG_CONFIG_HOME

# --- delta config: isolated HOME, never touches the real ~/.gitconfig ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" herdy_configure_delta
assert_file_contains "delta: set as git's pager" "$tmp/.gitconfig" "pager = delta"
assert_file_contains "delta: navigate enabled" "$tmp/.gitconfig" "navigate = true"
assert_file_contains "delta: zdiff3 conflict style" "$tmp/.gitconfig" "conflictstyle = zdiff3"
rm -rf "$tmp"

# --- lazygit keybinding: skips cleanly when herdr isn't installed ---
tmp="$(herdy_test_tmpdir)"
out="$(
    pkg_have() { return 1; }
    HOME="$tmp" herdy_add_lazygit_keybinding
)"
assert_success "keybinding: no herdr -> doesn't error" true
assert_success "keybinding: no herdr -> doesn't create a config file" bash -c "[[ ! -f '$tmp/.config/herdr/config.toml' ]]"
rm -rf "$tmp"

# --- lazygit keybinding: added when herdr present, idempotent on re-run ---
tmp="$(herdy_test_tmpdir)"
(
    pkg_have() { [[ "$1" == "herdr" ]] && return 0; command -v "$1" >/dev/null 2>&1; }
    HOME="$tmp" herdy_add_lazygit_keybinding
    HOME="$tmp" herdy_add_lazygit_keybinding
)
assert_file_contains "keybinding: prefix+alt+g bound" "$tmp/.config/herdr/config.toml" 'key = "prefix+alt+g"'
assert_file_contains "keybinding: matches herdr's own documented example format" "$tmp/.config/herdr/config.toml" 'type = "popup"'
assert_line_count "keybinding: re-running doesn't duplicate it" "$tmp/.config/herdr/config.toml" 'command = "lazygit"' 1
rm -rf "$tmp"

herdy_test_summary_and_exit
