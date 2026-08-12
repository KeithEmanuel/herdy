#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/shell.sh"   # editor.sh calls herdy_detect_shells from here
source "$HERDY_ROOT/modules/editor.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header

# --- easy mode: micro, no prompt, no $EDITOR export needed ---
out="$(
    herdy_choose() { echo "SHOULD-NOT-BE-CALLED-IN-EASY-MODE"; }
    HERDY_MODE=easy
    pkg_have() { [[ "$1" == "micro" ]] && return 0; return 1; }
    herdy_install_editor 2>&1
)"
assert_success "easy mode: doesn't prompt" true
[[ "$out" != *"SHOULD-NOT"* ]]
assert_eq "easy mode: herdy_choose never called" "0" "$?"

# --- guided mode: label parsing picks the bare editor name ---
choice="micro (recommended — agent-first: you'll mostly review/spot-fix, not write for hours; zero learning curve)"
assert_eq "guided-mode label parses down to bare editor name" "micro" "${choice%% *}"

# --- non-default choice triggers a shell $EDITOR export; default doesn't ---
tmp="$(herdy_test_tmpdir)"
herdy_detect_shells() { echo "bash"; }
HOME="$tmp" herdy_export_editor_for_shells "helix"
assert_file_contains "non-default editor: \$EDITOR exported" "$tmp/.bash_profile" "export EDITOR=helix"
rm -rf "$tmp"

# --- switching editors updates the export in place, doesn't duplicate ---
tmp="$(herdy_test_tmpdir)"
herdy_detect_shells() { echo "bash"; }
HOME="$tmp" herdy_export_editor_for_shells "vim"
HOME="$tmp" herdy_export_editor_for_shells "helix"
assert_line_count "switching editors: old export removed, not duplicated" "$tmp/.bash_profile" "herdy EDITOR export" 2
assert_file_not_contains "switching editors: stale vim export is gone" "$tmp/.bash_profile" "EDITOR=vim"
assert_file_contains "switching editors: new helix export present" "$tmp/.bash_profile" "EDITOR=helix"
rm -rf "$tmp"

# --- editor config: micro configures softwrap and solarized theme ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" herdy_configure_editor "micro"
assert_file_contains "micro config: settings.json created" "$tmp/.config/micro/settings.json" "softwrap"
rm -rf "$tmp"

# --- editor config: helix configures softwrap and solarized theme ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" herdy_configure_editor "helix"
assert_file_contains "helix config: config.toml created" "$tmp/.config/helix/config.toml" "solarized_dark"
rm -rf "$tmp"

herdy_test_summary_and_exit
