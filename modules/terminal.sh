#!/usr/bin/env bash
# Install and configure a terminal emulator (kitty or ghostty).
# Sourced by install.sh — expects lib/os.sh and lib/ui.sh already sourced,
# and HERDY_ROOT pointing at the repo root.

set -euo pipefail

# The nerd-fonts project renames the patched Source Code Pro to "Sauce
# Code Pro" (likely to distance the heavily-modified/patched font from
# Adobe's "Source Code Pro" trademark) — confirmed live via `fc-scan` on
# the actual downloaded font file, not guessed from the filename
# convention. Typing "SourceCodePro Nerd Font Mono" into kitty.conf
# yourself would silently not match anything.
HERDY_DEFAULT_FONT="SauceCodePro Nerd Font Mono"
HERDY_DEFAULT_FONT_ASSET="SourceCodePro.zip"   # release zip filename still says "Source"
HERDY_DEFAULT_FONT_FILE_PREFIX="SauceCodeProNerdFontMono"  # ttf filenames say "Sauce"

herdy_install_terminal() {
    if [[ "${HERDY_MODE:-guided}" == "easy" ]]; then
        HERDY_TERMINAL="kitty"
    else
        local term
        term=$(herdy_choose "Which terminal emulator?" "kitty — recommended, built/tested against" "ghostty — best-effort, less tested")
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

herdy_ensure_default_font_installed() {
    # Only installs herdy's DEFAULT font — a custom user-typed font name
    # (guided mode) is the user's own responsibility, since herdy has no
    # source to fetch an arbitrary font from.
    #
    # The default font is installed this way rather than assumed present
    # — the original MesloLGM default predated herdy on both reference
    # machines (same hidden-assumption pattern as kitty_graphics/micro/git
    # elsewhere this session; a genuinely fresh machine would silently
    # fall back to a non-Nerd Font, breaking herdr's sidebar glyph icons).
    # No clean distro package exists on Debian/Fedora for these fonts
    # either (confirmed live for Meslo: neither `apt-cache search meslo`
    # nor `dnf search meslo` find it, and the obvious Fedora COPR
    # candidates don't provide it). Installed the same way on every
    # platform instead: the official nerd-fonts GitHub release archive —
    # confirmed live that the "latest" redirect URL resolves and the zip
    # contains all four style variants needed
    # (Regular/Bold/Italic/BoldItalic).
    # Detection is a direct filesystem check, deliberately NOT `fc-list`:
    # confirmed live, reproducibly, that fc-list can false-negative on an
    # already-installed font depending on fontconfig's cache state at the
    # moment it's called — unreliable enough that it would trigger a
    # needless ~114MB re-download on an already-correctly-configured
    # machine. A direct file glob has no such caching layer to go stale.
    local font_dir candidate_dirs search_dirs=()
    if [[ "$HERDY_OS" == "macos" ]]; then
        font_dir="$HOME/Library/Fonts"
        candidate_dirs=("$HOME/Library/Fonts" "/Library/Fonts" "/System/Library/Fonts")
    else
        font_dir="$HOME/.local/share/fonts"
        candidate_dirs=("/usr/share/fonts" "/usr/local/share/fonts" "$HOME/.local/share/fonts" "$HOME/.fonts")
    fi
    # Only search dirs that actually exist: `find` (and `bfs`, this
    # machine's `find` — confirmed live) returns non-zero for a
    # nonexistent path even while still searching the other valid ones,
    # and under `pipefail` that non-zero exit propagates through the pipe
    # below regardless of whether grep found a real match — turning a
    # correct "already installed" case into a false negative every time.
    local d
    for d in "${candidate_dirs[@]}"; do
        [[ -d "$d" ]] && search_dirs+=("$d")
    done

    if [[ ${#search_dirs[@]} -gt 0 ]] && find "${search_dirs[@]}" -iname "*${HERDY_DEFAULT_FONT_FILE_PREFIX}-Regular.ttf" 2>/dev/null | grep -q .; then
        herdy_skip "$HERDY_DEFAULT_FONT already installed"
        return 0
    fi

    [[ "$HERDY_OS" != "macos" ]] && { pkg_have unzip || pkg_install unzip; }

    herdy_step "Installing $HERDY_DEFAULT_FONT (downloading from nerd-fonts' GitHub release)"
    local tmp_zip
    tmp_zip="$(mktemp --suffix=.zip)"
    if ! curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$HERDY_DEFAULT_FONT_ASSET" -o "$tmp_zip"; then
        herdy_warn "Couldn't download $HERDY_DEFAULT_FONT — install it manually, or pick a different font next run."
        rm -f "$tmp_zip"
        return 1
    fi

    mkdir -p "$font_dir"
    unzip -o -j "$tmp_zip" "${HERDY_DEFAULT_FONT_FILE_PREFIX}-*.ttf" -d "$font_dir" >/dev/null
    rm -f "$tmp_zip"

    [[ "$HERDY_OS" != "macos" ]] && fc-cache -f "$font_dir" >/dev/null 2>&1

    herdy_ok "$HERDY_DEFAULT_FONT installed to $font_dir"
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
            font=$(gum input --placeholder "$HERDY_DEFAULT_FONT" --prompt "Nerd Font to use (blank = default, auto-installed; anything else must already be installed): ")
            font="${font:-$HERDY_DEFAULT_FONT}"
        fi
        [[ "$font" == "$HERDY_DEFAULT_FONT" ]] && { herdy_ensure_default_font_installed || true; }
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
            font=$(gum input --placeholder "$HERDY_DEFAULT_FONT" --prompt "Nerd Font to use (blank = default, auto-installed; anything else must already be installed): ")
            font="${font:-$HERDY_DEFAULT_FONT}"
        fi
        [[ "$font" == "$HERDY_DEFAULT_FONT" ]] && { herdy_ensure_default_font_installed || true; }
        herdy_ensure_include_line "$ghostty_conf" "font-family = $font"
    fi

    herdy_warn "Ghostty config is best-effort and untested — double-check it renders as expected."
    herdy_ok "Ghostty configured (~/.config/ghostty/config)"
}
