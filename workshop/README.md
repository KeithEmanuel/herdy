# Workshop: this dev environment, for VS Code refugees

A read-through, not a video — five short modules covering the actual
day-to-day workflow herdy sets up: pane/workspace management, file
browsing and previews, editing and git, remote/multi-machine work, and
working alongside a coding agent. Every keybinding and command below was
pulled from the real defaults (herdr's `--default-config` output, yazi's
actual [`keymap-default.toml`](https://github.com/sxyazi/yazi/blob/shipped/yazi-config/preset/keymap-default.toml))
— not written from memory — so it should match what's actually on your
screen.

Read them in order the first time; after that, treat them as reference.

1. [`01-herdr-basics.md`](01-herdr-basics.md) — panes, tabs, workspaces,
   prefix mode. The window-manager layer that replaces VS Code's split
   editor groups and tab bar.
2. [`02-yazi-basics.md`](02-yazi-basics.md) — the file explorer sidebar
   equivalent: browsing, previewing, opening, and the `y()` shell
   integration.
3. [`03-editing-and-git.md`](03-editing-and-git.md) — the editor pane and
   git/diff tooling: the actual "source control" panel equivalent.
4. [`04-remote-and-clone.md`](04-remote-and-clone.md) — working on a
   remote machine exactly like a local one, and setting up a second
   machine to match.
5. [`05-working-with-agents.md`](05-working-with-agents.md) — what
   changes when an AI coding agent is doing most of the typing, and how
   to see/coordinate with sibling agent panes via herdr's own API.

## The one-sentence mental model

- **herdr** is the window manager (replaces VS Code's editor layout,
  tabs, and split panes).
- **yazi**, launched as `y`, is the file explorer sidebar (replaces VS
  Code's Explorer panel) — but it's a full-screen pane you jump into and
  back out of, not a persistent sidebar.
- **micro** (or whatever editor you picked) is the text editor itself.
- **lazygit** is the source control panel (replaces VS Code's Source
  Control view).
- Everything else — search, terminal, extensions — is just... the
  terminal. There's no gap to fill; it was always terminal-native.
