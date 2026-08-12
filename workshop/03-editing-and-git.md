# 3. Editing and git — the "source control" equivalent

VS Code bundles an editor and a Source Control panel into one window.
Here they're two separate panes you split between — which actually maps
pretty naturally onto herdr's pane model.

## The editor

Whatever you picked during setup — `micro` by default. Reasoning for the
default, if you're wondering why not something heavier: this environment
assumes an AI coding agent is doing most of the actual typing, so the
human mostly reviews and spot-fixes rather than writing code by hand for
hours. `micro` needs zero setup and uses keybindings you probably already
know:

| Action | Key |
|---|---|
| Save | `Ctrl+S` |
| Quit | `Ctrl+Q` |
| Undo / redo | `Ctrl+Z` / `Ctrl+Y` |
| Find | `Ctrl+F` |
| Cut / copy / paste | `Ctrl+X` / `Ctrl+C` / `Ctrl+V` |

If you picked vim, neovim, or helix instead during guided setup, this
section doesn't apply — you already know your own editor's bindings, or
they're a deliberate choice to learn.

Opening a file to edit it: from yazi, put your cursor on it and press `e`.
(`Enter` opens Markdown in Glow's fullscreen pager.) From a shell,
`$EDITOR <file>` (herdy exports `$EDITOR` if you
picked a non-default editor, so this works with any of them).

## lazygit — the Source Control panel

herdy binds this to **`prefix+alt+g`**, which opens it as a herdr *popup*
— overlaid on your current layout without disturbing your panes/tabs,
and it closes back to exactly where you were. This exact keybinding is
herdr's own documented example for custom popup commands, not something
herdy invented from scratch.

lazygit is a full TUI: stage/unstage (per-file or per-hunk), commit,
branch, view log graphs, stash, and resolve merge conflicts, without
memorizing git subcommands. A few universal-across-lazygit basics:

| Action | Key |
|---|---|
| Move between panels | arrow keys or `h`/`j`/`k`/`l` |
| Stage/unstage the selected file | `Space` |
| Stage/unstage a specific hunk (open a file first) | `Space` inside the diff view |
| Commit | `c` |
| Push / pull | `P` / `p` |
| View commit log | already visible in the default layout |
| Quit back to your herdr pane | `q` |

It's worth spending 10 minutes just poking around lazygit's own help —
press `?` inside it for a live, current keybind list, same idea as
herdr's `prefix+?`.

## Reading a diff without lazygit

Sometimes you just want `git diff` or `git log -p` output right in your
terminal, no TUI. herdy configures [delta](https://github.com/dandavison/delta)
as git's pager, so plain git commands get syntax-highlighted, side-aware
diff output automatically — no extra flags needed:

```
git diff
git log -p
git show HEAD
```

## Try it now

1. In any git repo, press `prefix+alt+g` to open lazygit as a popup.
2. Stage a file with `Space`, commit with `c`, then `q` to close the
   popup — you're back exactly where you were.
3. Run a plain `git log -p` in a shell pane and notice the
   syntax-highlighted diff output — that's delta, not git's own default
   formatting.

Next: [`04-remote-and-clone.md`](04-remote-and-clone.md) — working on a
remote machine, and setting up a second one to match.
