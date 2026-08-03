# herdy

An opinionated setup script for a [herdr](https://herdr.dev)-based terminal
dev environment — think "VS Code replacement, agent-first": terminal
emulator + herdr + yazi (file explorer) + an editor + git/diff tooling,
themed consistently, with a distinct accent color per machine so you can
tell your panes apart at a glance when you're SSH'd between them.

"Agent-first" shapes a couple of real decisions here, not just a tagline:
the default editor is `micro` rather than a fully powered-up Neovim/Helix
setup, because the assumption is an AI coding agent (Claude Code or
similar, running inside a herdr pane) is doing most of the actual typing —
a human mostly reviews and spot-fixes, which doesn't need LSP/autocomplete
nearly as much as a human writing code by hand all day would.

The name: **herd**r + **y**azi — the two things this is actually gluing
together.

New to this as a daily driver? [`workshop/`](workshop/) is a 5-module
read-through covering the actual VS Code-replacement workflow — panes and
tabs, the file browser, editing/git, remote work, and working alongside a
coding agent. Every keybinding in it is pulled from the real defaults
(herdr's own `--default-config`, yazi's actual shipped keymap source),
not written from memory.

## Easy vs guided

First prompt is always the mode:

- **Easy** — kitty, the default Nerd Font, `micro` as the editor, a violet
  herdr accent, and the y() function for whatever your current `$SHELL` is.
  No further prompts.
- **Guided** — choose the terminal (kitty/Ghostty), the Nerd Font (a
  curated picker of favorites, or type any other name), the editor
  (`micro`/vim/neovim/helix), the herdr accent color, which
  shell(s) to install `y()` for (multi-select — useful if you use more than
  one shell, or want it available for both bash and zsh even if fish is
  your daily driver), and whether to install an agent-facing skill (below).

## What it sets up

- **Terminal emulator** — kitty (recommended) or Ghostty, with a Solarized
  Dark palette, sane defaults (no audio bell, bottom tab bar, generous
  scrollback), and font-size zoom keys rebound to 0.5pt steps instead of
  kitty's default 2pt jumps.
- **The font** — actually installed, not just referenced. This was an
  unstated assumption from early in the project: `kitty.conf` set
  `font_family` from the start, but herdy never installed anything — it
  only "worked" because the font predated herdy on both reference
  machines (same pattern as the `kitty_graphics`/`micro`/`git` gaps
  below). Default is `RobotoMono Nerd Font Mono`; guided mode gets a
  picker (`modules/terminal.sh`'s `herdy_pick_font`) with 7 curated
  favorites (MesloLGM, Source Code Pro, JetBrains Mono, Fira Code, Hack,
  Cascadia Code, Comic Shanns Mono) plus a "Custom" option for anything
  else, which — like before — is your own responsibility to have
  installed already, since herdy has no source to fetch an arbitrary
  font from. Every curated entry is auto-installed the same way
  regardless of pick: downloaded from
  [nerd-fonts' GitHub release](https://github.com/ryanoasis/nerd-fonts),
  since none of them have clean distro packages on Debian or Fedora.

  Two real naming gotchas this caught, both confirmed live via `fc-scan`
  on the actual downloaded font files rather than assumed from filename
  conventions: nerd-fonts renames its patched Source Code Pro to "Sauce
  Code Pro" internally, and its patched Cascadia Code to "Caskaydia
  Cove" — both presumably to distance the heavily-modified/patched font
  from the original's trademark. Typing either "obvious" name into
  `kitty.conf` by hand would silently match nothing. Comic Shanns Mono
  also ships as `.otf`, not `.ttf`, unlike every other entry.

  Detection is a direct filesystem check rather than `fc-list`, after
  finding a real bug where `find`/`fc-list` cache/exit-status quirks
  could cause a false "not installed" and trigger a needless ~100MB+
  re-download on an already-correctly-configured machine. The picker's
  install step also had to route its status output through stderr
  specifically — the function's return value (the chosen font name) is
  captured via `$(herdy_pick_font)`, and without that separation the
  install messages would corrupt the captured value.
- **herdr** — the terminal workspace manager itself, plus a Solarized Dark
  theme with a per-machine accent color you pick during setup (violet,
  orange, magenta, cyan, blue, green, yellow, or red), so two herdr sessions
  side by side are visually distinguishable.
- **yazi** — the file manager, configured for image preview via kitty's
  graphics protocol (with a chafa-symbols fallback), and full-screen image
  view on Enter. Plus its own upstream-declared optional dependencies —
  `7zip` (archive preview), `jq` (JSON preview), `fd` (file search),
  `ripgrep` (content search), `fzf` (quick subtree jump) — confirmed as
  the correct package names live across Arch/Debian/Fedora, with a
  symlink workaround for Debian's `fd-find` package installing its binary
  as `fdfind` instead of `fd`.
- **The `y` shell function** — wraps `yazi` so quitting it `cd`s your shell
  to wherever you navigated, instead of leaving you back where you started.
  Installed for fish, bash, and/or zsh — your current `$SHELL` in easy mode,
  or a multi-select of whichever you actually use in guided mode.
- **An editor** — `micro` by default (no prompt in easy mode); guided mode
  offers vim/neovim/helix instead. If you pick something other than
  `micro`, `$EDITOR` gets exported (fish universal variable, or
  `~/.bash_profile`/`~/.zprofile` for bash/zsh) so yazi's edit keybinding
  (which falls back to `${EDITOR:-micro}`) picks it up. Previously this was
  an unstated assumption — it only worked because `micro` happened to
  already be on both reference machines from before herdy existed, not
  because herdy ever installed it.
- **git tools** — `lazygit` bound to `prefix+alt+g` as a herdr popup (the
  pattern herdr's own `--default-config` output uses as its example
  command, not an arbitrary pick), plus `git-delta` configured as git's
  diff pager. This is the actual "diffs / source control panel" gap for
  the VS Code-replacement framing — didn't exist anywhere before. Fedora
  needs the `atim/lazygit` COPR (no repo package there), confirmed live.
- **`[experimental] kitty_graphics = true`** — herdr defaults this to
  `false`; without it, yazi's image preview silently doesn't render over
  `herdr --remote`. herdy sets it explicitly (only if you don't already
  have an `[experimental]` section — see "Known gaps" below).
- **Clipboard tooling** (`wl-clipboard` on Wayland, `xclip` on X11) — needed
  for herdr's built-in `ctrl+v` remote image paste to read your clipboard at
  all. Desktop role only; skipped on servers, skipped on macOS (native
  clipboard access, no package needed).

## Desktop vs server role

Guided mode asks a second question after Easy/Guided: is this machine a
**desktop** (gets the terminal emulator + clipboard tooling) or a **server**
(headless — skips both, since you'll only ever reach it via
`herdr --remote`)? Easy mode always assumes desktop, except when invoked by
the clone flow below, which sets it automatically.

## Remote setup

Two separate, opt-in features, both in `modules/remote.sh`:

- **SSH host shortcuts** (guided mode only) — prompts for an alias,
  hostname, and user, and writes a marker-delimited `Host` block to
  `~/.ssh/config`, so `herdr --remote <alias>` works without typing a full
  `user@host` every time. Re-running skips any alias that already exists
  rather than creating a conflicting duplicate.
- **Clone this setup to another machine** — offered at the end of every run
  (easy or guided), regardless of whether you set up an SSH shortcut.
  Checks the target is reachable over SSH first (key auth, no password
  prompts — fails with a clear message rather than hanging), then `rsync`s
  this repo to `~/herdy` on the target and runs `./install.sh` there live
  over `ssh -t` (a real interactive session — you answer its prompts same
  as a local run). It presets `HERDY_ROLE=server` and suggests a different
  accent color than the one this machine just picked (tracked in
  `~/.config/herdy/state`), so the two machines stay visually distinct by
  default. It does **not** special-case installing herdr on the remote —
  herdr already self-installs the first time you attach to a new remote, so
  herdy's normal herdr.sh module (which no-ops if herdr is already present)
  is all that's needed either way.

## Agent skill (guided mode)

The environment is agent-first — the coding agent should know what it's
working with, not just the human. Guided mode offers to install an
agent-facing description of the machine (`modules/agent.sh`), and it's a
multi-select — pick both if you want them:

- **Claude Code, pi, and Codex CLI** — all three use the exact same
  `SKILL.md` convention (YAML frontmatter + markdown, directory name
  matching the `name:` field), just at different base paths, confirmed
  live for each rather than assumed: Claude's from this project's own
  earlier work; pi's by reading pi's actual shipped source
  (`core/skills.js`, which resolves user skills to
  `~/.pi/agent/skills`); Codex's from a real
  `~/.codex/skills/.system/` directory already on the reference machine,
  plus Codex's own bundled `skill-installer` skill, whose description
  literally says *"Install Codex skills into `$CODEX_HOME/skills`"*
  (`$CODEX_HOME` defaults to `~/.codex`). All three get byte-identical
  content — only the target path differs.
- **Other harness** — writes a plain markdown file to
  `~/.config/herdy/dev-env.md` you can point any harness's context/rules
  mechanism at, for anything outside the SKILL.md pattern.
- It's a multi-select — pick as many as apply. Selecting none skips it
  entirely. (This step doesn't run in easy mode at all — writing into a
  specific AI tool's config directory is more invasive than an `include`
  line in kitty.conf, and easy mode shouldn't assume every herdy user's
  harness.)

The doc identifies the machine itself, not just the tools on it: hostname,
OS (`PRETTY_NAME` from `/etc/os-release`), physical chassis type
(`hostnamectl chassis` — laptop/desktop/etc., confirmed live to correctly
report "laptop" on this project's actual laptop and "desktop" on the real
reference server's actual tower hardware, a deliberately different axis
from herdy's own desktop/server *role*: a repurposed desktop tower can
still be a headless "server"-role machine), desktop environment
(`$XDG_CURRENT_DESKTOP`), and display server (`$XDG_SESSION_TYPE` —
relevant since it's the same variable this whole setup's clipboard
tooling already keys off). All of it degrades gracefully rather than
rendering blank or broken when unavailable — confirmed live: `hostnamectl`
fails cleanly inside a container (no systemd PID 1), and a headless
machine with no `$XDG_CURRENT_DESKTOP` renders an explicit "none
(headless/no graphical session)" rather than an empty field.

The content also covers the installed tools (yazi, the actual chosen editor,
lazygit/delta) and, more importantly, **herdr's live JSON-RPC socket
API** for agent coordination — this isn't a guess at what might be
possible, it's verified live against a real running herdr server this
session:

```
echo '{"id":"1","method":"ping","params":{}}' | socat - UNIX-CONNECT:"$HERDR_SOCKET_PATH"
# -> {"id":"1","result":{"type":"pong","version":"0.7.5","protocol":17,...}}
```

`agent.list` was also verified live and returned real session data —
including the very session that was testing it, plus a sibling agent pane
running at the same time. The skill documents the useful methods this
unlocks: `agent.list`/`agent.read`/`agent.prompt`/`agent.send_keys`/
`agent.wait` for seeing and coordinating with sibling agent panes,
`pane.split`/`pane.read`/`pane.send_text` for scratch panes, and
`workspace.list`/`tab.list`/`worktree.list` for enumerating what's open.
Full method list: `herdr api schema --json`.

The doc is regenerated with live values each run (accent color, actual
chosen editor, desktop/server role) — re-running backs up a differing
prior version rather than silently discarding it, same as `yazi.toml`.

## Headless clipboard bridge (server role)

Bug found live, in production: image paste over `herdr --remote` wasn't
working on a real headless server. Root cause — Claude Code's own Ctrl+V
paste handling (and herdr's remote clipboard bridge) shells out to `xclip`
on the remote end, and `xclip` needs a live X11 `$DISPLAY` to connect to. A
headless box has no X server at all, so it fails with `Can't open display`.

`modules/display.sh` fixes this for server-role machines (Linux only — not
applicable on macOS): installs `Xvfb` + `xclip`, and sets up a tiny fake
`:99` display purely so X11 selection semantics have somewhere to live —
nothing is ever actually rendered to it. This isn't a naive `Xvfb :99 &`;
the systemd `--user` unit (`config/display/xvfb.service`) is copied
verbatim from the real validated fix, not reinvented, and handles:
stale-lock cleanup (so a crashed Xvfb doesn't wedge every future restart),
`-noreset` (so the clipboard doesn't empty itself between an xclip write
and the next read), and socket-gated readiness (Xvfb has no startup
protocol systemd can watch natively). `loginctl enable-linger` makes it
survive logout without needing systemd's system-wide services.

`$DISPLAY` needs to reach both systemd `--user` services (via an
`environment.d` drop-in) *and* interactive SSH shells, which bypass the
systemd user manager entirely — herdy sets it as a fish universal variable
for fish, or exports it from `~/.bash_profile`/`~/.zprofile` for bash/zsh.
Only the fish path is verified against a live machine; the real reference
server's shell is fish. bash/zsh are a faithful port, not independently
tested.

After setup, `herdy_check_virtual_display` (in the same module) verifies
three things and reports pass/fail on each: `xvfb.service` is active,
linger is enabled, and `xclip -t TARGETS -o` doesn't report `Can't open
display` (it's expected to still report `target TARGETS not available` —
that's success, not failure — the check specifically distinguishes "no
clipboard content" from "can't connect at all").

## Testing

```
tests/run.sh              # fast, offline, safe to run anytime (166 assertions, ~1s)
tests/docker/fedora.sh    # live package-manager verification, needs Docker (~5-10 min)
```

`tests/run.sh` runs every `tests/test_*.sh` file, each its own isolated
subprocess (own `HOME`, own stubbed `gum`/`ssh`/`systemctl`/etc.) so one
test can never leak state into another — never touches your real `$HOME`,
never needs sudo or network. Covers: every idempotency guarantee described
above (re-running never duplicates a marker block or `Host` entry), the
`kitty_graphics`/accent-rotation/state-file logic, the fd/fdfind Debian
symlink workaround, the display-check's "can't connect" vs "connects,
empty clipboard" distinction, and a regression test for a real `set -e`
bug found this session (see below).

`tests/docker/fedora.sh` is the actual process that found three real wrong
assumptions this session (`gum`'s third-party repo was unnecessary, `yazi`
and `ghostty` both needed COPRs I hadn't originally accounted for) — it
spins up real `fedora:latest` containers and calls the install functions
directly with `HERDY_MODE=easy`, since the interactive `gum` TUI needs a
real keyboard that neither Docker nor a script can provide. Re-run it
after touching any per-OS branch.

**A real bug this test suite caught**: every module function using bare
`return 1` as an intentional "warn and continue" signal (herdr's
no-AUR-helper fallback, the Debian-Ghostty fallback, the clone flow's
unreachable-target guard, the display check) was being called bare in
`install.sh` under `set -euo pipefail` — meaning hitting any one of those
documented soft-failure paths would silently kill the *entire* script
right there, skipping every step after it. That's not hypothetical: it
would have hit every single Fedora/macOS run, since herdr has no install
path on either. Fixed by guarding each call site with `|| true`.
`tests/test_set_e_safety.sh` locks this in — both a minimal repro of the
failure pattern (so it stays documented for whoever adds the next module)
and a static check that install.sh's actual known soft-failing call sites
stay guarded.

## Known gaps

- If your `~/.config/herdr/config.toml` already has an `[experimental]`
  section without `kitty_graphics` set, herdy won't inject a line into it
  (risks corrupting a hand-edited TOML table) — it warns instead and you
  add `kitty_graphics = true` yourself.
- Clipboard-tool detection relies on `$XDG_SESSION_TYPE` being set to
  `wayland` or `x11`; if it's unset, herdy skips clipboard tooling and
  tells you to install `wl-clipboard`/`xclip` manually.

herdy never overwrites your existing dotfiles wholesale — it appends
`include`/marker-delimited blocks it can find and skip on re-run, and backs
up anything it *would* clobber (e.g. an existing `yazi.toml`) to
`<file>.pre-herdy` first.

## Platform support

| Platform | Status |
|---|---|
| Arch Linux | **Verified live** this session (the machine this was built on) |
| Debian 13 (trixie) | **Verified live** this session (a real server, herdr/yazi confirmed installed from source repos below) |
| Fedora | **Verified live** in a real `fedora:latest` (Fedora 44) Docker container. `kitty`, `chafa`, `ffmpegthumbnailer`, `poppler-utils`, `ImageMagick`, and `gum` all resolve directly from Fedora's own repos — no third-party repo needed for any of them. `yazi` does **not** resolve on Fedora; herdy enables the `lihaohong/yazi` COPR first (confirmed working, same 26.5.6 version as the real Debian server). herdr has no known Fedora repo — prompts you to install manually from herdr.dev |
| macOS | Implemented, **not tested** — no Mac available. Assumes Homebrew; herdr has no known formula, so it'll prompt you to install manually from herdr.dev |
| kitty | **Verified live** — this is what herdy was built and tested against, on both Arch and (via Docker) Fedora |
| Ghostty | **Verified live** in the same Fedora container. Not in Fedora's own repos either — herdy enables the `scottames/ghostty` COPR first (confirmed working, installs and runs). The *config syntax* (colors/font) is still ported from kitty's and not confirmed to render correctly — the container has no display to check that part |

If you hit a gap on macOS, the script fails that one step with a clear
message and continues — it won't leave your system in a half-configured
state from a bad guess.

Docker can't drive herdy's interactive `gum` prompts (no real keyboard
attached to a container from outside), so the Fedora verification above
ran the install *functions* directly with `HERDY_MODE=easy` rather than the
full interactive `install.sh` — same code path a real easy-mode run takes,
just without a human pressing Enter first.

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
install.sh            entrypoint — sources lib/ and modules/, runs them in order
lib/os.sh             OS + package-manager detection, pkg_install() abstraction
lib/ui.sh             gum wrappers + self-bootstrap
modules/terminal.sh   kitty/ghostty install + config, font picker/installer
modules/herdr.sh      herdr install (per-OS, see above)
modules/yazi.sh       yazi + preview/search deps (chafa, ffmpegthumbnailer, poppler,
                      imagemagick, 7zip, jq, fd, ripgrep, fzf)
modules/editor.sh     editor install (micro default, or vim/neovim/helix)
modules/git.sh        lazygit + delta, herdr popup keybinding
modules/shell.sh      the y() function, per-shell
modules/display.sh    headless clipboard bridge (Xvfb + xclip), server role only
modules/theme.sh      herdr accent picker + config.toml merge
modules/agent.sh      agent skill install (Claude Code / pi / Codex / generic)
modules/remote.sh     SSH host shortcuts + clone-to-another-machine
config/               the actual config files/snippets each module installs
tests/                fast offline test suite (tests/run.sh) + live Fedora
                      Docker verification (tests/docker/fedora.sh)
workshop/             5-module read-through of the resulting environment
```
