#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/yazi.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header

# --- fd/fdfind symlink workaround (the Debian-specific quirk) ---
# Mocks pkg_have/pkg_install/command rather than fighting PATH isolation
# against tools this test machine already has installed for real (this
# bit the first version of this test during development: `fd` genuinely
# exists on the dev machine, so naive PATH tricks still found it).
out="$(
    pkg_have() { [[ "$1" == "fdfind" ]] && return 0; return 1; }
    pkg_install() { :; }
    command() { [[ "$1" == "-v" && "$2" == "fdfind" ]] && { echo "/usr/bin/fdfind"; return 0; }; builtin command "$@"; }
    tmp="$(herdy_test_tmpdir)"
    HOME="$tmp" herdy_install_fd "fd-find"
    ls -la "$tmp/.local/bin/fd" 2>&1
    rm -rf "$tmp"
)"
assert_contains "fd: symlinked to ~/.local/bin/fd when only fdfind exists" "$out" "fd -> /usr/bin/fdfind"

# --- fd: no-op when fd already exists directly (Arch/Fedora case, no quirk) ---
out="$(
    pkg_have() { [[ "$1" == "fd" ]] && return 0; return 1; }
    pkg_install() { echo "PKG_INSTALL SHOULD NOT HAVE RUN: $*" >&2; }
    herdy_install_fd "fd" 2>&1
)"
assert_eq "fd: already-present case doesn't try to install anything" "" "$out"

# --- yazi dep installer: only installs what's actually missing ---
out="$(
    pkg_have() {
        case "$1" in
            chafa) return 0 ;;   # already present
            *) return 1 ;;       # everything else missing
        esac
    }
    pkg_install() { echo "INSTALL: $*"; }
    herdy_install_fd() { :; }  # tested separately above
    HERDY_OS=arch herdy_install_yazi_deps 2>&1
)"
assert_contains "yazi deps: skips chafa (already present)" "$out" "INSTALL:"
if [[ "$out" == *"chafa"*"INSTALL"* ]] || [[ "$out" == *"INSTALL:"*"chafa"* ]]; then
    echo "  FAIL - yazi deps: doesn't redundantly install chafa"
    HERDY_TEST_FAIL=$((HERDY_TEST_FAIL + 1))
else
    echo "  ok - yazi deps: doesn't redundantly install chafa"
    HERDY_TEST_PASS=$((HERDY_TEST_PASS + 1))
fi
assert_contains "yazi deps: installs jq (a real gap this session found)" "$out" "jq"
assert_contains "yazi deps: installs ripgrep (a real gap this session found)" "$out" "ripgrep"
assert_contains "yazi deps: installs fzf (a real gap this session found)" "$out" "fzf"
assert_contains "yazi deps: installs glow (markdown preview)" "$out" "glow"
assert_contains "yazi deps: installs miller (csv preview)" "$out" "miller"

# --- yazi.toml install: backs up an existing, different file rather than silently losing it ---
tmp="$(herdy_test_tmpdir)"
mkdir -p "$tmp/.config/yazi"
echo "# my custom config" > "$tmp/.config/yazi/yazi.toml"
ya() { printf '%s\n' "$*" >> "$tmp/ya.calls"; }
HOME="$tmp" herdy_configure_yazi
assert_file_contains "yazi.toml: pre-existing config backed up" "$tmp/.config/yazi/yazi.toml.pre-herdy" "my custom config"
assert_file_contains "yazi.toml: herdy's version now in place" "$tmp/.config/yazi/yazi.toml" "image previews"
assert_file_contains "yazi.toml: piper renders markdown in preview pane" "$tmp/.config/yazi/yazi.toml" 'piper -- CLICOLOR_FORCE=1 glow'
assert_file_contains "yazi.toml: glow fullscreen opener present" "$tmp/.config/yazi/yazi.toml" "glow -p"
assert_file_contains "yazi.toml: piper renders csv in preview pane" "$tmp/.config/yazi/yazi.toml" 'piper -- mlr --icsv'
assert_file_contains "yazi.toml: miller fullscreen opener present" "$tmp/.config/yazi/yazi.toml" 'mlr --icsv --opprint -C'
assert_file_contains "yazi.toml: miller opener chops long lines instead of wrapping" "$tmp/.config/yazi/yazi.toml" "less -SR"
assert_file_contains "keymap.toml: e edit keybinding present" "$tmp/.config/yazi/keymap.toml" "Edit hovered file in \$EDITOR"
assert_file_contains "keymap.toml: binding uses current mgr section" "$tmp/.config/yazi/keymap.toml" "[mgr]"
assert_file_contains "keymap.toml: e passes hovered path using current yazi syntax" "$tmp/.config/yazi/keymap.toml" "%h"
assert_file_contains "package.toml: Piper dependency installed by default" "$tmp/.config/yazi/package.toml" "yazi-rs/plugins:piper"
assert_file_contains "yazi packages: installer deploys Piper" "$tmp/ya.calls" "pkg install"
rm -rf "$tmp"

herdy_test_summary_and_exit
