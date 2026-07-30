#!/usr/bin/env bash
# Install the `y` shell function (yazi wrapper that cd's your shell to
# wherever you navigated to on exit). Sourced by install.sh.
#
# The fish version is copied verbatim from a real working setup. The
# bash/zsh versions are a faithful port of the same logic but haven't been
# exercised live this session — only fish was.

set -euo pipefail

herdy_detect_shells() {
    # Only offer shells that are actually installed, in a stable order.
    pkg_have bash && echo "bash"
    pkg_have zsh && echo "zsh"
    pkg_have fish && echo "fish"
}

herdy_apply_shell() {
    case "$1" in
        fish) herdy_install_y_fish ;;
        bash) herdy_install_y_rc "$HOME/.bashrc" "$HERDY_ROOT/config/shell/y.bash" ;;
        zsh)  herdy_install_y_rc "$HOME/.zshrc" "$HERDY_ROOT/config/shell/y.zsh" ;;
    esac
}

herdy_install_shell_integration() {
    herdy_step "Installing the 'y' shell function"

    local current_shell
    current_shell="$(basename "${SHELL:-}")"

    local available=()
    while IFS= read -r s; do available+=("$s"); done < <(herdy_detect_shells)

    if [[ ${#available[@]} -eq 0 ]]; then
        herdy_warn "No supported shell (bash/zsh/fish) found on this system — skipping y()."
        return 0
    fi

    local chosen=()
    if [[ "${HERDY_MODE:-guided}" == "easy" ]]; then
        # Easy mode: silently use whatever your default shell already is.
        if printf '%s\n' "${available[@]}" | grep -qxF "$current_shell"; then
            chosen=("$current_shell")
        else
            herdy_warn "Your default shell (\$SHELL=$current_shell) isn't bash/zsh/fish — skipping y()."
            herdy_warn "Re-run herdy in guided mode to pick a shell explicitly."
            return 0
        fi
    else
        # Guided mode: multi-select, current shell pre-checked.
        local preselect=""
        printf '%s\n' "${available[@]}" | grep -qxF "$current_shell" && preselect="$current_shell"
        while IFS= read -r s; do chosen+=("$s"); done < <(
            herdy_choose_multi "Set up y() for which shell(s)? (space to toggle, enter to confirm)" "$preselect" "${available[@]}"
        )
    fi

    if [[ ${#chosen[@]} -eq 0 ]]; then
        herdy_warn "No shells selected — skipping y()."
        return 0
    fi

    local s
    for s in "${chosen[@]}"; do
        herdy_apply_shell "$s"
    done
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
