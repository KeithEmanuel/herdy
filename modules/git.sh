#!/usr/bin/env bash
# Diffs/git — the actual gap in "herdr as a VS Code replacement": no source
# control panel equivalent existed anywhere in this setup before now.
#
# lazygit is the natural fit, not an arbitrary pick: it's literally the
# example command in herdr's own `--default-config` output —
#   [[keys.command]]
#   key = "prefix+alt+g"
#   type = "popup"
#   command = "lazygit"
# — so this is the pattern herdr's own maintainers point at, not something
# invented here. git-delta complements it for a quick `git diff` outside
# the full TUI (nicer pager, syntax highlighting).
#
# Package names confirmed live: git-delta resolves directly on
# Arch/Debian/Fedora. lazygit resolves directly on Arch/Debian; Fedora has
# no repo package for it, but the `atim/lazygit` COPR does (confirmed
# live, installs and runs — v0.47.2).

set -euo pipefail

herdy_install_git_tools() {
    herdy_step "Installing git tools (lazygit, delta)"

    pkg_have git || pkg_install git

    if pkg_have lazygit; then
        herdy_skip "lazygit already installed"
    else
        case "$HERDY_OS" in
            arch|debian) pkg_install lazygit ;;
            fedora)
                sudo dnf install -y dnf-plugins-core
                sudo dnf copr enable -y atim/lazygit
                pkg_install lazygit
                ;;
            macos) brew install lazygit ;;
        esac
        herdy_ok "lazygit installed"
    fi

    if pkg_have delta; then
        herdy_skip "git-delta already installed"
    else
        pkg_install git-delta
        herdy_ok "git-delta installed"
    fi

    herdy_configure_delta
    herdy_add_lazygit_keybinding
}

herdy_configure_delta() {
    # The standard minimal setup from git-delta's own docs.
    git config --global core.pager delta
    git config --global interactive.diffFilter "delta --color-only"
    git config --global delta.navigate true
    git config --global merge.conflictstyle zdiff3
    herdy_ok "git configured to use delta as its diff pager"
}

herdy_add_lazygit_keybinding() {
    if ! pkg_have herdr; then
        herdy_warn "herdr isn't installed — skipping the lazygit keybinding."
        return 0
    fi

    local config_toml
    if ! config_toml=$(herdy_herdr_config_path); then
        herdy_skip "Not adding the lazygit keybinding: custom or unsafe herdr config path."
        return 0
    fi
    mkdir -p "${config_toml%/*}"
    touch "$config_toml"

    if grep -q 'command = "lazygit"' "$config_toml" 2>/dev/null; then
        herdy_skip "lazygit keybinding already present in $config_toml — leaving it alone"
        return 0
    fi

    {
        echo ""
        echo "[[keys.command]]"
        echo 'key = "prefix+alt+g"'
        echo 'type = "popup"'
        echo 'command = "lazygit"'
        echo 'width = "80%"'
        echo 'height = "80%"'
    } >> "$config_toml"
    herdy_ok "lazygit bound to prefix+alt+g in herdr (opens as a popup)"
}
