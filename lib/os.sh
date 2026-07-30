#!/usr/bin/env bash
# OS / package-manager detection. Sourced by install.sh — not run directly.
#
# Sets:
#   HERDY_OS          "arch" | "debian" | "fedora" | "macos"
#   HERDY_PKG_MANAGER  "pacman" | "apt" | "dnf" | "brew"
# Provides:
#   pkg_install <generic-name> [<generic-name> ...]
#   pkg_have <binary-name>

set -euo pipefail

herdy_detect_os() {
    if [[ "$(uname -s)" == "Darwin" ]]; then
        HERDY_OS="macos"
        HERDY_PKG_MANAGER="brew"
        return
    fi

    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        source /etc/os-release
        case "${ID:-}:${ID_LIKE:-}" in
            arch:* | *:*arch*)
                HERDY_OS="arch"
                HERDY_PKG_MANAGER="pacman"
                return
                ;;
            debian:* | *:*debian* | ubuntu:*)
                HERDY_OS="debian"
                HERDY_PKG_MANAGER="apt"
                return
                ;;
            fedora:* | *:*fedora* | rhel:* | *:*rhel*)
                HERDY_OS="fedora"
                HERDY_PKG_MANAGER="dnf"
                return
                ;;
        esac
    fi

    echo "herdy: could not detect a supported OS (checked /etc/os-release and uname)." >&2
    echo "herdy supports Arch, Debian, Fedora, and macOS." >&2
    exit 1
}

# pkg_install accepts GENERIC package names and maps them to the current
# distro's actual package name via the case statement in each caller, OR
# (for names that are identical everywhere, the common case) just installs
# the name as-is. Callers that need per-distro name mapping should map
# before calling this — see modules/yazi.sh for an example.
pkg_install() {
    local pkgs=("$@")
    [[ ${#pkgs[@]} -eq 0 ]] && return 0

    case "$HERDY_PKG_MANAGER" in
        pacman)
            sudo pacman -S --needed --noconfirm "${pkgs[@]}"
            ;;
        apt)
            sudo apt-get update -qq
            sudo apt-get install -y "${pkgs[@]}"
            ;;
        dnf)
            sudo dnf install -y "${pkgs[@]}"
            ;;
        brew)
            brew install "${pkgs[@]}"
            ;;
        *)
            echo "herdy: no package manager detected, cannot install: ${pkgs[*]}" >&2
            return 1
            ;;
    esac
}

pkg_have() {
    command -v "$1" >/dev/null 2>&1
}

herdy_detect_os
