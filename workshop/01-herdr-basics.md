# 1. herdr basics

herdr is the layer that replaces VS Code's window chrome: split editor
groups, tabs, and the workspace/project switcher. It runs *inside* your
terminal emulator (kitty/Ghostty) and manages **panes** (individual
terminal sessions — shells, editors, agents, lazygit, anything) arranged
into **tabs**, grouped into **workspaces**.

```
workspace  →  tab  →  tab  →  tab
                │
                ├── pane (split)
                └── pane (split)
```

If you're coming from VS Code: **workspace ≈ VS Code window/project**,
**tab ≈ editor group tab**, **pane ≈ split editor pane**.

## Prefix mode

Almost every herdr keybinding goes through a **prefix key**. Herdy sets
it to `Ctrl+Space` when it creates a new herdr config. Existing configs
keep their prefix, including herdr's built-in `Ctrl+B` if none is set.
Press your prefix, release it, then press the action key. With the new
Herdy default, `prefix+c` means press `Ctrl+Space`, let go, then press `c`.

A few actions are direct chords (no prefix) — those are called out
explicitly.

## Panes — the split-editor equivalent

| Action | Key |
|---|---|
| Split vertically (side by side) | `prefix+v` |
| Split horizontally (stacked) | `prefix+minus` |
| Move focus left/down/up/right | `prefix+h` / `j` / `k` / `l` |
| Cycle to next/previous pane | `prefix+Tab` / `prefix+Shift+Tab` |
| Zoom (fullscreen) the focused pane | `prefix+z` |
| Close the focused pane | `prefix+x` |
| Rename the focused pane | `prefix+Shift+p` |
| Resize mode (then use arrows) | `prefix+r` |
| Toggle the sidebar | `prefix+b` |

Panes can also be navigated by mouse — click to focus, drag borders to
resize (this is a mouse-first TUI, not a keyboard-only one).

## Tabs — the editor-tab-bar equivalent

| Action | Key |
|---|---|
| New tab | `prefix+c` |
| Rename current tab | `prefix+Shift+t` |
| Next/previous tab | `prefix+n` / `prefix+p` |
| Jump directly to tab 1-9 | `prefix+1`...`prefix+9` |
| Close current tab | `prefix+Shift+x` |

## Workspaces — the project/window switcher equivalent

| Action | Key |
|---|---|
| New workspace | `prefix+Shift+n` |
| Rename current workspace | `prefix+Shift+w` |
| Close current workspace | `prefix+Shift+d` |
| Open the workspace picker | `prefix+w` |
| "Goto" (jump to any workspace/tab/pane) | `prefix+g` |

## Other essentials

| Action | Key |
|---|---|
| Detach (leave herdr running, come back later) | `prefix+q` |
| Help / keybind reference, live | `prefix+?` |
| Settings | `prefix+s` |
| Reload config after editing `~/.config/herdr/config.toml` | `prefix+Shift+r` |
| Edit scrollback in your editor | `prefix+e` |
| Open lazygit as a popup (herdy sets this up) | `prefix+Alt+g` |

`prefix+Shift+r` is worth memorizing early — it's how you pick up any
config change (a new keybinding, a theme tweak) without restarting herdr
entirely.

## Try it now

1. Press `prefix+v` to split your current pane vertically.
2. Press `prefix+l` to move focus into the new pane.
3. Type something, then `prefix+x` to close it.
4. Press `prefix+c` to open a new tab, `prefix+Shift+t` to rename it.
5. Press `prefix+?` to see the live keybind reference — this always
   reflects your actual current config, including anything herdy or you
   customized.

Next: [`02-yazi-basics.md`](02-yazi-basics.md) — the file browser.
