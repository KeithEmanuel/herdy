#!/usr/bin/env bash
# Live verification against a real fedora:latest container — the actual
# process used to find and fix real bugs this session (gum/yazi/ghostty
# package-name assumptions that turned out wrong). Re-run this whenever
# Fedora package names might have drifted, or after touching any per-OS
# branch in the modules.
#
# Needs: docker. Takes a few minutes (image pull + several package
# installs). Not part of tests/run.sh's fast suite on purpose.
#
# What this can't cover, and why: the interactive `gum` TUI needs a real
# keyboard, which neither `docker exec` nor this script can provide — so
# every module function below is called directly with HERDY_MODE=easy,
# same code path a live easy-mode run takes, just without a human
# pressing Enter first. systemd --user services (modules/display.sh) also
# don't fully work in a bare container (no logind session) — this script
# verifies the packages install and the files get written correctly, but
# can't verify `systemctl --user enable --now` actually starting the
# service. That part was verified for real against the actual reference
# server instead (see README).
#
# Usage: tests/docker/fedora.sh

set -uo pipefail

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
source "$TESTS_DIR/helpers.sh"

if ! command -v docker >/dev/null 2>&1; then
    echo "docker not found — skipping. This check needs it."
    exit 0
fi

CONTAINER="herdy-test-fedora-$$"
cleanup() { docker rm -f "$CONTAINER" >/dev/null 2>&1; }
trap cleanup EXIT

echo "Pulling fedora:latest and starting a throwaway container..."
docker pull -q fedora:latest >/dev/null
docker run -d --name "$CONTAINER" -v "$HERDY_ROOT:/opt/herdy:ro" fedora:latest sleep infinity >/dev/null

docker exec "$CONTAINER" bash -c '
    dnf install -y sudo >/dev/null 2>&1
    useradd -m -s /bin/bash keith
    echo "keith ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/keith
    cp -r /opt/herdy /home/keith/herdy
    chown -R keith:keith /home/keith/herdy
' >/dev/null

run_in_container() {
    docker exec --user keith -w /home/keith/herdy "$CONTAINER" bash -c "$1"
}

echo "Running desktop-role easy-mode setup (terminal + yazi + editor + git tools)..."
desktop_out="$(run_in_container '
    set -uo pipefail
    export HERDY_ROOT="$(pwd)"
    export HERDY_MODE=easy
    export HERDY_ROLE=desktop
    source lib/os.sh
    source lib/ui.sh
    herdy_ensure_gum >/dev/null 2>&1
    source modules/terminal.sh
    source modules/yazi.sh
    source modules/editor.sh
    source modules/git.sh
    source modules/herdr.sh
    herdy_install_terminal
    herdy_install_yazi
    herdy_install_editor
    herdy_install_git_tools
' 2>&1)"

assert_success "fedora: gum installed" run_in_container "command -v gum"
assert_success "fedora: kitty installed" run_in_container "command -v kitty"
assert_success "fedora: yazi installed (via lihaohong/yazi COPR)" run_in_container "command -v yazi"
assert_success "fedora: fd installed" run_in_container "command -v fd"
assert_success "fedora: ripgrep installed" run_in_container "command -v rg"
assert_success "fedora: fzf installed" run_in_container "command -v fzf"
assert_success "fedora: jq installed" run_in_container "command -v jq"
assert_success "fedora: 7zip installed" run_in_container "command -v 7z"
assert_success "fedora: kitty.conf has herdy's includes" run_in_container "grep -q herdy-theme.conf ~/.config/kitty/kitty.conf"
assert_success "fedora: yazi.toml installed" run_in_container "grep -q 'image previews' ~/.config/yazi/yazi.toml"
assert_success "fedora: micro (default editor) installed" run_in_container "command -v micro"
assert_success "fedora: git installed (implicit dep, was missing before a real bug fix)" run_in_container "command -v git"
assert_success "fedora: lazygit installed (via atim/lazygit COPR)" run_in_container "command -v lazygit"
assert_success "fedora: git-delta installed" run_in_container "command -v delta"
assert_success "fedora: delta configured as git's pager" run_in_container "git config --global core.pager | grep -q delta"

echo
echo "Running desktop-role easy-mode setup for Ghostty (separate container)..."
CONTAINER2="herdy-test-fedora-ghostty-$$"
docker run -d --name "$CONTAINER2" -v "$HERDY_ROOT:/opt/herdy:ro" fedora:latest sleep infinity >/dev/null
docker exec "$CONTAINER2" bash -c '
    dnf install -y sudo >/dev/null 2>&1
    useradd -m -s /bin/bash keith
    echo "keith ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/keith
    cp -r /opt/herdy /home/keith/herdy
    chown -R keith:keith /home/keith/herdy
' >/dev/null
docker exec --user keith -w /home/keith/herdy "$CONTAINER2" bash -c '
    set -uo pipefail
    export HERDY_ROOT="$(pwd)"
    source lib/os.sh
    HERDY_TERMINAL=ghostty
    sudo dnf install -y dnf-plugins-core >/dev/null 2>&1
    sudo dnf copr enable -y scottames/ghostty >/dev/null 2>&1
    pkg_install ghostty >/dev/null 2>&1
' >/dev/null
assert_success "fedora: ghostty installed (via scottames/ghostty COPR)" docker exec "$CONTAINER2" bash -c "command -v ghostty"
docker rm -f "$CONTAINER2" >/dev/null 2>&1

echo
echo "Running server-role easy-mode setup (yazi + display bridge, separate fresh container)..."
CONTAINER3="herdy-test-fedora-server-$$"
docker run -d --name "$CONTAINER3" -v "$HERDY_ROOT:/opt/herdy:ro" fedora:latest sleep infinity >/dev/null
docker exec "$CONTAINER3" bash -c '
    dnf install -y sudo >/dev/null 2>&1
    useradd -m -s /bin/bash keith
    echo "keith ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/keith
    cp -r /opt/herdy /home/keith/herdy
    chown -R keith:keith /home/keith/herdy
' >/dev/null
docker exec --user keith -w /home/keith/herdy "$CONTAINER3" bash -c '
    set -uo pipefail
    export HERDY_ROOT="$(pwd)"
    export HERDY_MODE=easy
    export HERDY_ROLE=server
    source lib/os.sh
    source lib/ui.sh
    herdy_ensure_gum >/dev/null 2>&1
    source modules/shell.sh
    source modules/display.sh
    herdy_install_virtual_display || true
' >/dev/null 2>&1
assert_success "fedora/server: xvfb package installed" docker exec "$CONTAINER3" bash -c "command -v Xvfb"
assert_success "fedora/server: xclip installed" docker exec "$CONTAINER3" bash -c "command -v xclip"
assert_success "fedora/server: xvfb.service unit written" docker exec "$CONTAINER3" bash -c "test -f /home/keith/.config/systemd/user/xvfb.service"
assert_success "fedora/server: environment.d drop-in written" docker exec "$CONTAINER3" bash -c "grep -q 'DISPLAY=:99' /home/keith/.config/environment.d/herdy-display.conf"
docker rm -f "$CONTAINER3" >/dev/null 2>&1

herdy_test_summary_and_exit
