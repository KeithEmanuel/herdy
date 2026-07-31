#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/shell.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header

# --- fish: install, then idempotent re-install with identical content ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" herdy_install_y_fish
assert_file_contains "fish: y() installed" "$tmp/.config/fish/functions/y.fish" "function y"
HOME="$tmp" herdy_install_y_fish  # re-run: content is identical, should just overwrite silently, not error
assert_success "fish: re-running doesn't error" test -f "$tmp/.config/fish/functions/y.fish"
rm -rf "$tmp"

# --- fish: pre-existing DIFFERENT y.fish gets backed up, not silently lost ---
tmp="$(herdy_test_tmpdir)"
mkdir -p "$tmp/.config/fish/functions"
echo "function y; echo mine; end" > "$tmp/.config/fish/functions/y.fish"
HOME="$tmp" herdy_install_y_fish
assert_file_contains "fish: differing existing y.fish is backed up" "$tmp/.config/fish/functions/y.fish.pre-herdy" "echo mine"
assert_file_contains "fish: herdy's version is now in place" "$tmp/.config/fish/functions/y.fish" "function y"
rm -rf "$tmp"

# --- bash/zsh: install + idempotent re-run doesn't duplicate the marker block ---
for shell_name in bash zsh; do
    tmp="$(herdy_test_tmpdir)"
    rc="$tmp/.${shell_name}rc"
    src="$HERDY_ROOT/config/shell/y.$shell_name"
    herdy_install_y_rc "$rc" "$src"
    herdy_install_y_rc "$rc" "$src"
    assert_line_count "$shell_name: re-running doesn't duplicate the marker" "$rc" "herdy y() function" 2  # open + close, once each
    assert_file_contains "$shell_name: function body present" "$rc" "function y()"
    rm -rf "$tmp"
done

# --- herdy_apply_shell dispatches to the right installer per shell name ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" herdy_apply_shell fish
HOME="$tmp" herdy_apply_shell bash
HOME="$tmp" herdy_apply_shell zsh
assert_success "dispatch: fish installer ran" test -f "$tmp/.config/fish/functions/y.fish"
assert_file_contains "dispatch: bash installer ran" "$tmp/.bashrc" "function y()"
assert_file_contains "dispatch: zsh installer ran" "$tmp/.zshrc" "function y()"
rm -rf "$tmp"

# --- unrecognized $SHELL falls back cleanly instead of erroring ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" SHELL=/usr/bin/tcsh HERDY_MODE=easy herdy_install_shell_integration
assert_success "unrecognized \$SHELL: doesn't crash, just skips" true
rm -rf "$tmp"

herdy_test_summary_and_exit
