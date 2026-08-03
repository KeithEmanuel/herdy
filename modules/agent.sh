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

set -euo pipefail

herdy_install_agent_skill() {
    local choice
    choice=$(herdy_choose "Install an agent-facing description of this dev environment? (so your coding agent knows what tools/API are available, not just you)" \
        "Claude Code (installs a Skill)" \
        "Other harness (writes a plain markdown file you can point any harness at)" \
        "Skip")

    case "$choice" in
        Claude*) herdy_write_agent_skill "claude" ;;
        Other*)  herdy_write_agent_skill "generic" ;;
        Skip*)   herdy_skip "Agent skill setup skipped" ;;
    esac
}

herdy_render_agent_doc() {
    # herdy_render_agent_doc <frontmatter-string> -> renders to stdout
    local frontmatter="$1"
    local role_desc editor_note accent_name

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
        "$HERDY_ROOT/config/agent/dev-env.md.tmpl"
}

herdy_write_agent_skill() {
    local harness="$1" target frontmatter

    if [[ "$harness" == "claude" ]]; then
        target="$HOME/.claude/skills/dev-env/SKILL.md"
        frontmatter='---
name: dev-env
description: Describes this machine'"'"'s dev environment (file manager, editor, git tools) and how to use the terminal workspace manager'"'"'s live JSON-RPC socket API to inspect or coordinate with sibling agent panes. Load when editing files, working with git, or when awareness of other running agents would help.
---'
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
