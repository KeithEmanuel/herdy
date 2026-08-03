#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/theme.sh"    # agent.sh reads herdy_state_file from here
source "$HERDY_ROOT/modules/editor.sh"   # and HERDY_DEFAULT_EDITOR from here
source "$HERDY_ROOT/modules/agent.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header

# --- multi-select dispatch: both harnesses at once (the actual feature request) ---
tmp="$(herdy_test_tmpdir)"
(
    HOME="$tmp"
    herdy_choose_multi() { printf "Claude Code — installs a Skill\nOther harness — plain markdown file for any tool\n"; }
    herdy_install_agent_skill
)
assert_success "multi-select: both selected -> claude Skill written" test -f "$tmp/.claude/skills/dev-env/SKILL.md"
assert_success "multi-select: both selected -> generic doc written" test -f "$tmp/.config/herdy/dev-env.md"
rm -rf "$tmp"

# --- multi-select dispatch: just one ---
tmp="$(herdy_test_tmpdir)"
(
    HOME="$tmp"
    herdy_choose_multi() { echo "Claude Code — installs a Skill"; }
    herdy_install_agent_skill
)
assert_success "multi-select: claude only -> Skill written" test -f "$tmp/.claude/skills/dev-env/SKILL.md"
assert_success "multi-select: claude only -> generic doc NOT written" bash -c "[[ ! -f '$tmp/.config/herdy/dev-env.md' ]]"
rm -rf "$tmp"

# --- multi-select dispatch: selecting nothing means skip, not an error ---
tmp="$(herdy_test_tmpdir)"
out="$(
    HOME="$tmp"
    herdy_choose_multi() { echo ""; }
    herdy_skip() { echo "SKIPPED:$1"; }
    herdy_install_agent_skill
)"
assert_contains "multi-select: nothing selected -> skip message, no error" "$out" "SKIPPED"
assert_success "multi-select: nothing selected -> no files written" bash -c "[[ ! -f '$tmp/.claude/skills/dev-env/SKILL.md' && ! -f '$tmp/.config/herdy/dev-env.md' ]]"
rm -rf "$tmp"

# --- claude harness: correct target path, valid YAML frontmatter, real values rendered ---
tmp="$(herdy_test_tmpdir)"
mkdir -p "$tmp/.config/herdy"
printf "HERDY_LAST_ACCENT_NAME=orange\nHERDY_LAST_EDITOR=helix\n" > "$tmp/.config/herdy/state"
HOME="$tmp" HERDY_ROLE=server herdy_write_agent_skill claude
target="$tmp/.claude/skills/dev-env/SKILL.md"
assert_success "claude: SKILL.md written to the right path" test -f "$target"
assert_file_contains "claude: has YAML frontmatter opening" "$target" "---"
assert_file_contains "claude: has a name field" "$target" "name: dev-env"
assert_file_contains "claude: has a description field" "$target" "description:"
assert_file_contains "claude: reflects the actual chosen accent" "$target" "orange"
assert_file_contains "claude: reflects the actual chosen editor" "$target" "helix"
assert_file_contains "claude: reflects the actual role" "$target" "headless server"
assert_file_contains "claude: documents the live socket API" "$target" 'HERDR_SOCKET_PATH'
assert_file_contains "claude: gives a real, verified example command" "$target" '"type":"pong"'
rm -rf "$tmp"

# --- claude harness: frontmatter renders as valid multi-line YAML, not mangled by sed ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" HERDY_ROLE=desktop herdy_write_agent_skill claude
target="$tmp/.claude/skills/dev-env/SKILL.md"
first_line="$(head -1 "$target")"
assert_eq "claude: frontmatter starts on line 1 (not mangled/misplaced)" "---" "$first_line"
frontmatter_lines="$(sed -n '1,/^---$/p' "$target" | sed '1d;$d' | wc -l)"
if [[ "$frontmatter_lines" -ge 2 ]]; then
    echo "  ok - claude: frontmatter block has multiple real lines (name + description), not squashed onto one"
    HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
else
    echo "  FAIL - claude: frontmatter block only has $frontmatter_lines line(s) — likely mangled"
    HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
fi
rm -rf "$tmp"

# --- generic harness: different path, no frontmatter ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" HERDY_ROLE=desktop herdy_write_agent_skill generic
target="$tmp/.config/herdy/dev-env.md"
assert_success "generic: written to the right path" test -f "$target"
first_line="$(head -1 "$target")"
assert_eq "generic: no frontmatter — starts directly with the heading" "# This machine's dev environment" "$first_line"
rm -rf "$tmp"

# --- default editor (micro) gets the agent-first explanation; non-default doesn't ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" HERDY_ROLE=desktop herdy_write_agent_skill generic  # no state file -> falls back to HERDY_DEFAULT_EDITOR
assert_file_contains "default editor: gets the agent-first rationale" "$tmp/.config/herdy/dev-env.md" "agent does most of the actual editing"
rm -rf "$tmp"

tmp="$(herdy_test_tmpdir)"
mkdir -p "$tmp/.config/herdy"
echo "HERDY_LAST_EDITOR=neovim" > "$tmp/.config/herdy/state"
HOME="$tmp" HERDY_ROLE=desktop herdy_write_agent_skill generic
assert_file_not_contains "non-default editor: no agent-first rationale tacked on" "$tmp/.config/herdy/dev-env.md" "agent does most of the actual editing"
rm -rf "$tmp"

# --- machine info: real values actually appear in the rendered doc ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" HERDY_ROLE=desktop herdy_write_agent_skill generic
target="$tmp/.config/herdy/dev-env.md"
real_hostname="$(hostname)"
assert_file_contains "machine info: real hostname rendered" "$target" "$real_hostname"
assert_file_contains "machine info: has an OS field" "$target" "OS:"
assert_file_contains "machine info: has a machine-type/chassis field" "$target" "Machine type:"
assert_file_contains "machine info: has a desktop-environment field" "$target" "Desktop environment:"
assert_file_contains "machine info: has a display-server field" "$target" "Display server:"
rm -rf "$tmp"

# --- machine info: fails gracefully when hostnamectl is unavailable (containers) ---
out="$(
    hostnamectl() { return 1; }
    herdy_detect_machine_info
    echo "$HERDY_AGENT_CHASSIS"
)"
assert_contains "machine info: hostnamectl failure -> graceful fallback, not empty/error" "$out" "unknown"

# --- machine info: headless (no XDG vars) renders sensible defaults, not blank/broken ---
out="$(
    unset XDG_CURRENT_DESKTOP XDG_SESSION_TYPE
    herdy_detect_machine_info
    echo "DESKTOP_ENV=$HERDY_AGENT_DESKTOP_ENV DISPLAY_SERVER=$HERDY_AGENT_DISPLAY_SERVER"
)"
assert_contains "machine info: no desktop env -> explicit 'none (headless...)', not blank" "$out" "none (headless"
assert_contains "machine info: no display server -> 'unknown', not blank" "$out" "DISPLAY_SERVER=unknown"

# --- machine info: a real (non-empty) value passes through untouched, not overridden by fallback ---
out="$(XDG_SESSION_TYPE=tty herdy_detect_machine_info; echo "$HERDY_AGENT_DISPLAY_SERVER")"
assert_eq "machine info: real tty value passes through unmodified" "tty" "$out"

# --- re-running backs up rather than silently discarding a prior version ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" HERDY_ROLE=desktop herdy_write_agent_skill claude
HOME="$tmp" HERDY_ROLE=desktop herdy_write_agent_skill claude
assert_success "re-run: backup file created" test -f "$tmp/.claude/skills/dev-env/SKILL.md.pre-herdy"
rm -rf "$tmp"

herdy_test_summary_and_exit
