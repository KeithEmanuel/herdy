#!/usr/bin/env bash
# Thin wrappers around `gum` for the interactive TUI, plus a self-bootstrap
# so a fresh machine doesn't need gum pre-installed. Sourced by install.sh.

set -euo pipefail

herdy_ensure_gum() {
    pkg_have gum && return 0

    echo "herdy: installing gum (interactive prompt library)..."
    case "$HERDY_PKG_MANAGER" in
        pacman)
            sudo pacman -S --needed --noconfirm gum
            ;;
        brew)
            brew install gum
            ;;
        apt)
            # Debian/Ubuntu don't package gum; use Charm's official apt repo.
            sudo mkdir -p /etc/apt/keyrings
            curl -fsSL https://repo.charm.sh/apt/gpg.key | sudo gpg --dearmor -o /etc/apt/keyrings/charm.gpg
            echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://repo.charm.sh/apt/ * *" \
                | sudo tee /etc/apt/sources.list.d/charm.list >/dev/null
            sudo apt-get update -qq
            sudo apt-get install -y gum
            ;;
        dnf)
            # Same Charm repo, rpm form. Unverified against a live Fedora box —
            # if this fails, install gum manually per https://github.com/charmbracelet/gum
            # and re-run.
            echo '[charm]
name=Charm
baseurl=https://repo.charm.sh/yum/
enabled=1
gpgcheck=1
gpgkey=https://repo.charm.sh/yum/gpg.key' | sudo tee /etc/yum.repos.d/charm.repo >/dev/null
            sudo dnf install -y gum
            ;;
        *)
            echo "herdy: don't know how to install gum on this system." >&2
            echo "Install it manually: https://github.com/charmbracelet/gum" >&2
            exit 1
            ;;
    esac
}

herdy_choose() {
    # herdy_choose "Prompt text" option1 option2 ...
    local prompt="$1"; shift
    gum choose --header "$prompt" "$@"
}

herdy_choose_multi() {
    # herdy_choose_multi "Prompt text" "preselected,comma,list" option1 option2 ...
    # Space to toggle, enter to confirm. Returns one selection per line.
    local prompt="$1" preselected="$2"; shift 2
    gum choose --no-limit --header "$prompt" --selected="$preselected" "$@"
}

herdy_confirm() {
    gum confirm "$1"
}

herdy_step() {
    gum style --foreground 6 --bold "==> $1"
}

herdy_ok() {
    gum style --foreground 2 "  ✓ $1"
}

herdy_skip() {
    gum style --foreground 3 "  - $1"
}

herdy_warn() {
    gum style --foreground 1 "  ! $1"
}
