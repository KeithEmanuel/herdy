#!/usr/bin/env bash
set -uo pipefail
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HERDY_ROOT="$(cd "$TESTS_DIR/.." && pwd)"
export HERDY_ROOT
source "$TESTS_DIR/helpers.sh"
source "$HERDY_ROOT/lib/os.sh"
source "$HERDY_ROOT/modules/theme.sh"
source "$HERDY_ROOT/modules/remote.sh"
set +e  # sourced modules set -e; undo it, see helpers.sh header

# --- SSH host writer: add one, then confirm idempotency on re-run ---
tmp="$(herdy_test_tmpdir)"
(
    HOME="$tmp"
    call_count=0
    herdy_confirm() { call_count=$((call_count + 1)); [[ $call_count -eq 1 ]]; }  # yes once, no thereafter
    gum() {
        shift
        case "$*" in
            *Alias*)    echo "testbox" ;;
            *Hostname*) echo "10.0.0.5" ;;
            *"SSH user"*) echo "keith" ;;
        esac
    }
    herdy_setup_ssh_hosts
)
assert_file_contains "ssh hosts: Host block written" "$tmp/.ssh/config" "Host testbox"
assert_file_contains "ssh hosts: HostName written" "$tmp/.ssh/config" "HostName 10.0.0.5"
assert_file_contains "ssh hosts: User written" "$tmp/.ssh/config" "User keith"

(
    HOME="$tmp"
    herdy_confirm() { [[ "$1" != "Add another?" ]]; }  # yes to start, no to "add another" (else this loops forever)
    gum() { shift; case "$*" in *Alias*) echo "testbox" ;; esac; }
    herdy_setup_ssh_hosts
)
assert_line_count "ssh hosts: re-adding the same alias doesn't duplicate the Host block" "$tmp/.ssh/config" "^Host testbox" 1
rm -rf "$tmp"

# --- clone flow: fails safe (no rsync attempted) against an unreachable target ---
tmp="$(herdy_test_tmpdir)"
(
    HOME="$tmp"
    herdy_confirm() { return 0; }
    gum() { shift; echo "definitely-not-a-real-host-xyz123"; }
    pkg_have() { [[ "$1" == "rsync" ]] && return 0; command -v "$1" >/dev/null 2>&1; }
    rsync() { echo "RSYNC SHOULD NOT HAVE RUN" >&2; exit 1; }
    ssh() { return 255; }  # simulates unreachable
    herdy_offer_clone
)
result=$?
assert_eq "clone: unreachable target returns non-zero rather than hanging" "1" "$result"
rm -rf "$tmp"

# --- clone flow: accent avoidance + command construction, target reachable ---
tmp="$(herdy_test_tmpdir)"
mkdir -p "$tmp/.config/herdy"
{ echo "HERDY_LAST_ACCENT_NAME=violet"; echo "HERDY_LAST_ACCENT_HEX=#6c71c4"; } > "$tmp/.config/herdy/state"
captured_ssh_cmd=""
(
    HOME="$tmp"
    herdy_confirm() { return 0; }
    gum() { shift; echo "myserver"; }
    pkg_have() { [[ "$1" == "rsync" ]] && return 0; command -v "$1" >/dev/null 2>&1; }
    ssh() { [[ "$1" == "-o" ]] && return 0; echo "$*" > "$HOME/.ssh-cmd-captured"; }
    rsync() { :; }
    herdy_offer_clone
)
captured="$(cat "$tmp/.ssh-cmd-captured" 2>/dev/null || true)"
assert_contains "clone: suggests a different accent than the one just used (violet -> not violet)" "$captured" "HERDY_DEFAULT_ACCENT='orange'"
assert_contains "clone: presets server role for the remote run" "$captured" "HERDY_ROLE=server"
assert_contains "clone: marks the remote run as a clone target (no nested clone offers)" "$captured" "HERDY_IS_CLONE_TARGET=1"
rm -rf "$tmp"

herdy_test_summary_and_exit
