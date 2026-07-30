# herdy

An opinionated setup script for a [herdr](https://herdr.dev)-based terminal
environment: terminal emulator + herdr + yazi, themed consistently, with a
distinct accent color per machine so you can tell your panes apart at a
glance when you're SSH'd between them.

The name: **herd**r + **y**azi — the two things this is actually gluing
together.

## Easy vs guided

First prompt is always the mode:

- **Easy** — kitty, the default Nerd Font, a violet herdr accent, and the y()
  function for whatever your current `$SHELL` is. No further prompts.
- **Guided** — choose the terminal (kitty/Ghostty), the Nerd Font name, the
  herdr accent color, and which shell(s) to install `y()` for (multi-select —
  useful if you use more than one shell, or want it available for both bash
  and zsh even if fish is your daily driver).

## What it sets up

- **Terminal emulator** — kitty (recommended) or Ghostty, with a Solarized
  Dark palette, sane defaults (no audio bell, bottom tab bar, generous
  scrollback), and font-size zoom keys rebound to 0.5pt steps instead of
  kitty's default 2pt jumps.
- **herdr** — the terminal workspace manager itself, plus a Solarized Dark
  theme with a per-machine accent color you pick during setup (violet,
  orange, magenta, cyan, blue, green, yellow, or red), so two herdr sessions
  side by side are visually distinguishable.
- **yazi** — the file manager, configured for image preview via kitty's
  graphics protocol (with a chafa-symbols fallback), and full-screen image
  view on Enter.
- **The `y` shell function** — wraps `yazi` so quitting it `cd`s your shell
  to wherever you navigated, instead of leaving you back where you started.
  Installed for fish, bash, and/or zsh — your current `$SHELL` in easy mode,
  or a multi-select of whichever you actually use in guided mode.

herdy never overwrites your existing dotfiles wholesale — it appends
`include`/marker-delimited blocks it can find and skip on re-run, and backs
up anything it *would* clobber (e.g. an existing `yazi.toml`) to
`<file>.pre-herdy` first.

## Platform support

| Platform | Status |
|---|---|
| Arch Linux | **Verified live** this session (the machine this was built on) |
| Debian 13 (trixie) | **Verified live** this session (a real server, herdr/yazi confirmed installed from source repos below) |
| Fedora | Implemented, **not tested** — no Fedora box available. `dnf` package names for `yazi`/`gum` are best-effort guesses; herdr has no known Fedora repo, so it'll prompt you to install manually from herdr.dev |
| macOS | Implemented, **not tested** — no Mac available. Assumes Homebrew; herdr has no known formula, so it'll prompt you to install manually from herdr.dev |
| kitty | **Verified live** — this is what herdy was built and tested against |
| Ghostty | Implemented, **not tested** — config syntax ported from kitty's, not confirmed to render correctly |

If you hit a gap on Fedora, macOS, or Ghostty, the script fails that one
step with a clear message and continues — it won't leave your system in a
half-configured state from a bad guess.

## Where herdr's install methods came from

Not guessed — pulled from two real, already-running machines:

- **Arch**: `herdr-bin` in the AUR (`paru -Ss herdr`)
- **Debian**: the `deb.griffo.io` apt repo (`apt-cache policy herdr` on a
  live server showed `500 https://deb.griffo.io/apt trixie/main`)

## The `[theme.custom]` schema

herdr doesn't document its custom-theme config keys anywhere. This repo's
`config/herdr/herdy-custom-theme.toml.tmpl` uses the 7 keys that actually
exist, found by feeding `herdr config check` a config with ~30 plausible
key names and reading which ones it flagged as unknown:

```
panel_bg, accent, red, green, yellow, blue, surface_dim
```

Only `accent` is varied per machine by the installer; the rest boost
contrast over the stock `solarized` theme.

## Usage

```
git clone <this-repo> ~/projects/herdy
cd ~/projects/herdy
./install.sh
```

It's an interactive TUI (via [gum](https://github.com/charmbracelet/gum),
which it bootstraps itself if missing) — you'll be prompted for a terminal
choice, a Nerd Font name, and an accent color. Safe to re-run; every step
checks for existing state first.

## Layout

```
install.sh          entrypoint — sources lib/ and modules/, runs them in order
lib/os.sh            OS + package-manager detection, pkg_install() abstraction
lib/ui.sh             gum wrappers + self-bootstrap
modules/terminal.sh   kitty/ghostty install + config
modules/herdr.sh      herdr install (per-OS, see above)
modules/yazi.sh       yazi + preview deps (chafa, ffmpegthumbnailer, poppler, imagemagick)
modules/shell.sh      the y() function, per-shell
modules/theme.sh      herdr accent picker + config.toml merge
config/               the actual config files/snippets each module installs
```
