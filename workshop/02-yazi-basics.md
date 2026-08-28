# 2. yazi basics

yazi is the file explorer — the equivalent of VS Code's Explorer sidebar.
The difference: it's not a persistent sidebar panel, it's a full pane you
jump into (usually in a split, or a dedicated tab), browse around in, and
either open a file from or jump back out of.

## Launching it

Use `y`, not `yazi` directly. `y` is a shell function herdy installs
(fish/bash/zsh) that wraps the real `yazi` binary: when you quit, your
shell automatically `cd`s to wherever you last navigated to inside it.
Plain `yazi` doesn't do this — you'd stay in your shell's original
directory even after browsing somewhere else.

```
y
```

## Navigation

All bindings below are yazi's real, current defaults — pulled directly
from [yazi's own default keymap source](https://github.com/sxyazi/yazi/blob/shipped/yazi-config/preset/keymap-default.toml),
not memory.

| Action | Key |
|---|---|
| Move up/down | `k` / `j` (or arrow keys) |
| Enter directory / open file | `l` or `Enter` |
| Go to parent directory | `h` |
| Jump to top/bottom of list | `gg` / `G` |
| Go to `$HOME` | `gh` |
| Go to `~/.config` | `gc` |
| Jump to any path interactively | `g` then `Space` |
| Half-page / full-page scroll | `Ctrl+U`/`Ctrl+D` (half), `Ctrl+B`/`Ctrl+F` (full) |

## Selecting and acting on files

| Action | Key |
|---|---|
| Toggle selection on current file | `Space` |
| Select all | `Ctrl+A` |
| Invert selection | `Ctrl+R` |
| Copy (yank) | `y` |
| Cut | `x` |
| Paste | `p` (add `P` to overwrite existing) |
| Trash | `d` (`D` to permanently delete, skipping trash) |
| Rename | `r` |
| Create new file/directory (end name with `/` for a directory) | `a` |
| Copy the current file's full path | `cc` |
| Copy just the filename | `cf` |

## Search and filter

| Action | Key |
|---|---|
| Filter visible files by name (as you type) | `f` |
| Find next / previous match | `/` / `?` |
| Search by filename via `fd` | `s` |
| Search by file *content* via `ripgrep` | `S` |

Both search options actually work here — herdy installs `fd` and
`ripgrep` specifically because yazi asks for them (they're yazi's own
declared optional dependencies, not something herdy added on top).

## Opening and previewing

Press `Enter` (or `o`) on a file to open it. What "open" means depends on
the file:

- **Images** — preview inline automatically as you move the cursor over
  them (via the kitty graphics protocol, herdy-configured). Press `Enter`
  for a fullscreen view; press Enter again (or any key) to close it.
- **Markdown** — rendered inline automatically with Glow. Press `Enter` for
  Glow's fullscreen pager, or `e` to edit it in your configured editor.
- **CSV** — rendered inline automatically as an aligned, colored table via
  Miller. Press `Enter` for Miller's fullscreen pager, or `e` to edit the
  raw file.
- **Text files** — press `e` to open the hovered file in your configured
  editor (`${EDITOR:-micro}` — see module 3).
- **Everything else** — yazi picks a sensible default; `O` (capital) lets
  you choose the opener interactively if you want something else.

## Multiple tabs, within yazi itself

Yes, yazi has its own tabs, separate from herdr's tabs — useful for
comparing two directories side by side without leaving the file browser.

| Action | Key |
|---|---|
| New tab in current directory | `tt` |
| Switch to tab 1-9 | `1`...`9` |
| Rename current tab | `tr` |

## Try it now

1. Run `y`.
2. Navigate into a project directory with `l`/`Enter`, back out with `h`.
3. Press `Space` on a couple of files to select them, then `y` to copy,
   navigate elsewhere, `p` to paste.
4. Press `f` and type a few characters to filter the current listing.
5. If there's an image nearby, move the cursor onto it and watch it
   preview inline; press `Enter` for fullscreen, then close it.
6. Move onto a Markdown file and check its rendered preview; press `Enter`
   for fullscreen Glow, exit it, then press `e` to edit the file.
7. Do the same with a CSV file — check its rendered table preview, press
   `Enter` for fullscreen Miller, exit it, then press `e` to edit the file.
8. Quit with `q` — notice your shell is now sitting in whatever directory
   you last browsed to, not where you started.

Next: [`03-editing-and-git.md`](03-editing-and-git.md) — the editor and
git/diff tooling.
