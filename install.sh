#!/usr/bin/env bash
# herdy — an opinionated herdr-based terminal environment.
# https://github.com/<you>/herdy
#
# Sets up: a terminal emulator (kitty/ghostty), herdr, yazi (with image
# preview and the y() cd-on-exit function), and a per-machine Solarized
# Dark + accent-color theme so multiple herdr sessions are visually
# distinguishable.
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
# shellcheck source=modules/shell.sh
source "$HERDY_ROOT/modules/shell.sh"
# shellcheck source=modules/theme.sh
source "$HERDY_ROOT/modules/theme.sh"

gum style --border double --padding "1 4" --foreground 6 --bold \
    "herdy" "opinionated setup for herdr + kitty/ghostty + yazi"

gum style --foreground 3 "Detected: $HERDY_OS ($HERDY_PKG_MANAGER)"
echo

mode_choice=$(herdy_choose "Setup mode?" \
    "Easy (recommended defaults: kitty, $HERDY_DEFAULT_FONT, violet accent, your current shell — no further prompts)" \
    "Guided (choose the terminal, font, accent color, and which shell(s) to configure)")
case "$mode_choice" in
    Easy*)   HERDY_MODE="easy" ;;
    Guided*) HERDY_MODE="guided" ;;
esac
export HERDY_MODE
echo

herdy_install_terminal
herdy_install_herdr
herdy_install_yazi
herdy_install_shell_integration
herdy_install_theme

echo
gum style --foreground 2 --bold "herdy setup complete."
gum style "Restart your terminal (or reload its config) to see everything:"
gum style "  kitty:   Ctrl+Shift+F5"
gum style "  herdr:   prefix+shift+r  (default prefix: ctrl+b)"
gum style "  shell:   open a new terminal, or source your shell's rc file"
