---
name: build-a-workshop
description: >-
  Installs a workshop — a Herdr desktop app layout with its mod and theme — on
  this machine by cloning the workshop repo and running its installer into the
  Herdr app home, or updates it in place when it is already installed (never a
  second copy). Registry of workshops; L'Officina (officina-mod) is the only
  entry today. Use when the user invokes build-a-workshop or asks to install
  officina-mod / L'Officina / a workshop layout in Herdr.
disable-model-invocation: true
---

# Build a workshop

Invoking this skill **installs a workshop into the Herdr app** (`herdr-app`): a layout, its mod and its theme. Each agent (Pittore, Scultore, Ingegnere, Inventore, or any other) shows up as a master at a bench; sub-agents show up as garzoni.

Already installed → the same invocation **updates that install in place**; it never installs a second copy.

Machine-level install. Nothing is written to the current project. Never write `.env`.

## Workshop registry

| id | name | repo | layout | min Herdr app |
|----|------|------|--------|---------------|
| `officina` | L'Officina | `https://github.com/BrunoMartino/officina-mod.git` | `officina` | `0.1.16` |

Adding a workshop later = one row. Do not invent workshops. Do not fetch a repo absent from this table.

## Resolve workshop

1. User named an id or name in the prompt → that row.
2. Registry has **exactly one** row → use it (no question).
3. Registry has **two or more** and the user did not name one → **one** AskQuestion listing id + name.

## Flow

```
1. Resolve workshop
2. Preflight
3. Detect an existing install → mode = install | update
4. Shallow-clone the repo into a temporary directory
5. sh scripts/install.sh
6. herdr-app check <herdr home>/mods/<layout>
7. install: one AskQuestion: connect the hook bridge? (multi-select: claude, codex, cursor, none)
   update: no question — the agents already connected
8. If any agent was picked / already connected: node scripts/install-hooks.mjs <those agents>
9. install only: herdr-app do layout.switch --name <layout>
10. One-line summary: mode (installed | updated), workshop id, repo, Herdr home (native or Windows via WSL), bridge agents connected
```

### 2. Preflight

Resolve `HERDR` (the binary) and `HOME_H` (the Herdr home) in this order and stop at the first hit:

| # | Where | `HERDR` | `HOME_H` |
|---|-------|---------|----------|
| 1 | Native (Linux/macOS/Windows) | `herdr-app` on PATH | `$HERDR_APP_HOME`, else `~/.config/herdr-app` |
| 2 | WSL with Herdr installed on Windows (`/proc/version` contains `microsoft`) | `/mnt/c/Users/<win-user>/AppData/Local/Programs/herdr-app/herdr-app.exe` | `/mnt/c/Users/<win-user>/.config/herdr-app` |

- `<win-user>`: `cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r'`. If that returns nothing, fall back to the only folder under `/mnt/c/Users/*/AppData/Local/Programs/herdr-app/`.
- WSL + Windows Herdr: export `HERDR_APP_HOME=$HOME_H` for steps 5 and 8. Run `"$HERDR"` from a Windows directory (`cd /mnt/c/Users/<win-user>`) and pass Windows paths to `check` (`wslpath -w "$HOME_H/mods/<layout>"`). The hook bridge stays on the WSL agents (`~/.claude`, `~/.cursor`, `~/.codex` in WSL); its command runs `node` on the mod script under `/mnt/c/...`, which works without extra setup.
- No row matches, or `HOME_H` is missing → stop and report; do not create it.
- `"$HERDR" --version` must be at or above the row's min version. Older → stop and report; do not install or upgrade Herdr.
- `node` is required only for step 8. Missing → skip steps 7 and 8 and say so.
- Every later step uses `"$HERDR"` and `HOME_H` in place of `herdr-app` and `<herdr home>`.

### 3. Detect an existing install

A workshop is **already installed** in a Herdr home when any of these exists there: `mods/<layout>/mod.json`, `layouts/<layout>.json`, `themes/<layout>.json`.

Look in `HOME_H` and in the home of every other preflight row, including rows that were not resolved (under WSL: both the native home and the Windows one).

| Found | Mode |
|-------|------|
| Nowhere | **install** |
| In `HOME_H` | **update** — same home, same files, in place |
| Only in another row's home | One AskQuestion: which home is the live one. That home → **update** there (it becomes `HOME_H`; re-resolve `HERDR` and re-check the min version). The resolved `HOME_H` → **install** there and report the leftover copy; do not delete it. |

An agent is **already connected** when its bridge file (table in 7–8) contains `mods/<layout>/hook/`.

Update mode never creates a second copy: no other Herdr home, no other layout name, no `layout.clone`, no hand-made backup of the workshop's files. Export `HERDR_APP_HOME=$HOME_H` for steps 5 and 8 so both scripts write to the detected home.

### 5. Install

Run the repo's own `scripts/install.sh` from the clone — the same command in both modes. It copies only these into the Herdr home, overwriting the workshop's own files in place, and keeps an existing `mods/<layout>/roles.json`:

- `layouts/<layout>.json` (+ `<layout>.png`)
- `mods/<layout>/`
- `themes/<layout>.json`

Do not copy files by hand and do not edit other files in the Herdr home.

### 6. Check

`herdr-app check` must pass. If it fails, stop, show the failure, and do not run steps 7–9.

### 7–8. Hook bridge

The bridge tells the workshop which tool each agent is using and which sub-agents are alive. `install-hooks.mjs` edits **one file per agent**, keeps a dated copy beside it, and touches only its own entries:

| Agent | File | After connecting |
|-------|------|------------------|
| Claude Code | `~/.claude/settings.json` | nothing — applies to new sessions |
| Codex | `~/.codex/hooks.json` | user opens Codex, runs `/hooks`, and trusts the entries |
| Cursor | `~/.cursor/hooks.json` | nothing — applies to new sessions |

These are user-level config files. Install mode: never run step 8 without the answer from step 7; offer only the agents whose config folder exists. Update mode: no AskQuestion — pass exactly the agents already connected (the script replaces its own entries, so nothing is duplicated); none connected → skip step 8 and do not connect new ones. Never edit those files by hand; use the script. Relay the Codex `/hooks` step to the user when Codex was picked.

### 9. Switch

Install mode only: `herdr-app do layout.switch --name <layout>`. The previous layout stays installed; `ctrl-shift-l` toggles between them. Update mode: skip — the layout on screen stays the one the user chose.

## Remove

Only when the user asks:

```
1. node scripts/install-hooks.mjs --remove   (from a fresh clone; same HERDR_APP_HOME as the install)
2. Delete from the Herdr home: layouts/<layout>.json, layouts/<layout>.png, mods/<layout>/, themes/<layout>.json
```

Confirm with one AskQuestion before deleting.

## Guardrails

- Explicit user invoke only (`disable-model-invocation`).
- Full workshop install through the repo's scripts — not a pick-list of files.
- One workshop, one copy: an existing install is updated where it is, never duplicated.
- The clone lives in a temporary directory; never clone into the current project.
- Do not rebuild the art (`tools/art/`) or edit `roles.json` unless the user asks.
