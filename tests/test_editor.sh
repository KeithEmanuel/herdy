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

# --- easy mode: micro, no prompt, no $EDITOR export or jq needed ---
tmp="$(herdy_test_tmpdir)"
unset MICRO_CONFIG_HOME XDG_CONFIG_HOME
out="$(
    set -e
    export HOME="$tmp" HERDY_MODE=easy
    herdy_choose() { echo "UNEXPECTED prompt" >&2; return 1; }
    herdy_export_editor_for_shells() { echo "UNEXPECTED editor export" >&2; return 1; }
    pkg_have() { [[ "$1" == "micro" ]]; }
    pkg_install() { echo "UNEXPECTED package install" >&2; return 1; }
    herdy_write_state() { printf '%s=%s\n' "$1" "$2"; }
    herdy_install_editor 2>&1
)"
assert_eq "easy mode: configures Micro and records it without prompting or exporting" "HERDY_LAST_EDITOR=micro" "$out"
micro_conf="$tmp/.config/micro/settings.json"
assert_file_contains "fresh Micro settings: softwrap enabled without jq" "$micro_conf" '"softwrap": true'
assert_file_contains "fresh Micro settings: wordwrap enabled without jq" "$micro_conf" '"wordwrap": true'
assert_file_contains "fresh Micro settings: keep Solarized default" "$micro_conf" '"colorscheme": "solarized-tc"'
cp "$micro_conf" "$tmp/initial.json"
HOME="$tmp" herdy_configure_editor micro
assert_success "Micro rerun: fresh settings unchanged" cmp -s "$tmp/initial.json" "$micro_conf"
printf '{"softwrap": false, "wordwrap": false}\n' > "$micro_conf"
cp "$micro_conf" "$tmp/edited.json"
HOME="$tmp" herdy_configure_editor micro
assert_success "Micro rerun: user edits preserved" cmp -s "$tmp/edited.json" "$micro_conf"
rm -rf "$tmp"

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

# --- Micro uses its own override before XDG, without touching other configs ---
tmp="$(herdy_test_tmpdir)"
custom="$tmp/custom config"
xdg="$tmp/xdg home"
mkdir -p "$custom" "$xdg/micro"
printf '{"softwrap": false, "wordwrap": false, "*.md": {"tabsize": 4}}\n' > "$tmp/custom.json"
cp "$tmp/custom.json" "$custom/settings.json"
printf '{"Ctrl-g": "ToggleHelp"}\n' > "$custom/bindings.json"
cp "$custom/bindings.json" "$tmp/bindings.json"
HOME="$tmp" MICRO_CONFIG_HOME="$custom" XDG_CONFIG_HOME="$xdg" herdy_configure_editor micro
assert_success "Micro override: existing settings preserved byte-for-byte" cmp -s "$tmp/custom.json" "$custom/settings.json"
assert_success "Micro override: separate bindings preserved" cmp -s "$tmp/bindings.json" "$custom/bindings.json"
assert_failure "Micro override: no settings at lower-priority XDG path" test -e "$xdg/micro/settings.json"
HOME="$tmp" MICRO_CONFIG_HOME="$tmp/new custom config" XDG_CONFIG_HOME="$xdg" herdy_configure_editor micro
assert_file_contains "Micro override: seeds its directory directly" "$tmp/new custom config/settings.json" '"wordwrap": true'
cp "$tmp/bindings.json" "$xdg/micro/bindings.json"
HOME="$tmp" MICRO_CONFIG_HOME= XDG_CONFIG_HOME="$xdg" herdy_configure_editor micro
assert_file_contains "Micro XDG path: seeds XDG_CONFIG_HOME/micro with an empty Micro override" "$xdg/micro/settings.json" '"softwrap": true'
assert_success "Micro XDG path: creating settings doesn't touch existing bindings" cmp -s "$tmp/bindings.json" "$xdg/micro/bindings.json"
assert_failure "Micro custom paths: never seed HOME fallback" test -e "$tmp/.config/micro/settings.json"
(
    cd "$tmp" || exit 1
    HOME="$tmp" MICRO_CONFIG_HOME=relative XDG_CONFIG_HOME="$xdg" herdy_configure_editor micro
    HOME="$tmp" XDG_CONFIG_HOME=relative-xdg herdy_configure_editor micro
)
assert_failure "Micro relative override: no configuration created in installer cwd" test -e "$tmp/relative"
assert_failure "Micro relative XDG path: no configuration created in installer cwd" test -e "$tmp/relative-xdg"
assert_failure "Micro relative paths: no configuration created in HOME fallback" test -e "$tmp/.config/micro/settings.json"
rm -rf "$tmp"

# --- Micro never follows settings links or replaces non-file entries ---
tmp="$(herdy_test_tmpdir)"
micro_dir="$tmp/.config/micro"
micro_conf="$micro_dir/settings.json"
mkdir -p "$micro_dir" "$tmp/linked-config"
ln -s "$tmp/missing.json" "$micro_conf"
HOME="$tmp" herdy_configure_editor micro
assert_eq "Micro: dangling settings symlink preserved" "$tmp/missing.json" "$(readlink "$micro_conf")"
assert_failure "Micro: dangling settings symlink target not created" test -e "$tmp/missing.json"
rm "$micro_conf"
printf '{"softwrap":false}\n' > "$tmp/user.json"
cp "$tmp/user.json" "$tmp/expected.json"
ln -s "$tmp/user.json" "$micro_conf"
HOME="$tmp" herdy_configure_editor micro
assert_eq "Micro: live settings symlink preserved" "$tmp/user.json" "$(readlink "$micro_conf")"
assert_success "Micro: live settings symlink target unchanged" cmp -s "$tmp/expected.json" "$tmp/user.json"
rm "$micro_conf"
mkdir "$micro_conf"
HOME="$tmp" herdy_configure_editor micro
assert_success "Micro: directory named settings.json preserved" test -d "$micro_conf"
ln -s "$tmp/linked-config" "$tmp/config-link"
HOME="$tmp" MICRO_CONFIG_HOME="$tmp/config-link/" herdy_configure_editor micro
assert_failure "Micro: no write through config directory symlink" test -e "$tmp/linked-config/settings.json"
# A blocked config path should not make the editor step fatal under set -e.
out="$(
    set -e
    HOME="$tmp" MICRO_CONFIG_HOME="$tmp/user.json" herdy_configure_editor micro 2>/dev/null
    echo CONTINUED
)"
assert_eq "Micro: unusable config directory is nonfatal" CONTINUED "$out"
assert_success "Micro: file blocking the config directory is unchanged" cmp -s "$tmp/expected.json" "$tmp/user.json"
rm -rf "$tmp"

# --- editor config: helix configures softwrap and solarized theme ---
tmp="$(herdy_test_tmpdir)"
HOME="$tmp" herdy_configure_editor "helix"
assert_file_contains "helix config: config.toml created" "$tmp/.config/helix/config.toml" "solarized_dark"
rm -rf "$tmp"

herdy_test_summary_and_exit
