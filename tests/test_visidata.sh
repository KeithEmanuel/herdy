#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/visidata.sh"
set +e

# Exercise the real package helper with no real package manager or sudo.
# A command called vd on PATH is not sufficient to skip the install.
command_ready=no
install_status=0
provides_command=yes
pkg_have() { [[ "$1" == vd || ( "$1" == visidata && "$command_ready" == yes ) ]]; }
herdy_choose() { printf '%s\n' 'Install VisiData'; }
herdy_warn() { printf 'WARN: %s\n' "$1"; }
fake_manager() {
    printf 'PKG: %s\n' "$*"
    if [[ "$*" != 'apt-get update -qq' && "$install_status" == 0 ]]; then
        command_ready="$provides_command"
    fi
    return "$install_status"
}
sudo() { fake_manager "$@"; }
brew() { fake_manager brew "$@"; }

for platform in arch debian fedora macos; do
    case "$platform" in
        arch)   manager=pacman; expected='PKG: pacman -S --needed --noconfirm visidata' ;;
        debian) manager=apt; expected=$'PKG: apt-get update -qq\nPKG: apt-get install -y visidata' ;;
        fedora) manager=dnf; expected='PKG: dnf install -y visidata' ;;
        macos)  manager=brew; expected='PKG: brew install visidata' ;;
    esac
    out="$(
        set -e
        HERDY_OS="$platform" HERDY_PKG_MANAGER="$manager" HERDY_MODE=guided
        herdy_install_visidata
        herdy_install_visidata # now on PATH, so no second attempt
    )"
    assert_eq "$platform: installs only visidata despite vd on PATH, then skips rerun" "$expected" "$out"
done

out="$(
    set -e
    HERDY_MODE=easy
    herdy_choose() { echo 'UNEXPECTED prompt' >&2; return 1; }
    pkg_install() { echo 'UNEXPECTED install' >&2; return 1; }
    herdy_install_visidata
    echo CONTINUED
)"
assert_eq "Easy: no VisiData prompt or install" CONTINUED "$out"

for selection in Skip cancel; do
    out="$(
        set -e
        HERDY_MODE=guided
        herdy_choose() {
            [[ "$selection" != cancel ]] || return 130
            printf '%s\n' "$selection"
        }
        pkg_install() { echo 'UNEXPECTED install'; return 1; }
        herdy_install_visidata
        echo CONTINUED
    )"
    assert_eq "Guided ($selection): continues without installing VisiData" CONTINUED "$out"
done

for result in unavailable missing-command; do
    out="$(
        set -e
        HERDY_OS=fedora HERDY_PKG_MANAGER=dnf HERDY_MODE=guided
        case "$result" in
            unavailable) install_status=1 ;;
            missing-command) provides_command=no ;;
        esac
        herdy_install_visidata
        echo CONTINUED
    )"
    assert_contains "Optional VisiData ($result): attempts only the native package" "$out" 'PKG: dnf install -y visidata'
    assert_contains "Optional VisiData ($result): explains that visidata is unavailable" "$out" 'WARN: Optional VisiData setup did not provide visidata on PATH'
    assert_contains "Optional VisiData ($result): installer continues under set -e" "$out" CONTINUED
done

herdy_test_summary_and_exit
