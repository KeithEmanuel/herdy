#!/usr/bin/env bash
# Set herdr's theme to Solarized Dark with a per-machine accent color, so
# machines running herdr side by side (e.g. laptop + a server you SSH into)
# are visually distinguishable at a glance.
#
# The 7 valid [theme.custom] override keys (panel_bg, accent, red, green,
# yellow, blue, surface_dim) were reverse-engineered this session by probing
# `herdr config check`'s "unknown config key" diagnostics against a real
# herdr binary — herdr doesn't document this schema anywhere. Only `accent`
# varies per machine here; the rest boost contrast over the stock theme,
# which the person this was built for described as "very dark blue/green."

set -euo pipefail

declare -A HERDY_ACCENTS=(
    ["violet (Solarized default accent — good first pick)"]="#6c71c4"
    ["orange"]="#cb4b16"
    ["magenta"]="#d33682"
    ["cyan"]="#2aa198"
    ["blue"]="#268bd2"
    ["green"]="#859900"
    ["yellow"]="#b58900"
    ["red"]="#dc322f"
)

herdy_install_theme() {
    if ! pkg_have herdr; then
        herdy_warn "herdr isn't installed — skipping theme setup."
        return 0
    fi

    herdy_step "Setting herdr's theme"

    local config_toml="$HOME/.config/herdr/config.toml"
    mkdir -p "$(dirname "$config_toml")"
    touch "$config_toml"

    if grep -q '^\[theme\.custom\]' "$config_toml" 2>/dev/null; then
        herdy_skip "[theme.custom] already present in $config_toml — leaving it alone"
        herdy_warn "Delete that section manually first if you want herdy to regenerate it."
        return 0
    fi

    if ! grep -q '^\[theme\]' "$config_toml" 2>/dev/null; then
        {
            echo ""
            echo "[theme]"
            echo 'name = "solarized"'
            echo "auto_switch = false"
        } >> "$config_toml"
    fi

    local choice accent_hex
    if [[ "${HERDY_MODE:-guided}" == "easy" ]]; then
        choice="violet (Solarized default accent — good first pick)"
    else
        choice=$(herdy_choose "Accent color for this machine (pick a different one per machine so you can tell them apart at a glance)" "${!HERDY_ACCENTS[@]}")
    fi
    accent_hex="${HERDY_ACCENTS[$choice]}"

    sed "s/{{ACCENT}}/$accent_hex/" "$HERDY_ROOT/config/herdr/herdy-custom-theme.toml.tmpl" >> "$config_toml"

    if herdr config check >/tmp/herdy-config-check.$$ 2>&1; then
        herdy_ok "herdr theme configured (accent: $choice, $accent_hex)"
    else
        herdy_warn "herdr config check reported issues:"
        cat /tmp/herdy-config-check.$$ >&2
    fi
    rm -f /tmp/herdy-config-check.$$
}
