#!/usr/bin/env bash
# Headless X11 clipboard bridge for servers reached only via `herdr --remote`.
#
# Root cause (found live, on the real reference server, via a genuine bug
# report — image paste over herdr --remote wasn't working): Claude Code's
# own Ctrl+V paste handling shells out to xclip to read the system
# clipboard, and xclip requires a live X11 $DISPLAY to connect to. A
# headless server has no X server at all, so xclip fails with "Can't open
# display", silently breaking paste — herdr's own remote clipboard bridge
# depends on the same X11 path on the remote end. A fake, tiny Xvfb display
# gives xclip something to connect to; nothing is ever actually rendered to
# it, it just exists so X11 selection semantics (which is how clipboard data
# actually gets held/read) have a server to live on.
#
# The unit file and environment.d drop-in here are copied verbatim from the
# real, already-running fix on that reference server — not reinvented. It's
# more involved than a naive `Xvfb :99 &`: stale-lock cleanup so a crashed
# Xvfb doesn't wedge every future start, `-noreset` so the clipboard doesn't
# empty itself between an xclip write and the next read, and socket-gated
# readiness since Xvfb has no startup protocol systemd can watch natively.
#
# Server role + Linux only — macOS has native clipboard access, no X11
# needed, and this entire problem is specific to headless boxes with no
# session of any kind.
#
# Verified end-to-end (packages install, unit content, environment.d
# scoping) against the real reference server. The bash/zsh login-shell
# export path (~/.bash_profile, ~/.zprofile) is a best-effort port of the
# fish path — only fish was actually exercised live, since that's the real
# server's shell.

set -euo pipefail

HERDY_XVFB_DISPLAY=":99"

herdy_install_virtual_display() {
    [[ "$HERDY_OS" == "macos" ]] && return 0
    [[ "${HERDY_ROLE:-desktop}" != "server" ]] && return 0

    herdy_step "Setting up a virtual X display (headless clipboard bridge for xclip)"

    if systemctl --user is-active --quiet xvfb.service 2>/dev/null; then
        herdy_skip "xvfb.service already active — leaving it alone"
        herdy_check_virtual_display
        return 0
    fi

    local xvfb_pkg
    case "$HERDY_OS" in
        arch)   xvfb_pkg="xorg-server-xvfb" ;;
        debian) xvfb_pkg="xvfb" ;;
        fedora) xvfb_pkg="xorg-x11-server-Xvfb" ;;
    esac
    pkg_install "$xvfb_pkg" xclip

    mkdir -p "$HOME/.config/systemd/user" "$HOME/.config/environment.d"
    cp "$HERDY_ROOT/config/display/xvfb.service" "$HOME/.config/systemd/user/xvfb.service"
    cp "$HERDY_ROOT/config/display/herdy-display.conf" "$HOME/.config/environment.d/herdy-display.conf"

    herdy_export_display_for_shells

    systemctl --user daemon-reload
    systemctl --user enable --now xvfb.service

    if ! loginctl enable-linger "$USER" 2>/dev/null; then
        sudo loginctl enable-linger "$USER"
    fi
    herdy_ok "xvfb.service enabled + started, linger enabled (survives logout/reboot)"

    herdy_check_virtual_display
}

herdy_export_display_for_shells() {
    local s
    for s in $(herdy_detect_shells 2>/dev/null || true); do
        case "$s" in
            fish)
                fish -c "set -Ux DISPLAY $HERDY_XVFB_DISPLAY" 2>/dev/null
                herdy_ok "DISPLAY=$HERDY_XVFB_DISPLAY set as a fish universal variable"
                ;;
            bash) herdy_export_display_rc "$HOME/.bash_profile" ;;
            zsh)  herdy_export_display_rc "$HOME/.zprofile" ;;
        esac
    done
}

herdy_export_display_rc() {
    local rc="$1"
    local marker="# >>> herdy DISPLAY export >>>"
    touch "$rc"
    if grep -qF "$marker" "$rc" 2>/dev/null; then
        herdy_skip "DISPLAY export already present in $rc"
        return 0
    fi
    {
        echo ""
        echo "$marker"
        echo "export DISPLAY=$HERDY_XVFB_DISPLAY"
        echo "# <<< herdy DISPLAY export <<<"
    } >> "$rc"
    herdy_ok "DISPLAY=$HERDY_XVFB_DISPLAY exported in $rc"
}

herdy_check_virtual_display() {
    herdy_step "Checking the virtual display"
    local ok=1

    if systemctl --user is-active --quiet xvfb.service 2>/dev/null; then
        herdy_ok "xvfb.service is active"
    else
        herdy_warn "xvfb.service is NOT active"
        ok=0
    fi

    if [[ "$(loginctl show-user "$USER" -p Linger --value 2>/dev/null)" == "yes" ]]; then
        herdy_ok "linger enabled for $USER (survives logout)"
    else
        herdy_warn "linger NOT enabled for $USER — xvfb.service may stop when you log out"
        ok=0
    fi

    local xclip_output
    xclip_output=$(DISPLAY="$HERDY_XVFB_DISPLAY" xclip -selection clipboard -t TARGETS -o 2>&1 >/dev/null || true)
    if echo "$xclip_output" | grep -qi "can't open display\|cannot open display"; then
        herdy_warn "xclip cannot connect to DISPLAY=$HERDY_XVFB_DISPLAY — clipboard bridge is broken"
        ok=0
    else
        herdy_ok "xclip connects to DISPLAY=$HERDY_XVFB_DISPLAY (clipboard bridge is live)"
    fi

    if [[ $ok -eq 1 ]]; then
        herdy_ok "Virtual display check passed"
    else
        herdy_warn "Virtual display check found issues — see above"
    fi
    return $((1 - ok))
}
