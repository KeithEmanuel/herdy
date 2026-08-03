#!/usr/bin/env bash
# Installs a coding-harness-facing description of this machine's dev
# environment — the agent should know what it's working with, not just
# the human. Guided mode only (like SSH host setup): writing into a
# specific AI tool's config directory is more invasive than an
# `include` line in kitty.conf, and easy mode shouldn't assume every
# herdy user's harness.
#
# The content (config/agent/dev-env.md.tmpl) documents herdr's live
# JSON-RPC socket API for agent coordination — verified live this
# session, not speculative: `ping`, `workspace.list`, and `agent.list`
# were all called against a real running herdr server over
# $HERDR_SOCKET_PATH and returned real data (agent.list even showed the
# session that was verifying it, plus a sibling agent pane).
#
# Three harnesses (Claude Code, pi, Codex) all use the exact same
# SKILL.md convention — YAML frontmatter (name/description) + markdown
# body, directory name matching the `name` field — just at different
# base paths. Confirmed live, not assumed: Claude's from this project's
# own earlier work; pi's by reading its actual shipped source
# (core/skills.js, which resolves user skills to
# join(getAgentDir(), "skills") = ~/.pi/agent/skills); Codex's from a
# real ~/.codex/skills/.system/ directory already on this machine plus
# its own bundled skill-installer skill, whose description literally
# says "Install Codex skills into $CODEX_HOME/skills" ($CODEX_HOME
# defaults to ~/.codex). "Other harness" remains the generic catch-all
# (a plain file, no frontmatter) for anything outside this pattern.

set -euo pipefail

HERDY_SKILL_HARNESS_LABELS=(claude pi codex)
HERDY_SKILL_HARNESS_NAMES=("Claude Code" "pi" "Codex CLI")

# A function, not a frozen array: HERDY_SKILL_HARNESS_DIRS as a plain
# array would bake in whatever $HOME was at module-source time, not at
# call time — a real bug caught live, where a test overriding HOME in a
# subshell still wrote to the real, non-sandboxed ~/.claude, ~/.pi, and
# ~/.codex because the array had already resolved $HOME before the
# override ever took effect.
herdy_skill_harness_dir() {
    case "$1" in
        claude) echo "$HOME/.claude/skills" ;;
        pi)     echo "$HOME/.pi/agent/skills" ;;
        codex)  echo "$HOME/.codex/skills" ;;
    esac
}

herdy_install_agent_skill() {
    local labels=() i
    for i in "${!HERDY_SKILL_HARNESS_LABELS[@]}"; do
        labels+=("${HERDY_SKILL_HARNESS_NAMES[$i]} — installs a Skill")
    done
    labels+=("Other harness — plain markdown file for any tool")

    local chosen=()
    while IFS= read -r c; do [[ -n "$c" ]] && chosen+=("$c"); done < <(
        herdy_choose_multi "Install agent skill(s)? (space to toggle, enter to confirm; none = skip)" "" \
            "${labels[@]}"
    )

    if [[ ${#chosen[@]} -eq 0 ]]; then
        herdy_skip "Agent skill setup skipped"
        return 0
    fi

    local c matched
    for c in "${chosen[@]}"; do
        matched=0
        for i in "${!HERDY_SKILL_HARNESS_LABELS[@]}"; do
            if [[ "$c" == "${HERDY_SKILL_HARNESS_NAMES[$i]}"* ]]; then
                herdy_write_agent_skill "${HERDY_SKILL_HARNESS_LABELS[$i]}"
                matched=1
                break
            fi
        done
        [[ $matched -eq 0 ]] && herdy_write_agent_skill "generic"
    done
}

herdy_detect_machine_info() {
    # hostnamectl chassis correctly reports "laptop" on this project's
    # laptop and "desktop" on the real reference server's actual tower
    # hardware (confirmed live on both) — deliberately a different axis
    # from herdy's own "role" (usage pattern: desktop/server), which is
    # why the template calls that out explicitly. Fails cleanly inside
    # containers (no systemd PID 1) with a fallback rather than erroring
    # — confirmed live in a Fedora Docker container.
    HERDY_AGENT_HOSTNAME="$(hostname 2>/dev/null || echo unknown)"

    if [[ "$HERDY_OS" == "macos" ]]; then
        # No hostnamectl on macOS. Best-effort model-name guess —
        # unverified, no Mac available to test against.
        HERDY_AGENT_OS_PRETTY="macOS $(sw_vers -productVersion 2>/dev/null || echo unknown)"
        local model
        model="$(sysctl -n hw.model 2>/dev/null || echo "")"
        case "$model" in
            MacBook*) HERDY_AGENT_CHASSIS="laptop" ;;
            "")       HERDY_AGENT_CHASSIS="unknown" ;;
            *)        HERDY_AGENT_CHASSIS="desktop" ;;
        esac
        HERDY_AGENT_DESKTOP_ENV="Aqua (macOS)"
        HERDY_AGENT_DISPLAY_SERVER="N/A (macOS)"
    else
        HERDY_AGENT_OS_PRETTY="$(grep '^PRETTY_NAME=' /etc/os-release 2>/dev/null | cut -d= -f2- | tr -d '"')"
        [[ -z "$HERDY_AGENT_OS_PRETTY" ]] && HERDY_AGENT_OS_PRETTY="unknown"
        HERDY_AGENT_CHASSIS="$(hostnamectl chassis 2>/dev/null)"
        [[ -z "$HERDY_AGENT_CHASSIS" ]] && HERDY_AGENT_CHASSIS="unknown (hostnamectl unavailable — expected in containers)"
        HERDY_AGENT_DESKTOP_ENV="${XDG_CURRENT_DESKTOP:-none (headless/no graphical session)}"
        HERDY_AGENT_DISPLAY_SERVER="${XDG_SESSION_TYPE:-unknown}"
    fi
}

herdy_render_agent_doc() {
    # herdy_render_agent_doc <frontmatter-string> -> renders to stdout
    local frontmatter="$1"
    local role_desc editor_note accent_name

    herdy_detect_machine_info

    case "${HERDY_ROLE:-desktop}" in
        server) role_desc="a headless server, reached only via herdr --remote from another machine" ;;
        *)      role_desc="a desktop machine with a terminal emulator (kitty/ghostty) attached" ;;
    esac

    local state_file editor accent_name
    state_file="$(herdy_state_file 2>/dev/null || echo "$HOME/.config/herdy/state")"
    editor="$HERDY_DEFAULT_EDITOR"
    accent_name="unset"
    if [[ -f "$state_file" ]]; then
        local from_state
        from_state="$(grep '^HERDY_LAST_EDITOR=' "$state_file" 2>/dev/null | cut -d= -f2-)"
        [[ -n "$from_state" ]] && editor="$from_state"
        from_state="$(grep '^HERDY_LAST_ACCENT_NAME=' "$state_file" 2>/dev/null | cut -d= -f2-)"
        [[ -n "$from_state" ]] && accent_name="$from_state"
    fi

    if [[ "$editor" == "$HERDY_DEFAULT_EDITOR" ]]; then
        editor_note=" Simple and non-modal (Ctrl+S save, Ctrl+Q quit) — this environment defaults to it since an agent does most of the actual editing; a human mostly reviews/spot-fixes rather than typing code by hand all day."
    else
        editor_note=""
    fi

    # Frontmatter is prepended directly rather than substituted via sed:
    # sed's s/// can't cleanly handle a multi-line YAML block as the
    # replacement text (confirmed — "unterminated 's' command").
    [[ -n "$frontmatter" ]] && printf '%s\n\n' "$frontmatter"

    sed \
        -e "s|{{ROLE}}|${HERDY_ROLE:-desktop}|" \
        -e "s|{{ROLE_DESCRIPTION}}|$role_desc|" \
        -e "s|{{ACCENT_NAME}}|$accent_name|" \
        -e "s|{{EDITOR}}|$editor|" \
        -e "s|{{EDITOR_NOTE}}|$editor_note|" \
        -e "s|{{HOSTNAME}}|$HERDY_AGENT_HOSTNAME|" \
        -e "s|{{OS_PRETTY}}|$HERDY_AGENT_OS_PRETTY|" \
        -e "s|{{CHASSIS}}|$HERDY_AGENT_CHASSIS|" \
        -e "s|{{DESKTOP_ENV}}|$HERDY_AGENT_DESKTOP_ENV|" \
        -e "s|{{DISPLAY_SERVER}}|$HERDY_AGENT_DISPLAY_SERVER|" \
        "$HERDY_ROOT/config/agent/dev-env.md.tmpl"
}

herdy_skill_frontmatter() {
    echo '---
name: dev-env
description: Describes this machine'"'"'s dev environment (file manager, editor, git tools) and how to use the terminal workspace manager'"'"'s live JSON-RPC socket API to inspect or coordinate with sibling agent panes. Load when editing files, working with git, or when awareness of other running agents would help.
---'
}

herdy_write_agent_skill() {
    local harness="$1" target frontmatter skills_dir=""

    skills_dir="$(herdy_skill_harness_dir "$harness")"

    if [[ -n "$skills_dir" ]]; then
        target="$skills_dir/dev-env/SKILL.md"
        frontmatter="$(herdy_skill_frontmatter)"
    else
        target="$HOME/.config/herdy/dev-env.md"
        frontmatter=""
    fi

    mkdir -p "$(dirname "$target")"
    if [[ -f "$target" ]]; then
        herdy_warn "$target already exists — backing up to $(basename "$target").pre-herdy and overwriting"
        cp "$target" "$target.pre-herdy"
    fi

    herdy_render_agent_doc "$frontmatter" > "$target"
    herdy_ok "Agent dev-env doc written to $target"
    [[ "$harness" == "generic" ]] && herdy_ok "Point your harness's context/rules mechanism at this file"
}
