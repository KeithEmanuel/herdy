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
    local poppler_pkg imagemagick_pkg
    case "$HERDY_OS" in
        arch)   poppler_pkg="poppler";       imagemagick_pkg="imagemagick" ;;
        debian) poppler_pkg="poppler-utils"; imagemagick_pkg="imagemagick" ;;
        fedora) poppler_pkg="poppler-utils"; imagemagick_pkg="ImageMagick" ;;
        macos)  poppler_pkg="poppler";       imagemagick_pkg="imagemagick" ;;
    esac

    local to_install=()
    pkg_have chafa || to_install+=("chafa")
    pkg_have ffmpegthumbnailer || to_install+=("ffmpegthumbnailer")
    pkg_have file || to_install+=("file")

    if [[ ${#to_install[@]} -gt 0 ]]; then
        pkg_install "${to_install[@]}"
    fi

    # poppler and imagemagick use different binary names than package names
    # (pdftoppm / magick), so check those explicitly instead of pkg_have on
    # the package name.
    pkg_have pdftoppm || pkg_install "$poppler_pkg"
    pkg_have magick || pkg_have convert || pkg_install "$imagemagick_pkg"

    herdy_ok "preview dependencies installed (chafa, ffmpegthumbnailer, poppler, imagemagick)"
}

herdy_configure_yazi() {
    local yazi_conf="$HOME/.config/yazi/yazi.toml"
    mkdir -p "$HOME/.config/yazi"

    if [[ -f "$yazi_conf" ]]; then
        herdy_warn "~/.config/yazi/yazi.toml already exists — backing up to yazi.toml.pre-herdy and overwriting"
        cp "$yazi_conf" "$yazi_conf.pre-herdy"
    fi

    cp "$HERDY_ROOT/config/yazi/yazi.toml" "$yazi_conf"
    herdy_ok "yazi.toml installed (image preview + fullscreen-on-Enter configured)"
}
