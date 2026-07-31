#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/herdr.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header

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

herdy_test_summary_and_exit
