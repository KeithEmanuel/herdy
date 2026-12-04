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

# Ordered (not associative) so "pick the next one that isn't X" — used when
# cloning to a second machine — is deterministic.
HERDY_ACCENT_NAMES=(violet orange magenta cyan blue green yellow red)
HERDY_ACCENT_HEXES=("#6c71c4" "#cb4b16" "#d33682" "#2aa198" "#268bd2" "#859900" "#b58900" "#dc322f")

herdy_accent_hex_for_name() {
    local name="$1" i
    for i in "${!HERDY_ACCENT_NAMES[@]}"; do
        [[ "${HERDY_ACCENT_NAMES[$i]}" == "$name" ]] && { echo "${HERDY_ACCENT_HEXES[$i]}"; return 0; }
    done
    return 1
}

# herdy_next_accent_name_different_from <hex>
# Used by the clone-to-another-machine flow so the remote doesn't
# accidentally end up with the same accent as this machine.
herdy_next_accent_name_different_from() {
    local avoid_hex="$1" i
    for i in "${!HERDY_ACCENT_HEXES[@]}"; do
        if [[ "${HERDY_ACCENT_HEXES[$i]}" != "$avoid_hex" ]]; then
            echo "${HERDY_ACCENT_NAMES[$i]}"
            return 0
        fi
    done
    echo "${HERDY_ACCENT_NAMES[0]}"  # unreachable unless the list is length 1
}

herdy_state_file() {
    echo "$HOME/.config/herdy/state"
}

herdy_write_state() {
    # herdy_write_state KEY value
    local key="$1" value="$2" state
    state="$(herdy_state_file)"
    mkdir -p "$(dirname "$state")"
    touch "$state"
    # Replace an existing KEY= line if present, else append.
    if grep -q "^${key}=" "$state" 2>/dev/null; then
        sed -i "s|^${key}=.*|${key}=${value}|" "$state"
    else
        echo "${key}=${value}" >> "$state"
    fi
}

herdy_ensure_kitty_graphics() {
    # herdr defaults [experimental] kitty_graphics to false. yazi's image
    # preview over `herdr --remote` needs it true (confirmed via
    # `herdr --default-config`) — this is easy to miss since it silently
    # degrades rather than erroring, and both of this project's reference
    # machines already had it set true from before herdy existed.
    local config_toml="$1"

    if grep -q '^\[experimental\]' "$config_toml" 2>/dev/null; then
        if grep -q '^kitty_graphics' "$config_toml" 2>/dev/null; then
            herdy_skip "[experimental] kitty_graphics already configured — leaving it alone"
        else
            herdy_warn "[experimental] section already exists without kitty_graphics set."
            herdy_warn "yazi's image preview over herdr --remote needs it — add manually: kitty_graphics = true"
        fi
        return 0
    fi

    {
        echo ""
        echo "[experimental]"
        echo "kitty_graphics = true"
    } >> "$config_toml"
    herdy_ok "[experimental] kitty_graphics = true added (required for yazi image preview over herdr --remote)"
}

herdy_install_theme() {
    if ! pkg_have herdr; then
        herdy_warn "herdr isn't installed — skipping theme setup."
        return 0
    fi

    herdy_step "Setting herdr's theme"

    local config_toml
    if ! config_toml=$(herdy_herdr_config_path); then
        herdy_skip "Not applying the theme: custom or unsafe herdr config path."
        return 0
    fi
    mkdir -p "${config_toml%/*}"
    touch "$config_toml"

    herdy_ensure_kitty_graphics "$config_toml"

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

    local accent_name accent_hex
    if [[ "${HERDY_MODE:-guided}" == "easy" ]]; then
        accent_name="${HERDY_DEFAULT_ACCENT:-${HERDY_ACCENT_NAMES[0]}}"
    else
        local labels=() i
        for i in "${!HERDY_ACCENT_NAMES[@]}"; do
            if [[ $i -eq 0 ]]; then
                labels+=("${HERDY_ACCENT_NAMES[$i]} — Solarized default, good first pick")
            else
                labels+=("${HERDY_ACCENT_NAMES[$i]}")
            fi
        done
        local choice
        choice=$(herdy_choose "Accent color (pick a different one per machine)" "${labels[@]}")
        accent_name="${choice%% *}"
    fi
    accent_hex="$(herdy_accent_hex_for_name "$accent_name" || true)"
    if [[ -z "$accent_hex" ]]; then
        herdy_warn "Unrecognized accent '$accent_name' — falling back to ${HERDY_ACCENT_NAMES[0]}"
        accent_name="${HERDY_ACCENT_NAMES[0]}"
        accent_hex="${HERDY_ACCENT_HEXES[0]}"
    fi

    sed "s/{{ACCENT}}/$accent_hex/" "$HERDY_ROOT/config/herdr/herdy-custom-theme.toml.tmpl" >> "$config_toml"
    herdy_write_state "HERDY_LAST_ACCENT_NAME" "$accent_name"
    herdy_write_state "HERDY_LAST_ACCENT_HEX" "$accent_hex"

    if herdr config check >/tmp/herdy-config-check.$$ 2>&1; then
        herdy_ok "herdr theme configured (accent: $accent_name, $accent_hex)"
    else
        herdy_warn "herdr config check reported issues:"
        cat /tmp/herdy-config-check.$$ >&2
    fi
    rm -f /tmp/herdy-config-check.$$
}
