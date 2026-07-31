#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/shell.sh"    # display.sh calls herdy_detect_shells from here
source "$HERDY_ROOT/modules/display.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header

# --- gating: macOS is always a no-op regardless of role ---
out="$(HERDY_OS=macos HERDY_ROLE=server herdy_install_virtual_display 2>&1)"
assert_eq "gate: macOS + server role -> no-op" "" "$out"

# --- gating: desktop role on Linux is a no-op ---
out="$(HERDY_OS=arch HERDY_ROLE=desktop herdy_install_virtual_display 2>&1)"
assert_eq "gate: desktop role -> no-op" "" "$out"

# --- shell DISPLAY export: fish ---
# Deliberately mocks `fish` rather than calling the real binary: fish
# universal variables are a single global store shared across every fish
# process for this user (~/.config/fish/fish_variables), not
# process-isolated like an env var — exercising the real one here would
# mean poking at the developer's actual live shell state and racing
# against whatever real fish sessions are open. Verify the *command*
# herdy builds instead.
(
    fish() { echo "fish $*"; }
    herdy_detect_shells() { echo "fish"; }
    herdy_export_display_for_shells
) > /tmp/herdy-test-fish-cmd.$$ 2>&1
assert_file_contains "fish: invoked with the right universal-variable set command" \
    /tmp/herdy-test-fish-cmd.$$ "set -Ux DISPLAY $HERDY_XVFB_DISPLAY"
rm -f /tmp/herdy-test-fish-cmd.$$

# --- shell DISPLAY export: bash/zsh, plus idempotency ---
tmp="$(herdy_test_tmpdir)"
herdy_detect_shells() { printf "bash\nzsh\n"; }
HOME="$tmp" herdy_export_display_for_shells
assert_file_contains "bash: DISPLAY exported in .bash_profile" "$tmp/.bash_profile" "export DISPLAY=$HERDY_XVFB_DISPLAY"
assert_file_contains "zsh: DISPLAY exported in .zprofile" "$tmp/.zprofile" "export DISPLAY=$HERDY_XVFB_DISPLAY"
HOME="$tmp" herdy_export_display_for_shells  # re-run
assert_line_count "bash: re-running doesn't duplicate the export" "$tmp/.bash_profile" "herdy DISPLAY export" 2
rm -rf "$tmp"

# --- check function: correctly distinguishes "can't connect" from "connects, empty clipboard" ---
# helpers.sh's herdy_ok/herdy_warn are silent no-ops (by design, so other
# tests stay quiet) — shadow them locally here since these two tests need
# to inspect the actual message text, not just whether something ran.
broken_out="$(
    herdy_warn() { echo "WARN:$1"; }
    herdy_ok()   { echo "OK:$1"; }
    systemctl() { return 1; }
    loginctl() { echo "no"; }
    xclip() { echo "Error: Can't open display: (null)" >&2; return 1; }
    herdy_check_virtual_display
)"
assert_contains "check: detects a genuinely broken display" "$broken_out" "cannot connect"

working_out="$(
    herdy_warn() { echo "WARN:$1"; }
    herdy_ok()   { echo "OK:$1"; }
    systemctl() { return 0; }
    loginctl() { echo "yes"; }
    xclip() { echo "Error: target TARGETS not available" >&2; return 1; }
    herdy_check_virtual_display
)"
assert_contains "check: 'target TARGETS not available' correctly counted as success" "$working_out" "connects to DISPLAY"
if [[ "$working_out" != *"cannot connect"* ]]; then
    echo "  ok - check: success case has no 'cannot connect' warning"
    HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
else
    echo "  FAIL - check: success case has no 'cannot connect' warning"
    HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
fi

herdy_test_summary_and_exit
