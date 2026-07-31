#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/theme.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header

# --- accent lookup / rotation ---
assert_eq "accent hex lookup: violet" "#6c71c4" "$(herdy_accent_hex_for_name violet)"
assert_eq "accent hex lookup: orange" "#cb4b16" "$(herdy_accent_hex_for_name orange)"
assert_eq "accent hex lookup: unknown name returns empty" "" "$(herdy_accent_hex_for_name nonexistent || true)"

assert_eq "rotation avoids violet's hex" "orange" "$(herdy_next_accent_name_different_from '#6c71c4')"
assert_eq "rotation avoids orange's hex" "violet" "$(herdy_next_accent_name_different_from '#cb4b16')"
assert_eq "rotation never matches the avoided hex, whole list" "yes" "$(
    all_ok=yes
    for h in "${HERDY_ACCENT_HEXES[@]}"; do
        picked_name="$(herdy_next_accent_name_different_from "$h")"
        picked_hex="$(herdy_accent_hex_for_name "$picked_name")"
        [[ "$picked_hex" == "$h" ]] && all_ok=no
    done
    echo "$all_ok"
)"

# --- easy-mode label parsing (the "violet (Solarized default...)" -> "violet" trick) ---
choice="violet (Solarized default accent — good first pick)"
assert_eq "guided-mode label parses down to bare accent name" "violet" "${choice%% *}"

# --- state file ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" herdy_write_state HERDY_LAST_ACCENT_NAME violet
HOME="$tmp" herdy_write_state HERDY_LAST_ACCENT_HEX "#6c71c4"
HOME="$tmp" herdy_write_state HERDY_LAST_ACCENT_NAME orange  # should update in place, not duplicate
assert_line_count "state file: updating a key doesn't duplicate it" "$tmp/.config/herdy/state" "^HERDY_LAST_ACCENT_NAME=" 1
assert_file_contains "state file: update actually changed the value" "$tmp/.config/herdy/state" "HERDY_LAST_ACCENT_NAME=orange"
rm -rf "$tmp"

# --- kitty_graphics gap fix, all three branches ---
tmp="$(herdy_test_tmpdir)"

printf "onboarding = false\n" > "$tmp/case1.toml"
herdy_ensure_kitty_graphics "$tmp/case1.toml"
assert_file_contains "kitty_graphics: adds section when none exists" "$tmp/case1.toml" "kitty_graphics = true"

printf "[experimental]\nkitty_graphics = true\n" > "$tmp/case2.toml"
herdy_ensure_kitty_graphics "$tmp/case2.toml"
assert_line_count "kitty_graphics: doesn't duplicate an existing setting" "$tmp/case2.toml" "kitty_graphics" 1

printf "[experimental]\nallow_nested = true\n" > "$tmp/case3.toml"
herdy_ensure_kitty_graphics "$tmp/case3.toml"
assert_file_not_contains "kitty_graphics: doesn't inject into an existing [experimental] section it doesn't own" "$tmp/case3.toml" "kitty_graphics"
assert_file_contains "kitty_graphics: existing [experimental] content is untouched" "$tmp/case3.toml" "allow_nested = true"

rm -rf "$tmp"

herdy_test_summary_and_exit
