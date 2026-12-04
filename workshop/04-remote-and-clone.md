# 4. Remote work and cloning to a second machine

One of the actual advantages over VS Code here: working on a remote
machine uses the same panes, tabs, and workspace controls as working
locally. By default it uses your local keybindings, too.

## Connecting to a remote machine

```
herdr --remote <ssh-target>
```

`<ssh-target>` is anything your `~/.ssh/config` already recognizes — a
`Host` alias, or a plain `user@host`. If herdy set up an SSH shortcut for
you during guided setup, it's just:

```
herdr --remote myserver
```

What actually happens: herdr attaches to (or starts, if it's not already
running) a headless herdr *server* process on the remote machine, and
your local terminal becomes a live client into it. If herdr isn't
installed on the remote yet, it self-installs on first attach — you don't
need to SSH in and set it up by hand first.

Everything from modules 1-3 works identically once connected — panes,
tabs, workspaces, yazi, lazygit, all of it, running on the remote
machine's filesystem, rendered in your local terminal.

`herdr --remote myserver` uses the local client's keybindings, so use
its prefix (`Ctrl+Space` for a fresh Herdy config). To use the server's
bindings and prefix instead, run:

```sh
herdr --remote myserver --remote-keybindings server
```

## Pasting images into a remote agent pane

`Ctrl+V` pastes an image from your **local** clipboard into whatever
pane you're focused on — including an agent pane running on the remote
machine — via `herdr --remote`'s built-in clipboard bridge. If you set up
a headless/server-role machine with herdy, this is why herdy also
installs a virtual X11 display there (`Xvfb`) and `xclip`: the remote end
needs *something* to hold clipboard state on, even though nothing is
ever actually displayed on it.

## Detach and reattach

Closing your terminal window does *not* kill your remote session — herdr
keeps running server-side. `prefix+q` detaches cleanly; running
`herdr --remote <target>` again later reattaches you to exactly where you
left off, panes and all. This is the same idea as `tmux detach`/`attach`,
just automatic on reconnect.

## Setting up a new machine to match this one

If you're reading this because you just ran herdy fresh, you may already
have this. If not — herdy's own setup offers, at the very end of every
run:

> Clone this herdy setup to another machine over SSH?

Say yes, give it an SSH target, and it will:

1. Confirm the target is actually reachable over SSH first (fails fast
   with a clear message if not, rather than hanging).
2. Copy this whole herdy repo over via `rsync`.
3. Run `./install.sh` on the remote machine **live**, over
   `ssh -t` — a real interactive session, so you answer its prompts
   exactly like a local run.
4. Preset that machine's role to `server` (skips installing a terminal
   emulator — a headless box doesn't need one) and suggest a *different*
   accent color than the one this machine just picked, so the two stay
   visually distinguishable at a glance when you're SSH'd between them.

You can also run this later, any time, from `herdy/install.sh` in
guided mode — it's offered at the end of every run, not just the first.

## Try it now

1. If you have a second machine with SSH access, run
   `herdr --remote <target>` and confirm panes/tabs/yazi/lazygit all
   behave identically to local.
2. Detach with `prefix+q`, then reattach with the same `--remote`
   command — confirm you land back where you left off.
3. If you haven't already, consider running herdy's clone flow to set up
   that second machine properly, rather than by hand.

Next: [`05-working-with-agents.md`](05-working-with-agents.md) — what
changes with an AI coding agent in the loop.
