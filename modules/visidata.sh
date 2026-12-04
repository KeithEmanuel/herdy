#!/usr/bin/env bash
# Optional standalone tabular data viewer; Yazi's preview tools are separate.

set -euo pipefail

herdy_install_visidata() {
    [[ "${HERDY_MODE:-guided}" == "guided" ]] || return 0

    if pkg_have visidata; then
        herdy_skip "VisiData already available as visidata"
        return 0
    fi

    local choice
    if ! choice=$(herdy_choose "Install VisiData for interactive data viewing?" "Skip" "Install VisiData") ||
        [[ "$choice" != "Install VisiData" ]]; then
        return 0
    fi

    # Use the configured package sources only. Availability varies by platform.
    if pkg_install visidata && pkg_have visidata; then
        herdy_ok "VisiData installed (run visidata <file>)"
    else
        herdy_warn "Optional VisiData setup did not provide visidata on PATH; continuing without it."
    fi
}
