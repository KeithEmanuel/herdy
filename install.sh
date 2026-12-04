#!/usr/bin/env bash
# herdy — an opinionated herdr-based terminal environment.
# https://github.com/<you>/herdy
#
# Sets up: a terminal emulator (kitty/ghostty), herdr, yazi (with image
# preview and the y() cd-on-exit function), an editor (micro by default),
# git tooling (lazygit + delta, bound to prefix+alt+g), a per-machine
# Solarized Dark + accent-color theme so multiple herdr sessions are
# visually distinguishable, and (guided mode) an agent-facing skill
# describing the environment and herdr's live JSON-RPC API.
#
# Usage: ./install.sh

set -euo pipefail

HERDY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export HERDY_ROOT

# shellcheck source=lib/os.sh
source "$HERDY_ROOT/lib/os.sh"

if [[ "$HERDY_PKG_MANAGER" != "brew" ]] && ! pkg_have sudo; then
    echo "herdy: this script needs sudo to install system packages." >&2
    exit 1
fi

# shellcheck source=lib/ui.sh
source "$HERDY_ROOT/lib/ui.sh"
herdy_ensure_gum

# shellcheck source=modules/terminal.sh
source "$HERDY_ROOT/modules/terminal.sh"
# shellcheck source=modules/herdr.sh
source "$HERDY_ROOT/modules/herdr.sh"
# shellcheck source=modules/yazi.sh
source "$HERDY_ROOT/modules/yazi.sh"
# shellcheck source=modules/editor.sh
source "$HERDY_ROOT/modules/editor.sh"
# shellcheck source=modules/visidata.sh
source "$HERDY_ROOT/modules/visidata.sh"
# shellcheck source=modules/git.sh
source "$HERDY_ROOT/modules/git.sh"
# shellcheck source=modules/shell.sh
source "$HERDY_ROOT/modules/shell.sh"
# shellcheck source=modules/display.sh
source "$HERDY_ROOT/modules/display.sh"
# shellcheck source=modules/theme.sh
source "$HERDY_ROOT/modules/theme.sh"
# shellcheck source=modules/agent.sh
source "$HERDY_ROOT/modules/agent.sh"
# shellcheck source=modules/remote.sh
source "$HERDY_ROOT/modules/remote.sh"

gum style --border double --padding "1 4" --foreground 6 --bold \
    "herdy" "opinionated setup for herdr + kitty/ghostty + yazi"

gum style --foreground 3 "Detected: $HERDY_OS ($HERDY_PKG_MANAGER)"
echo

mode_choice=$(herdy_choose "Setup mode?" \
    "Easy — recommended defaults, no further prompts" \
    "Guided — choose terminal, font, accent, shells, extras")
case "$mode_choice" in
    Easy*)   HERDY_MODE="easy" ;;
    Guided*) HERDY_MODE="guided" ;;
esac
export HERDY_MODE

# HERDY_ROLE may already be set in the environment — the clone-to-another-
# machine flow (modules/remote.sh) sets it to "server" before running this
# script over SSH, so that invocation skips straight past this prompt.
if [[ -z "${HERDY_ROLE:-}" ]]; then
    if [[ "$HERDY_MODE" == "guided" ]]; then
        role_choice=$(herdy_choose "What kind of machine is this?" \
            "Desktop — you'll use a terminal emulator directly here" \
            "Server — headless, reached only via herdr --remote")
        case "$role_choice" in
            Desktop*) HERDY_ROLE="desktop" ;;
            Server*)  HERDY_ROLE="server" ;;
        esac
    else
        HERDY_ROLE="desktop"
    fi
fi
export HERDY_ROLE
echo

# || true on every step below that has a documented soft-failure path
# (prints a warning and `return 1` instead of erroring out) — under
# `set -e`, a bare non-zero return from any of these would otherwise kill
# the entire script right there, silently skipping everything after it.
if [[ "$HERDY_ROLE" == "desktop" ]]; then
    herdy_install_terminal || true
else
    herdy_skip "Server role — skipping terminal emulator and clipboard tools"
fi
herdy_install_herdr || true
herdy_seed_herdr_prefix
herdy_install_yazi
herdy_install_editor
herdy_install_visidata
herdy_install_git_tools
herdy_install_shell_integration
herdy_install_virtual_display || true
herdy_install_theme
[[ "$HERDY_MODE" == "guided" ]] && herdy_install_agent_skill
[[ "$HERDY_MODE" == "guided" ]] && herdy_setup_ssh_hosts

echo
gum style --foreground 2 --bold "herdy setup complete."
gum style "Restart your terminal (or reload its config) to see everything:"
gum style "  kitty:   Ctrl+Shift+F5"
gum style "  herdr:   prefix+shift+r  (Ctrl+Space on new Herdy configs; existing prefix unchanged)"
gum style "  shell:   open a new terminal, or source your shell's rc file"
gum style "  git:     prefix+alt+g opens lazygit"
gum style "  new here? $HERDY_ROOT/workshop/README.md walks through it all"

# Explicit, guaranteed-visible confirmation of what got installed where —
# the per-step herdy_ok messages during herdy_install_agent_skill can get
# lost in everything else that scrolls by during a full run, so check
# again here, in the one place that's still on screen at the very end.
claude_skill="$HOME/.claude/skills/dev-env/SKILL.md"
generic_skill="$HOME/.config/herdy/dev-env.md"
if [[ -f "$claude_skill" || -f "$generic_skill" ]]; then
    gum style "  agent skill(s) installed:"
    [[ -f "$claude_skill" ]]  && gum style "    - $claude_skill"
    [[ -f "$generic_skill" ]] && gum style "    - $generic_skill"
fi

# Skip the clone offer when THIS run is itself a clone target, to avoid
# nesting clone-offers over an SSH connection.
if [[ -z "${HERDY_IS_CLONE_TARGET:-}" ]]; then
    echo
    herdy_offer_clone || true
fi
