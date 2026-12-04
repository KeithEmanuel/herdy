#!/usr/bin/env bash
# Ensures a terminal editor is actually installed for yazi's `edit` opener
# (`${EDITOR:-micro}` in config/yazi/yazi.toml) — previously this was an
# unstated assumption: it happened to work on both reference machines only
# because micro was already there from before herdy existed, not because
# herdy ever installed it. A genuinely fresh machine would hit "command
# not found" the first time someone pressed the edit keybinding.
#
# Depends on herdy_write_state / herdy_state_file from modules/theme.sh
# being sourced too (for recording the choice so modules/agent.sh can
# describe it accurately) — fine in the real install.sh flow since every
# module is sourced upfront before any function is called, same as
# modules/display.sh's existing dependency on modules/shell.sh.
#
# micro is the default and, in easy mode, the only option — no prompt.
# Reasoning: this environment is agent-first (Claude Code or similar is
# doing most of the actual editing inside herdr panes); the human is
# mostly reviewing/spot-fixing, not writing code by hand for hours. That
# argues for the simplest thing that works (micro: familiar Ctrl+S/Ctrl+C
# keybinds, zero config, zero learning curve) over investing in a
# powered-up editor (Helix/Neovim+LSP) whose main value — autocomplete,
# LSP diagnostics while typing — mostly matters when a human is doing the
# primary writing.

set -euo pipefail

HERDY_DEFAULT_EDITOR="micro"

herdy_install_editor() {
    herdy_step "Installing an editor"

    local editor="$HERDY_DEFAULT_EDITOR"
    if [[ "${HERDY_MODE:-guided}" == "guided" ]]; then
        local choice
        choice=$(herdy_choose "Editor for yazi's edit keybinding?" \
            "micro — recommended, agent-first, zero learning curve" \
            "vim" \
            "neovim" \
            "helix")
        editor="${choice%% *}"
    fi

    if pkg_have "$editor"; then
        herdy_skip "$editor already installed"
    else
        pkg_install "$editor"
        herdy_ok "$editor installed"
    fi

    if [[ "$editor" != "$HERDY_DEFAULT_EDITOR" ]]; then
        herdy_export_editor_for_shells "$editor"
    fi

    herdy_configure_editor "$editor"
    herdy_write_state "HERDY_LAST_EDITOR" "$editor"
}

herdy_configure_editor() {
    local editor="$1"
    case "$editor" in
        micro) herdy_configure_micro ;;
        helix)
            local helix_dir="$HOME/.config/helix"
            local helix_conf="$helix_dir/config.toml"
            mkdir -p "$helix_dir"
            touch "$helix_conf"
            if ! grep -q "solarized_dark" "$helix_conf" 2>/dev/null; then
                echo 'theme = "solarized_dark"' >> "$helix_conf"
            fi
            if ! grep -q "soft-wrap" "$helix_conf" 2>/dev/null; then
                {
                    echo '[editor]'
                    echo 'soft-wrap.enable = true'
                } >> "$helix_conf"
            fi
            herdy_ok "helix configured with Solarized Dark theme & softwrap support"
            ;;
        vim)
            local vimrc="$HOME/.vimrc"
            touch "$vimrc"
            if ! grep -q "herdy vim settings" "$vimrc" 2>/dev/null; then
                {
                    echo '"" herdy vim settings'
                    echo 'syntax on'
                    echo 'set wrap'
                    echo 'set linebreak'
                } >> "$vimrc"
            fi
            herdy_ok "vim configured with syntax highlighting & line wrapping"
            ;;
        neovim)
            local nvim_dir="$HOME/.config/nvim"
            local nvim_conf="$nvim_dir/init.vim"
            mkdir -p "$nvim_dir"
            touch "$nvim_conf"
            if ! grep -q "herdy neovim settings" "$nvim_conf" 2>/dev/null; then
                {
                    echo '"" herdy neovim settings'
                    echo 'syntax on'
                    echo 'set wrap'
                    echo 'set linebreak'
                } >> "$nvim_conf"
            fi
            herdy_ok "neovim configured with syntax highlighting & line wrapping"
            ;;
    esac
}

herdy_configure_micro() {
    # Micro uses MICRO_CONFIG_HOME directly, then XDG_CONFIG_HOME/micro,
    # then ~/.config/micro. Relative overrides depend on Micro's launch cwd.
    local micro_dir="" micro_conf
    if [[ -n "${MICRO_CONFIG_HOME:-}" ]]; then
        micro_dir="$MICRO_CONFIG_HOME"
    elif [[ -n "${XDG_CONFIG_HOME:-}" ]]; then
        micro_dir="$XDG_CONFIG_HOME/micro"
    elif [[ -n "${HOME:-}" ]]; then
        micro_dir="$HOME/.config/micro"
    fi
    # A trailing slash would hide the directory's symlink status from -L.
    while [[ "$micro_dir" == */ ]]; do micro_dir="${micro_dir%/}"; done
    if [[ "$micro_dir" != /* ]]; then
        herdy_warn "No stable absolute Micro config directory; skipping defaults."
        return 0
    fi
    if [[ -L "$micro_dir" ]]; then
        herdy_skip "Micro config directory is a symlink; leaving it alone."
        return 0
    fi

    micro_conf="$micro_dir/settings.json"
    if [[ -e "$micro_conf" || -L "$micro_conf" ]]; then
        herdy_skip "Micro settings already exist at $micro_conf; leaving them alone."
        return 0
    fi

    # No jq or merge: seed a missing file, and refuse to clobber it if
    # another process creates a regular settings file before redirection.
    if mkdir -p -- "$micro_dir" && (set -o noclobber; printf '%s\n' \
        '{' \
        '  "colorscheme": "solarized-tc",' \
        '  "softwrap": true,' \
        '  "wordwrap": true,' \
        '  "tabsize": 2,' \
        '  "tabstospaces": true' \
        '}' > "$micro_conf"); then
        herdy_ok "Micro defaults written to $micro_conf (soft wrap at word boundaries)."
    else
        herdy_warn "Could not create Micro defaults at $micro_conf; continuing."
    fi
}

herdy_export_editor_for_shells() {
    local editor="$1" s
    for s in $(herdy_detect_shells 2>/dev/null || true); do
        case "$s" in
            fish)
                fish -c "set -Ux EDITOR $editor" 2>/dev/null
                herdy_ok "\$EDITOR=$editor set as a fish universal variable"
                ;;
            bash) herdy_export_editor_rc "$HOME/.bash_profile" "$editor" ;;
            zsh)  herdy_export_editor_rc "$HOME/.zprofile" "$editor" ;;
        esac
    done
}

herdy_export_editor_rc() {
    local rc="$1" editor="$2"
    local marker="# >>> herdy EDITOR export >>>"
    touch "$rc"
    if grep -qF "$marker" "$rc" 2>/dev/null; then
        # Re-running with a different editor choice should update it, not
        # leave a stale duplicate — replace the whole block.
        sed -i "/# >>> herdy EDITOR export >>>/,/# <<< herdy EDITOR export <<</d" "$rc"
    fi
    {
        echo ""
        echo "$marker"
        echo "export EDITOR=$editor"
        echo "# <<< herdy EDITOR export <<<"
    } >> "$rc"
    herdy_ok "\$EDITOR=$editor exported in $rc"
}
