#!/usr/bin/env bash
# Two related but separate features:
#   herdy_setup_ssh_hosts  — write ~/.ssh/config Host shortcuts for
#                             `herdr --remote <alias>` (guided mode only)
#   herdy_offer_clone      — push this whole herdy setup to another
#                             machine over SSH and run it there
#
# herdr already self-installs on a remote it attaches to (confirmed by the
# person this was built for) — so herdy_offer_clone does NOT special-case
# herdr installation, it just runs the normal herdr.sh module remotely like
# everything else, which no-ops if herdr is already present.

set -euo pipefail

herdy_setup_ssh_hosts() {
    herdy_confirm "Set up an SSH shortcut for a herdr --remote target? (writes to ~/.ssh/config)" || return 0

    local ssh_config="$HOME/.ssh/config"
    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"
    touch "$ssh_config"

    while true; do
        local alias_name hostname user
        alias_name=$(gum input --prompt "Alias (e.g. 'garblox', used as: herdr --remote <alias>): ")
        [[ -z "$alias_name" ]] && break

        if grep -qE "^Host[[:space:]]+${alias_name}([[:space:]]|\$)" "$ssh_config" 2>/dev/null; then
            herdy_warn "Host '$alias_name' already exists in $ssh_config — skipping to avoid a conflicting duplicate."
        else
            hostname=$(gum input --prompt "Hostname or IP for $alias_name: ")
            user=$(gum input --prompt "SSH user for $alias_name (blank = your current user): ")

            {
                echo ""
                echo "# >>> herdy: $alias_name >>>"
                echo "Host $alias_name"
                echo "    HostName $hostname"
                [[ -n "$user" ]] && echo "    User $user"
                echo "# <<< herdy: $alias_name <<<"
            } >> "$ssh_config"
            herdy_ok "Added Host '$alias_name' -> $hostname to $ssh_config"
            herdy_ok "Try it: herdr --remote $alias_name"
        fi

        herdy_confirm "Add another?" || break
    done
}

herdy_offer_clone() {
    herdy_confirm "Clone this herdy setup to another machine over SSH?" || return 0

    if ! pkg_have rsync; then
        pkg_install rsync
    fi

    local target
    target=$(gum input --prompt "SSH target (an alias from ~/.ssh/config, or user@host): ")
    [[ -z "$target" ]] && { herdy_warn "No target given — skipping clone."; return 0; }

    if ! ssh -o BatchMode=yes -o ConnectTimeout=5 "$target" true 2>/dev/null; then
        herdy_warn "Couldn't reach '$target' over SSH (key auth required, no password prompts here)."
        herdy_warn "Fix connectivity/auth to $target, then re-run and choose to clone again."
        return 1
    fi

    local avoid_hex="" suggested_accent state_file
    state_file="$(herdy_state_file)"
    if [[ -f "$state_file" ]]; then
        avoid_hex="$(grep '^HERDY_LAST_ACCENT_HEX=' "$state_file" | cut -d= -f2-)"
    fi
    if [[ -n "$avoid_hex" ]]; then
        suggested_accent="$(herdy_next_accent_name_different_from "$avoid_hex")"
    else
        suggested_accent="${HERDY_ACCENT_NAMES[1]}"  # arbitrary non-default fallback
    fi

    herdy_step "Copying herdy to $target:~/herdy"
    rsync -a --delete --exclude='.git' "$HERDY_ROOT/" "$target:~/herdy/"
    herdy_ok "Copied"

    herdy_step "Running herdy on $target (role: server, suggested accent: $suggested_accent)"
    herdy_warn "This hands off to an interactive session over SSH — answer its prompts normally."
    ssh -t "$target" "cd ~/herdy && HERDY_ROLE=server HERDY_DEFAULT_ACCENT='$suggested_accent' HERDY_IS_CLONE_TARGET=1 ./install.sh"
}
