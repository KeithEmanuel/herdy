#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/herdr.sh"
source "$HERDY_ROOT/modules/git.sh"
source "$HERDY_ROOT/modules/theme.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header
unset HERDR_CONFIG_PATH XDG_CONFIG_HOME

# --- already installed: no-op, doesn't try to reinstall ---
out="$(
    pkg_have() { [[ "$1" == "herdr" ]] && return 0; return 1; }
    herdr() { echo "herdr --help output stub"; }
    herdy_install_herdr 2>&1
)"
assert_success "herdr: already-installed case doesn't error" true
[[ "$out" != *"Installing herdr"* ]]
assert_eq "herdr: already-installed case doesn't try to reinstall" "0" "$?"

# --- Arch: no AUR helper present -> warns and fails safely, doesn't crash ---
(
    pkg_have() { return 1; }  # neither herdr, paru, nor yay present
    HERDY_OS=arch herdy_install_herdr
)
assert_eq "herdr/arch: no AUR helper -> fails safely (non-zero, no crash)" "1" "$?"

# --- Arch: AUR helper present -> actually invokes it correctly ---
out="$(
    pkg_have() { [[ "$1" == "paru" ]] && return 0; return 1; }
    paru() { echo "paru called with: $*"; }
    HERDY_OS=arch herdy_install_herdr 2>&1
)"
assert_contains "herdr/arch: invokes paru with herdr-bin" "$out" "herdr-bin"

# --- Fedora/macOS: no known path -> fails safely with guidance, doesn't crash ---
(
    pkg_have() { return 1; }
    HERDY_OS=fedora herdy_install_herdr
)
assert_eq "herdr/fedora: no known repo -> fails safely" "1" "$?"

(
    pkg_have() { return 1; }
    brew() { return 1; }  # simulates: no such formula
    HERDY_OS=macos herdy_install_herdr
)
assert_eq "herdr/macos: no known formula -> fails safely" "1" "$?"

# --- First-run order and rerun with the other config writers ---
assert_success "installer seeds prefix before lazygit or theme can create config" awk '
    /^herdy_seed_herdr_prefix$/ { seed = NR }
    /^herdy_install_git_tools$/ { git = NR }
    /^herdy_install_theme$/ { theme = NR }
    END { exit !(seed && seed < git && seed < theme) }
' "$HERDY_ROOT/install.sh"
pkg_have() { [[ "$1" == herdr ]]; }
herdr() { [[ "$*" == 'config check' ]]; }  # never run a real herdr here
HERDY_MODE=easy
apply_herdr_config() {
    herdy_seed_herdr_prefix
    herdy_add_lazygit_keybinding
    herdy_install_theme
}
tmp="$(herdy_test_tmpdir)"
path="$tmp/.config/herdr/config.toml"
HOME="$tmp" apply_herdr_config
assert_eq "herdr: prefix seeded before lazygit and theme" $'[keys]\nprefix = "ctrl+space"' "$(head -n 2 "$path")"
assert_file_contains "herdr: lazygit binding coexists with prefix" "$path" '[[keys.command]]'
assert_file_contains "herdr: theme coexists with prefix" "$path" '[theme.custom]'
cp "$path" "$tmp/initial.toml"
HOME="$tmp" apply_herdr_config
assert_success "herdr: installed config is unchanged on rerun" cmp -s "$tmp/initial.toml" "$path"
rm -rf "$tmp"

# --- Existing config is never seeded, even with an explicit default path ---
tmp="$(herdy_test_tmpdir)"
path="$tmp/.config/herdr/config.toml"
mkdir -p "${path%/*}"
for body in $'[keys]\nprefix = "ctrl+a"' '# no key overrides' ''; do
    printf '%s' "$body" > "$tmp/existing.toml"
    cp "$tmp/existing.toml" "$path"
    HOME="$tmp" HERDR_CONFIG_PATH="$path" herdy_seed_herdr_prefix
    assert_success "herdr: leaves existing config byte-for-byte ($body)" cmp -s "$tmp/existing.toml" "$path"
done
rm "$path"
HOME="$tmp" HERDR_CONFIG_PATH="$path" XDG_CONFIG_HOME="$tmp/custom" herdy_seed_herdr_prefix
assert_file_contains "herdr: an explicit repo-standard HERDR_CONFIG_PATH wins over XDG" "$path" 'prefix = "ctrl+space"'
rm -rf "$tmp"

# --- Custom locations are skipped by every Herdy config writer ---
tmp="$(herdy_test_tmpdir)"
printf '# custom config\n' > "$tmp/custom.toml"
cp "$tmp/custom.toml" "$tmp/expected.toml"
HOME="$tmp" HERDR_CONFIG_PATH="$tmp/custom.toml" apply_herdr_config
HOME="$tmp" HERDR_CONFIG_PATH= apply_herdr_config
HOME="$tmp" XDG_CONFIG_HOME="$tmp/custom-xdg" apply_herdr_config
HOME="$tmp" XDG_CONFIG_HOME= apply_herdr_config
assert_success "herdr: custom config unchanged" cmp -s "$tmp/expected.toml" "$tmp/custom.toml"
assert_failure "herdr: overrides do not create a config at the standard path" test -e "$tmp/.config"
assert_failure "herdr: unrecognized XDG path is not provisioned" test -e "$tmp/custom-xdg"
rm -rf "$tmp"

# --- No writes via a symlink or directory at the config path ---
tmp="$(herdy_test_tmpdir)"
path="$tmp/.config/herdr/config.toml"
mkdir -p "${path%/*}" "$tmp/linked-herdr"
ln -s "$tmp/missing.toml" "$path"
HOME="$tmp" apply_herdr_config
assert_eq "herdr: dangling config symlink remains" "$tmp/missing.toml" "$(readlink "$path")"
assert_failure "herdr: no target created for dangling config symlink" test -e "$tmp/missing.toml"
printf '# linked config\n' > "$tmp/missing.toml"
cp "$tmp/missing.toml" "$tmp/expected.toml"
HOME="$tmp" apply_herdr_config
assert_success "herdr: live config symlink target stays unchanged" cmp -s "$tmp/expected.toml" "$tmp/missing.toml"
rm "$path"
mkdir "$path"
HOME="$tmp" apply_herdr_config
assert_success "herdr: directory in place of config file remains" test -d "$path"
rmdir "$path" "${path%/*}"
ln -s "$tmp/linked-herdr" "${path%/*}"
HOME="$tmp" apply_herdr_config
assert_failure "herdr: no config created through a linked herdr directory" test -e "$tmp/linked-herdr/config.toml"
rm -rf "$tmp"

herdy_test_summary_and_exit
