---
name: get-my-tools
description: >-
  Inventories BrunoMartino/Basilica-Ex-Machina on GitHub and installs selected
  skills, rules, agents, and harness docs into the current project for the agent that
  invoked the skill (OpenCode, Claude Code, or Cursor). Use when the user
  asks to bring/install harness tools, bootstrap that agent's config in a dev
  container, or names specific skills/rules/docs to copy from Basilica-Ex-Machina.
disable-model-invocation: true
---

# Get my tools (harness kit installer)

## When to use

- Apply **only when the user explicitly invokes this skill**, unless the same message says otherwise.
- Use when the user wants to **install or bring** skills, rules, agents, or docs from [Basilica-Ex-Machina](https://github.com/BrunoMartino/Basilica-Ex-Machina) into the **current project**.
- Use in **dev containers** or environments without access to a local clone or WSL terminal.
- Use when the user names specific items to install (e.g. `tester`, `all-for-harness`, `all rules`) — in that case **skip listing** and install directly.

**Out of scope**: editing harness docs in place, generating project-specific content, or installing into another agent's tree, Claude Code's bundled/internal skills, or `~/.cursor/skills-cursor/`.

Follow always-apply project rules for the resolved host (`.opencode/rules/`, `.claude/rules/`, or `.cursor/rules/`).

## Execution order (mandatory)

```
1. Resolve host (OpenCode, Claude Code, or Cursor)
2. Parse intent (explicit items vs catalog needed)
3. Inventory remote repo for that host (read-only)
4. Present catalog OR resolve named items
5. STOP → ask permission before overwrite
6. Install selected files into the workspace
7. Report summary
```

Examples: [examples.md](examples.md).

## Step 1 — Resolve host

Bind remote and local paths to **the agent executing this skill**. The runtime wins over the folder this `SKILL.md` was read from: OpenCode may load `.claude/skills/get-my-tools/` and must still install `.opencode/`.

Resolve in this order. Stop at the first match.

1. **User named a host** in this message (`opencode`, `claude`, `cursor`, or an explicit destination such as `.opencode/skills/`) → that host.
2. **OpenCode** when any of these is true:
   - the session is OpenCode (entry point `AGENTS.md`, config `opencode.json` / `~/.config/opencode/`, product name OpenCode);
   - tool names in the session map `AskQuestion` → `question` and sub-agents → `subagent`;
   - this file was loaded from `.opencode/skills/` or `~/.config/opencode/skills/`.
3. **Cursor** when the session is Cursor, or this file was loaded from `.cursor/skills/` or `~/.cursor/skills/` (and step 2 did not match).
4. **Claude Code** when the session is Claude Code (`CLAUDE.md`), or this file was loaded from `.claude/skills/` or `~/.claude/skills/` (and steps 2–3 did not match).
5. If still ambiguous, use the directory of this `SKILL.md`.

State the resolved host in one short line before inventory. Do not install into a second host unless the user asks.

### Paths for the resolved host

| Host | Skills (remote and local) | Rules | Agents | Personal skills (explicit request only) |
|------|---------------------------|-------|--------|----------------------------------------|
| OpenCode | `.opencode/skills/<name>/` | `.opencode/rules/*.md` | `.opencode/agents/*.md` | `~/.config/opencode/skills/` |
| Claude Code | `.claude/skills/<name>/` | `.claude/rules/*.md` | `.claude/agents/*.md` | `~/.claude/skills/` |
| Cursor | `.cursor/skills/<name>/` | `.cursor/rules/*.mdc` | `.cursor/agents/*.md` | `~/.cursor/skills/` |

OpenCode only — entry point and config (part of `full kit`, or by name):

| Category | Remote path | Local destination |
|----------|-------------|-------------------|
| Entry point | `AGENTS.md` | project root |
| Config | `.opencode/opencode.jsonc` | `.opencode/` |

Shared, every host:

| Category | Remote path | Local destination |
|----------|-------------|-------------------|
| Harness templates | `docs/harness/*_template.md` and `docs/harness/code_conventions/*_template.md` | `docs/harness/` (the `code_conventions/` subfolder is kept) |

Hooks and other dev-toolkit paths under the host root (`.opencode/hooks/`, `.claude/hooks/`, `.cursor/hooks/`) go in the **Other** category when inventory finds them. Do **not** list `drafts/` or repo-only content unrelated to the kit.

## Step 2 — Parse intent

Determine whether the user already named what to install.

**Skip listing** when the message includes concrete targets, for example:

- Skill names: `tester`, `code-commenter`, `get-that-task`
- Rule stems: `all-for-harness`, `less-talk`, `dont-write-env`
- Agent names: `scultore`, `pittore`, `ingegnere`, `inventore`
- Doc paths or bundles: `harness templates`, `all rules`, `docs/harness/code_conventions/go_template.md`

**Show catalog first** when the user invokes the skill without naming items (e.g. "get my tools", "what can I install from Basilica-Ex-Machina?").

Accept aliases: folder names, rule and agent filenames without extension, and bundle keywords (`all skills`, `all rules`, `all agents`, `harness templates`, `full kit`).

`full kit` = every skill, rule and agent of the resolved host + the harness templates; on OpenCode also `AGENTS.md` and `.opencode/opencode.jsonc`.

An agent asked for by name on OpenCode comes with the sub-agent files it spawns (section 3 of the remote `AGENTS.md` maps them, e.g. `scultore` → `cinzel`); say so in the confirmation line.

A skill asked for by name comes with the rule it obeys: `affresco` → the `raster-boundaries` rule, installed in the host's rules folder and, on OpenCode, registered as a conditional rule; say so in the confirmation line.

## Step 3 — Inventory source repo (read-only)

Source repository:

- **GitHub**: `https://github.com/BrunoMartino/Basilica-Ex-Machina`
- **Branch**: `main`

Inventory **only the resolved host's** skill, rule and agent trees, plus the shared paths above (and, on OpenCode, `AGENTS.md` and `.opencode/opencode.jsonc`).

Try these methods **in order** (stop at first that works):

1. **`gh api`** — list contents under each catalog path for that host.
2. **Raw GitHub** — `https://raw.githubusercontent.com/BrunoMartino/Basilica-Ex-Machina/main/<path>`
3. **Sparse clone to `/tmp`** — only if API/raw fail **and** the user approves network + git.

Do **not** write files during inventory.

For each skill folder, read `SKILL.md` frontmatter and include the `description` in the catalog when available.

## Step 4 — Present catalog or resolve selection

### If listing (user did not name items)

Present a **categorized** markdown list. Name the resolved host in the heading.

1. **Skills** — name + one-line description
2. **Rules** — filename
3. **Agents** — filename
4. **Harness templates** — filename (those under `code_conventions/` with the subfolder)
5. **Other** — hooks if present; on OpenCode, `AGENTS.md` and `.opencode/opencode.jsonc`

Ask which items to install. Support multi-select and bundles.

### If user named items

Map names to remote paths under the resolved host, confirm the resolved set in **one short line**, then proceed to Step 5. Do **not** dump the full catalog.

## Step 5 — Permission gate (before any write)

Check whether any target path **already exists** in the workspace — agents, `AGENTS.md` and `.opencode/opencode.jsonc` included (a project that already runs OpenCode usually has the last two).

**Stop and ask** before writing when conflicts exist. Offer:

- **Skip existing** — install only missing items
- **Overwrite selected** — replace chosen paths
- **Abort** — no changes

If all targets are new, proceed without a separate prompt unless the user asked to confirm first.

While waiting for approval: do **not** create or overwrite files.

If the user **declines**: stop; report what would have been installed and the remote paths for manual copy.

## Step 6 — Install

Copy from the remote repo into the **current project** (default), under the resolved host root. Use the personal skills path from the table **only** if the user explicitly asks.

Rules:

- Preserve directory structure and relative paths.
- For skills, copy the **entire folder** (`SKILL.md`, `examples.md`, and any sibling files).
- Create parent directories as needed.
- Do **not** copy `drafts/` or unrelated repo root files.
- **Never** create, edit, or overwrite `.env`. If a copied skill documents env vars, update `.env.example` only when the user asks.

### OpenCode: register the rules you install

On OpenCode a rule file under `.opencode/rules/` is inert until it is registered. For every rule installed there, in the same step:

- **Always-on rule** (listed under `instructions` in the remote `.opencode/opencode.jsonc`): add `.opencode/rules/<rule>.md` to the `instructions` array of the project's `.opencode/opencode.jsonc`. Create the file when it is missing (`"$schema": "https://opencode.ai/config.json"` plus that array); never add an entry that is already there; edit it as text so its comments and other keys stay.
- **Conditional rule** (listed in the on-demand list of section 1 of the remote `AGENTS.md`): copy its bullet — path and condition — into the on-demand list of the project's `AGENTS.md`, never twice. No such list yet: append a `## On-demand rules` section with the line "On-demand rules are read, in full, before planning or editing when their condition holds:" and the bullet. No `AGENTS.md` yet: create it with that section only.
- A rule that is in neither remote list is reported as installed but **not registered**.

These are additions to files the project may already have, not overwrites: name them in the confirmation line of Step 4/5. When `AGENTS.md` and `.opencode/opencode.jsonc` themselves were installed in this run (`full kit`), their entries are already there — check, do not duplicate. Claude Code and Cursor need no registration.

### Fetch patterns

Replace `<root>` with `.opencode`, `.claude`, or `.cursor`, and the rule filename with that host's extension (`.md`, or `.mdc` for Cursor).

**Single file (raw):**

```bash
curl -fsSL "https://raw.githubusercontent.com/BrunoMartino/Basilica-Ex-Machina/main/<root>/rules/all-for-harness.md" \
  -o "<root>/rules/all-for-harness.md"
```

**Skill folder (gh api + raw, or sparse clone):**

```bash
mkdir -p "<root>/skills/tester"
curl -fsSL "https://raw.githubusercontent.com/BrunoMartino/Basilica-Ex-Machina/main/<root>/skills/tester/SKILL.md" \
  -o "<root>/skills/tester/SKILL.md"
# repeat for examples.md and other files in the folder
```

Prefer `gh api repos/BrunoMartino/Basilica-Ex-Machina/contents/<root>/skills` to discover skill folder contents before fetching each file.

## Step 7 — Output contract

End with a **short summary**:

- **Host**: OpenCode, Claude Code, or Cursor
- **Installed**: item names and local paths
- **Registered** (OpenCode only): entries added to `instructions` in `.opencode/opencode.jsonc` and bullets added to the `AGENTS.md` on-demand list; rules left unregistered
- **Skipped**: already present (if user chose skip)
- **Overwritten**: paths replaced (if any)
- **Failed**: paths that could not be fetched, with error hint
- **Next step** (one line, optional): e.g. materialize harness templates or invoke `legacy-explainer`

Examples: [examples.md](examples.md).

## Guardrails

- Install only into the resolved host. OpenCode → `.opencode/`. Claude Code → `.claude/`. Cursor → `.cursor/`.
- **Never** install into Claude Code's bundled/internal skills, or into `~/.cursor/skills-cursor/`.
- Personal skills only on explicit request: `~/.config/opencode/skills/`, `~/.claude/skills/`, or `~/.cursor/skills/` for that host.
- **Never** edit `.env`; only `.env.example` when explicitly requested.
- Default destination is the **project** host root plus `docs/harness/` (and, on OpenCode, the root `AGENTS.md`), not personal skills, unless the user says otherwise.
- If GitHub is unreachable or auth fails, report in **one sentence** and stop.
- Do **not** invent catalog entries — only install paths confirmed by inventory.
