#!/usr/bin/env bash
# Install herdr itself. Sourced by install.sh.
#
# Verified this session, live, against real machines:
#   - Arch:   AUR package `herdr-bin` (confirmed via `paru -Ss herdr`)
#   - Debian: deb.griffo.io apt repo (confirmed via `apt-cache policy herdr`
#             on a real Debian 13 / trixie box already running it)
# NOT verified — no Fedora or macOS box available to test against:
#   - Fedora, macOS: falls back to printing manual instructions pointing at
#     https://herdr.dev (the real homepage, taken from `herdr --help` output)
#     rather than guessing at a repo/formula that might not exist.

set -euo pipefail

herdy_install_herdr() {
    if pkg_have herdr; then
        herdy_skip "herdr already installed ($(herdr --help 2>&1 | head -1))"
        return 0
    fi

    herdy_step "Installing herdr"
    case "$HERDY_OS" in
        arch)    herdy_install_herdr_arch ;;
        debian)  herdy_install_herdr_debian ;;
        fedora)  herdy_install_herdr_fallback ;;
        macos)   herdy_install_herdr_macos ;;
    esac
}

herdy_install_herdr_arch() {
    local aur_helper=""
    pkg_have paru && aur_helper="paru"
    [[ -z "$aur_helper" ]] && pkg_have yay && aur_helper="yay"

    if [[ -z "$aur_helper" ]]; then
        herdy_warn "No AUR helper (paru/yay) found — can't install herdr-bin automatically."
        herdy_warn "Install an AUR helper first (e.g. https://github.com/Morganamilo/paru#installation), then re-run herdy."
        return 1
    fi

    "$aur_helper" -S --noconfirm herdr-bin
    herdy_ok "herdr installed via AUR ($aur_helper)"
}

herdy_install_herdr_debian() {
    sudo mkdir -p /etc/apt/keyrings
    curl -fsSL https://deb.griffo.io/apt/gpg.key | sudo gpg --dearmor -o /etc/apt/keyrings/deb.griffo.io.gpg
    echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -cs 2>/dev/null || echo trixie) main" \
        | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list >/dev/null
    sudo apt-get update -qq
    sudo apt-get install -y herdr
    herdy_ok "herdr installed via deb.griffo.io"
}

herdy_install_herdr_macos() {
    if brew install herdr 2>/dev/null; then
        herdy_ok "herdr installed via Homebrew"
        return 0
    fi
    herdy_warn "No known Homebrew formula for herdr (unverified — this may just mean one doesn't exist yet)."
    herdy_install_herdr_fallback
}

herdy_install_herdr_fallback() {
    herdy_warn "Couldn't auto-install herdr on this OS (not verified by herdy)."
    herdy_warn "Install it manually from https://herdr.dev, then re-run herdy to continue setup."
    return 1
}
