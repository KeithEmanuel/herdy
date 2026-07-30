#!/usr/bin/env bash
# Install the `y` shell function (yazi wrapper that cd's your shell to
# wherever you navigated to on exit). Sourced by install.sh.
#
# The fish version is copied verbatim from a real working setup. The
# bash/zsh versions are a faithful port of the same logic but haven't been
# exercised live this session — only fish was.

set -euo pipefail

herdy_install_shell_integration() {
    herdy_step "Installing the 'y' shell function"

    local shell_name
    shell_name="$(basename "${SHELL:-}")"

    case "$shell_name" in
        fish)
            herdy_install_y_fish
            ;;
        bash)
            herdy_install_y_rc "$HOME/.bashrc" "$HERDY_ROOT/config/shell/y.bash"
            ;;
        zsh)
            herdy_install_y_rc "$HOME/.zshrc" "$HERDY_ROOT/config/shell/y.zsh"
            ;;
        *)
            herdy_warn "Unrecognized \$SHELL ($shell_name) — skipping the y() function."
            herdy_warn "Manually add it from $HERDY_ROOT/config/shell/y.bash (works in any POSIX-ish shell)."
            return 0
            ;;
    esac
}

herdy_install_y_fish() {
    local target="$HOME/.config/fish/functions/y.fish"
    mkdir -p "$(dirname "$target")"
    if [[ -f "$target" ]] && ! diff -q "$HERDY_ROOT/config/shell/y.fish" "$target" >/dev/null 2>&1; then
        herdy_warn "~/.config/fish/functions/y.fish already exists and differs — backing up to y.fish.pre-herdy"
        cp "$target" "$target.pre-herdy"
    fi
    cp "$HERDY_ROOT/config/shell/y.fish" "$target"
    herdy_ok "y() installed for fish (~/.config/fish/functions/y.fish)"
}

herdy_install_y_rc() {
    local rc="$1" src="$2"
    local marker="# >>> herdy y() function >>>"
    local end_marker="# <<< herdy y() function <<<"

    touch "$rc"
    if grep -qF "$marker" "$rc"; then
        herdy_skip "y() already installed in $rc"
        return 0
    fi

    {
        echo ""
        echo "$marker"
        cat "$src"
        echo "$end_marker"
    } >> "$rc"
    herdy_ok "y() installed in $rc (restart your shell, or source it, to pick it up)"
}
