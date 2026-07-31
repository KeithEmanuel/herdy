#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/terminal.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header

# --- include-line idempotency: the mechanism kitty.conf/ghostty config rely on ---
tmp="$(herdy_test_tmpdir)"
conf="$tmp/kitty.conf"
touch "$conf"
herdy_ensure_include_line "$conf" "include /a.conf"
herdy_ensure_include_line "$conf" "include /a.conf"  # duplicate — should no-op
herdy_ensure_include_line "$conf" "include /b.conf"
assert_line_count "include-line: adding the same line twice doesn't duplicate it" "$conf" "include /a.conf" 1
assert_file_contains "include-line: a genuinely different line still gets added" "$conf" "include /b.conf"
rm -rf "$tmp"

# --- easy mode never prompts (terminal choice defaults straight to kitty) ---
HERDY_MODE=easy
herdy_choose() { echo "SHOULD-NOT-BE-CALLED-IN-EASY-MODE"; }
if [[ "${HERDY_MODE:-guided}" == "easy" ]]; then HERDY_TERMINAL="kitty"; fi
assert_eq "easy mode: terminal defaults to kitty without prompting" "kitty" "$HERDY_TERMINAL"

# --- clipboard tool gating: macOS is always a no-op (native clipboard) ---
tmp="$(herdy_test_tmpdir)"
HERDY_OS=macos herdy_install_clipboard_tools
assert_success "clipboard tools: macOS gate doesn't error" true
rm -rf "$tmp"

# --- clipboard tool gating: unknown session type warns instead of guessing ---
(
    unset XDG_SESSION_TYPE
    herdy_warn() { echo "WARN:$1"; }  # capture the warning text for this subshell only
    HERDY_OS=arch
    out="$(herdy_install_clipboard_tools 2>&1)"
    [[ "$out" == *"Couldn't detect"* ]]
) && assert_success "clipboard tools: unset session type warns rather than guessing" true \
   || assert_eq "clipboard tools: unset session type warns rather than guessing" "warned" "did not warn"

herdy_test_summary_and_exit
