# 5. Working alongside an AI coding agent

This whole environment is built agent-first: the assumption is that a
coding agent (Claude Code, pi, Codex, etc.) running in one of your herdr
panes is doing most of the actual typing, and you're mostly reviewing,
steering, and spot-fixing — which is also why `micro` is the default
editor (module 3) rather than something with a steeper learning curve.

## The agent-facing skill

If you chose to install one during guided setup, there's a `SKILL.md` (or
equivalent) sitting in your coding agent's own config directory —
`~/.claude/skills/dev-env/`, `~/.pi/agent/skills/dev-env/`, or
`~/.codex/skills/dev-env/`, depending which harness(es) you picked. Your
agent loads this automatically; you don't need to reference it manually.
It tells the agent what's actually installed here (yazi, your editor,
lazygit/delta) and, more importantly, how to use herdr's own API — see
below.

If you skipped that step, or want to add another harness later, re-run
`herdy/install.sh` in guided mode — it's a multi-select, safe to re-run,
and won't duplicate anything already there.

## herdr's live API — seeing and coordinating with other agent panes

herdr exposes a JSON-RPC-style API over a Unix socket, available in any
herdr pane at `$HERDR_SOCKET_PATH` (with `$HERDR_ENV=1` set as a
signal that you're inside one). This is genuinely live and callable, not
theoretical:

```
echo '{"id":"1","method":"ping","params":{}}' | socat - UNIX-CONNECT:"$HERDR_SOCKET_PATH"
```

The single most useful call day-to-day is `agent.list` — it returns
every agent pane herdr is currently tracking, with its status
(`idle`/`working`/`blocked`), what it's actually doing (its terminal
title), and which workspace/tab/pane it's in:

```
echo '{"id":"1","method":"agent.list","params":{}}' | socat - UNIX-CONNECT:"$HERDR_SOCKET_PATH"
```

Why this matters in practice: if you're about to start a task, checking
`agent.list` first tells you whether a sibling agent pane is *already*
working on something related — avoiding duplicate or conflicting work
across panes, something VS Code's single-agent-at-a-time model doesn't
have to think about at all.

Other methods worth knowing (full list: `herdr api schema --json`):

| Method | What it does |
|---|---|
| `agent.read` | Read a specific agent pane's output |
| `agent.prompt` / `agent.send_keys` | Send a prompt or keys into another agent's pane |
| `agent.wait` | Block until a target agent reaches a given status (e.g. `idle`) |
| `pane.split` / `pane.read` / `pane.send_text` | Run something in a scratch pane, read the result, without touching your own pane's scrollback |
| `workspace.list` / `tab.list` | Enumerate everything currently open |

## Image paste, locally and remote

`Ctrl+V` pastes an image straight from your clipboard into whatever pane
is focused — including an agent pane. This works identically whether
you're local or connected via `herdr --remote` (module 4 covers what
makes the remote case work under the hood).

## Multiple agents, multiple panes

There's nothing special to configure here — split a pane (`prefix+v`),
launch another agent in it, and both run independently. herdr's sidebar
shows each pane's live status (idle/working/blocked) at a glance, so you
can tell which one needs your attention without switching to check.

## Try it now

1. Check whether an agent skill got installed:
   `ls ~/.claude/skills/dev-env/ ~/.pi/agent/skills/dev-env/ ~/.codex/skills/dev-env/ 2>/dev/null`
2. Run the `agent.list` call above (if you have an agent pane open) and
   see the real, current state of everything herdr is tracking.
3. If you're running two agent panes side by side, ask one about what
   the other is doing — a well-prompted agent with the skill installed
   can check `agent.list` itself rather than you needing to explain it.

That's the workshop. Back to [`README.md`](README.md) for the summary, or
jump to any module you want to revisit.
