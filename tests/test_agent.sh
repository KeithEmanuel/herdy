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

# --- claude harness: correct target path, valid YAML frontmatter, real values rendered ---
tmp="$(herdy_test_tmpdir)"
mkdir -p "$tmp/.config/herdy"
printf "HERDY_LAST_ACCENT_NAME=orange\nHERDY_LAST_EDITOR=helix\n" > "$tmp/.config/herdy/state"
HOME="$tmp" HERDY_ROLE=server herdy_write_agent_skill claude
target="$tmp/.claude/skills/herdy-dev-env/SKILL.md"
assert_success "claude: SKILL.md written to the right path" test -f "$target"
assert_file_contains "claude: has YAML frontmatter opening" "$target" "---"
assert_file_contains "claude: has a name field" "$target" "name: herdy-dev-env"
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
target="$tmp/.claude/skills/herdy-dev-env/SKILL.md"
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
assert_eq "generic: no frontmatter — starts directly with the heading" "# This machine's dev environment (via herdy)" "$first_line"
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

# --- re-running backs up rather than silently discarding a prior version ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" HERDY_ROLE=desktop herdy_write_agent_skill claude
HOME="$tmp" HERDY_ROLE=desktop herdy_write_agent_skill claude
assert_success "re-run: backup file created" test -f "$tmp/.claude/skills/herdy-dev-env/SKILL.md.pre-herdy"
rm -rf "$tmp"

herdy_test_summary_and_exit
