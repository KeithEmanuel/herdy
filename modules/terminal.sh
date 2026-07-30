#!/usr/bin/env bash
# Install and configure a terminal emulator (kitty or ghostty).
# Sourced by install.sh — expects lib/os.sh and lib/ui.sh already sourced,
# and HERDY_ROOT pointing at the repo root.

set -euo pipefail

HERDY_DEFAULT_FONT="MesloLGM Nerd Font Mono"

herdy_install_terminal() {
    if [[ "${HERDY_MODE:-guided}" == "easy" ]]; then
        HERDY_TERMINAL="kitty"
    else
        local term
        term=$(herdy_choose "Which terminal emulator?" "kitty (recommended — this is what herdy was built and tested against)" "ghostty (best-effort support, untested this cycle)")
        case "$term" in
            kitty*) HERDY_TERMINAL="kitty" ;;
            ghostty*) HERDY_TERMINAL="ghostty" ;;
        esac
    fi

    if pkg_have "$HERDY_TERMINAL"; then
        herdy_skip "$HERDY_TERMINAL already installed"
    else
        herdy_step "Installing $HERDY_TERMINAL"
        case "$HERDY_OS:$HERDY_TERMINAL" in
            arch:kitty)    pkg_install kitty ;;
            arch:ghostty)  pkg_install ghostty ;;
            debian:kitty)  pkg_install kitty ;;
            debian:ghostty)
                herdy_warn "Ghostty isn't in Debian's repos. Install it manually:"
                herdy_warn "  https://ghostty.org/docs/install/binary#linux"
                return 1
                ;;
            fedora:kitty)  pkg_install kitty ;;   # confirmed live: resolves directly, no extra repo
            fedora:ghostty)
                # ghostty isn't in Fedora's own repos (confirmed live against
                # a real Fedora 44 container). scottames/ghostty COPR does
                # provide it — confirmed live, installs and runs cleanly.
                sudo dnf install -y dnf-plugins-core
                sudo dnf copr enable -y scottames/ghostty
                pkg_install ghostty
                ;;
            macos:kitty)   brew install --cask kitty ;;
            macos:ghostty) brew install --cask ghostty ;;
        esac
        herdy_ok "$HERDY_TERMINAL installed"
    fi

    herdy_install_clipboard_tools

    if [[ "$HERDY_TERMINAL" == "kitty" ]]; then
        herdy_configure_kitty
    else
        herdy_configure_ghostty
    fi
}

herdy_install_clipboard_tools() {
    # herdr's remote_image_paste (default ctrl+v) reads the LOCAL system
    # clipboard on the machine you're physically at — required for it to
    # work at all. macOS has native clipboard access (no package needed);
    # Linux needs wl-clipboard on Wayland or xclip on X11.
    [[ "$HERDY_OS" == "macos" ]] && return 0

    local tool pkg
    case "${XDG_SESSION_TYPE:-}" in
        wayland) tool="wl-paste"; pkg="wl-clipboard" ;;
        x11)     tool="xclip";    pkg="xclip" ;;
        *)
            herdy_warn "Couldn't detect Wayland/X11 (\$XDG_SESSION_TYPE unset) — skipping clipboard tool install."
            herdy_warn "Install wl-clipboard (Wayland) or xclip (X11) manually if image paste over herdr --remote doesn't work."
            return 0
            ;;
    esac

    if pkg_have "$tool"; then
        herdy_skip "$pkg already installed"
    else
        pkg_install "$pkg"
        herdy_ok "$pkg installed (needed for herdr's remote_image_paste to read your clipboard)"
    fi
}

herdy_ensure_include_line() {
    # herdy_ensure_include_line <config-file> <include-line>
    local conf="$1" line="$2"
    mkdir -p "$(dirname "$conf")"
    touch "$conf"
    grep -qxF "$line" "$conf" 2>/dev/null && return 0
    printf '\n%s\n' "$line" >> "$conf"
}

herdy_configure_kitty() {
    herdy_step "Configuring kitty"
    local herdy_conf_dir="$HOME/.config/herdy/kitty"
    local kitty_conf="$HOME/.config/kitty/kitty.conf"

    mkdir -p "$herdy_conf_dir"
    cp "$HERDY_ROOT/config/kitty/herdy-theme.conf" "$herdy_conf_dir/"
    cp "$HERDY_ROOT/config/kitty/herdy-font.conf" "$herdy_conf_dir/"
    cp "$HERDY_ROOT/config/kitty/herdy-general.conf" "$herdy_conf_dir/"

    herdy_ensure_include_line "$kitty_conf" "include $herdy_conf_dir/herdy-theme.conf"
    herdy_ensure_include_line "$kitty_conf" "include $herdy_conf_dir/herdy-font.conf"
    herdy_ensure_include_line "$kitty_conf" "include $herdy_conf_dir/herdy-general.conf"

    if ! grep -q "^font_family" "$kitty_conf" 2>/dev/null; then
        local font="$HERDY_DEFAULT_FONT"
        if [[ "${HERDY_MODE:-guided}" == "guided" ]]; then
            font=$(gum input --placeholder "$HERDY_DEFAULT_FONT" --prompt "Nerd Font to use (must already be installed): ")
            font="${font:-$HERDY_DEFAULT_FONT}"
        fi
        herdy_ensure_include_line "$kitty_conf" "font_family $font"
    fi

    herdy_ok "kitty configured (~/.config/kitty/kitty.conf now includes herdy's theme/font/general snippets)"
}

herdy_configure_ghostty() {
    herdy_step "Configuring Ghostty (best-effort)"
    local herdy_conf_dir="$HOME/.config/herdy/ghostty"
    local ghostty_conf="$HOME/.config/ghostty/config"

    mkdir -p "$herdy_conf_dir"
    cp "$HERDY_ROOT/config/ghostty/herdy-theme.conf" "$herdy_conf_dir/"

    herdy_ensure_include_line "$ghostty_conf" "config-file = $herdy_conf_dir/herdy-theme.conf"

    if ! grep -q "^font-family" "$ghostty_conf" 2>/dev/null; then
        local font="$HERDY_DEFAULT_FONT"
        if [[ "${HERDY_MODE:-guided}" == "guided" ]]; then
            font=$(gum input --placeholder "$HERDY_DEFAULT_FONT" --prompt "Nerd Font to use (must already be installed): ")
            font="${font:-$HERDY_DEFAULT_FONT}"
        fi
        herdy_ensure_include_line "$ghostty_conf" "font-family = $font"
    fi

    herdy_warn "Ghostty config is best-effort and untested — double-check it renders as expected."
    herdy_ok "Ghostty configured (~/.config/ghostty/config)"
}
