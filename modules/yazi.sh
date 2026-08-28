#!/usr/bin/env bash
# Install yazi + image/video/pdf preview deps, and drop in the herdy yazi.toml.
# Sourced by install.sh.
#
# yazi itself, chafa, and ffmpegthumbnailer were confirmed installable this
# session (yazi: Arch `extra/yazi`, Debian trixie main, present on the real
# server; chafa/ffmpegthumbnailer: confirmed present on the real server).
# poppler(-utils)/imagemagick package-name mapping across distros is
# standard but not individually re-verified this session.
#
# Fedora is the exception: `dnf install yazi` does NOT resolve (confirmed
# live against a real fedora:latest/Fedora 44 container — no match in any
# default repo). The `lihaohong/yazi` COPR does provide it, confirmed live
# in the same container — installed cleanly and reports the same version
# (26.5.6) as the real Debian server this repo's yazi.toml came from.
#
# 7zip/jq/fd/ripgrep/fzf are yazi's own upstream-declared optional deps
# (`pacman -Si yazi` lists them directly: archive preview, JSON preview,
# file search, content search, and quick subtree navigation respectively)
# — not scope creep, yazi documents needing them itself. Package names for
# 7zip/jq/ripgrep/fzf are identical across Arch/Debian/Fedora, confirmed
# live on all three. fd is the one exception: Debian's `fd-find` package
# installs the binary as `fdfind`, not `fd` (a long-standing Debian
# packaging collision with an unrelated existing `fd` command) — confirmed
# live on the real server. Symlinked to `fd` in ~/.local/bin so it behaves
# the same as the other two platforms.
#
# miller (binary `mlr`, package `miller`) backs CSV preview. Package name
# confirmed identical across Arch (`man mlr` ships in the Arch repo),
# Debian (confirmed live on the real server), and Homebrew; the Fedora
# name is documented the same way but wasn't independently confirmed live
# this session.

set -euo pipefail

herdy_install_yazi() {
    herdy_step "Installing yazi + preview dependencies"

    if pkg_have yazi; then
        herdy_skip "yazi already installed"
    else
        case "$HERDY_OS" in
            arch)   pkg_install yazi ;;
            debian) pkg_install yazi ;;
            fedora)
                sudo dnf install -y dnf-plugins-core
                sudo dnf copr enable -y lihaohong/yazi
                pkg_install yazi
                ;;
            macos)  brew install yazi ;;
        esac
        herdy_ok "yazi installed"
    fi

    herdy_install_yazi_deps
    herdy_configure_yazi
}

herdy_install_yazi_deps() {
    local poppler_pkg imagemagick_pkg fd_pkg sevenzip_pkg
    case "$HERDY_OS" in
        arch)   poppler_pkg="poppler";       imagemagick_pkg="imagemagick"; fd_pkg="fd";      sevenzip_pkg="7zip" ;;
        debian) poppler_pkg="poppler-utils"; imagemagick_pkg="imagemagick"; fd_pkg="fd-find";  sevenzip_pkg="7zip" ;;
        fedora) poppler_pkg="poppler-utils"; imagemagick_pkg="ImageMagick"; fd_pkg="fd-find";  sevenzip_pkg="7zip" ;;
        macos)  poppler_pkg="poppler";       imagemagick_pkg="imagemagick"; fd_pkg="fd";       sevenzip_pkg="sevenzip" ;;  # sevenzip formula name unverified — no Mac available
    esac

    local to_install=()
    pkg_have chafa || to_install+=("chafa")
    pkg_have ffmpegthumbnailer || to_install+=("ffmpegthumbnailer")
    pkg_have file || to_install+=("file")
    pkg_have jq || to_install+=("jq")
    pkg_have rg || to_install+=("ripgrep")
    pkg_have fzf || to_install+=("fzf")
    pkg_have glow || to_install+=("glow")
    pkg_have mlr || to_install+=("miller")

    if [[ ${#to_install[@]} -gt 0 ]]; then
        pkg_install "${to_install[@]}"
    fi

    # poppler, imagemagick, and 7zip use different binary names than package
    # names (pdftoppm / magick / 7z), so check those explicitly instead of
    # pkg_have on the package name.
    pkg_have pdftoppm || pkg_install "$poppler_pkg"
    pkg_have magick || pkg_have convert || pkg_install "$imagemagick_pkg"
    pkg_have 7z || pkg_install "$sevenzip_pkg"

    herdy_install_fd "$fd_pkg"

    herdy_ok "preview dependencies installed (chafa, ffmpegthumbnailer, poppler, imagemagick, 7zip, jq, fd, ripgrep, fzf, glow, miller)"
}

herdy_install_fd() {
    local fd_pkg="$1"
    pkg_have fd && return 0

    pkg_install "$fd_pkg"
    pkg_have fd && return 0

    # Debian's fd-find package installs the binary as `fdfind`, not `fd`
    # (collides with an unrelated pre-existing `fd` command) — confirmed
    # live. Symlink it so yazi and everything else can just call `fd`.
    if pkg_have fdfind; then
        mkdir -p "$HOME/.local/bin"
        ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
        herdy_ok "fd installed (as fdfind, symlinked to ~/.local/bin/fd — make sure that's on your PATH)"
    fi
}

herdy_configure_yazi() {
    local yazi_conf="$HOME/.config/yazi/yazi.toml"
    mkdir -p "$HOME/.config/yazi"

    if [[ -f "$yazi_conf" ]]; then
        herdy_warn "~/.config/yazi/yazi.toml already exists — backing up to yazi.toml.pre-herdy and overwriting"
        cp "$yazi_conf" "$yazi_conf.pre-herdy"
    fi

    cp "$HERDY_ROOT/config/yazi/yazi.toml" "$yazi_conf"
    if [[ -f "$HERDY_ROOT/config/yazi/keymap.toml" ]]; then
        cp "$HERDY_ROOT/config/yazi/keymap.toml" "$HOME/.config/yazi/keymap.toml"
    fi
    if [[ -f "$HERDY_ROOT/config/yazi/package.toml" ]]; then
        cp "$HERDY_ROOT/config/yazi/package.toml" "$HOME/.config/yazi/package.toml"
        ya pkg install
    fi

    herdy_ok "yazi config + Piper installed (markdown + CSV preview/fullscreen view + e to edit configured)"
}
