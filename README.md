# herdy

An opinionated, agent-first terminal development environment built around
[herdr](https://herdr.dev) and [Yazi](https://yazi-rs.github.io/).

Herdy turns a fresh machine into a consistent workspace for coding with AI:
fast navigation, readable previews, lightweight editing, Git tools, remote
workspaces, and a distinct color accent for each machine.

## Why herdy?

- **One coherent setup** — terminal, workspace manager, file browser, editor,
  Git tools, fonts, colors, and shell integration are configured together.
- **Markdown that feels native** — Yazi renders Markdown in its preview pane
  with Glow. Press `Enter` for fullscreen reading or `e` to edit in your
  configured editor.
- **Agent-first defaults** — Micro is simple and immediate; lazygit and Delta
  make review easy while an agent handles most of the typing.
- **Local and remote** — use the same workflow on your laptop and headless
  servers through `herdr --remote`.
- **Easy to recognize** — assign each machine its own accent color so remote
  sessions stay visually distinct.

## What you get

- kitty or Ghostty with Solarized Dark and a Nerd Font
- herdr for panes, tabs, popups, and remote workspaces
- Yazi with image previews and rendered Markdown previews
- Glow for Markdown reading
- Micro by default, with Vim, Neovim, and Helix available
- lazygit and Delta for Git workflows
- `y`, a Yazi wrapper that leaves your shell in the directory you navigated to
- optional environment guidance for Claude Code, Codex CLI, pi, and other agents

## Install

Clone the repository and run the installer:

```bash
git clone https://github.com/KeithEmanuel/herdy.git ~/herdy
cd ~/herdy
./install.sh
```

Choose **Easy** for the recommended setup with no additional decisions, or
**Guided** to select your terminal, font, editor, accent, shells, and agent
integration.

The installer uses `sudo` for system packages on Linux. It is safe to rerun:
existing managed configuration is reused or backed up before replacement.

## Daily use

```text
y                    open Yazi and cd to its final directory on exit
e                    edit the hovered file from Yazi
Enter                open files; Markdown opens fullscreen in Glow
prefix + alt + g     open lazygit in a herdr popup
herdr --remote HOST  open a workspace on another machine
```

New to the workflow? Start with the [workshop](workshop/README.md). It covers
herdr, Yazi, editing, Git, remote work, and collaborating with coding agents.

## Support

| Platform | Status |
|---|---|
| Arch Linux | Tested |
| Debian 13 | Tested |
| Fedora | Tested |
| macOS | Implemented, not yet tested |

kitty is the primary tested terminal. Ghostty installation is tested, though
its visual configuration has not been validated on every platform.

## Development

Run the offline test suite with:

```bash
./tests/run.sh
```

The project is split into small modules under [`modules/`](modules/), with the
installed configuration stored under [`config/`](config/).
