# Examples for get-my-tools

Invocation patterns, permission prompts, and sample output. Source repo: [BrunoMartino/Basilica-Ex-Machina](https://github.com/BrunoMartino/Basilica-Ex-Machina) (`main`).

Paths follow the **resolved host**. The runtime wins over the folder this skill was read from.

| Host | Skills | Rules | Agents |
|------|--------|-------|--------|
| OpenCode | `.opencode/skills/<name>/` | `.opencode/rules/*.md` | `.opencode/agents/*.md` |
| Claude Code | `.claude/skills/<name>/` | `.claude/rules/*.md` | `.claude/agents/*.md` |
| Cursor | `.cursor/skills/<name>/` | `.cursor/rules/*.mdc` | `.cursor/agents/*.md` |

---

## Host resolution

- OpenCode session (or this file loaded from `.opencode/skills/` / `~/.config/opencode/skills/`) → install `.opencode/`, even if the file on disk is `.claude/skills/get-my-tools/SKILL.md`.
- Cursor session (or loaded from `.cursor/skills/`) → install `.cursor/` and `.mdc` rules.
- Claude Code session (or loaded from `.claude/skills/`) → install `.claude/` and `.md` rules.
- User says "install for OpenCode" while the session is Cursor → OpenCode paths.

One line before inventory: `Host: OpenCode → .opencode/skills/ and .opencode/rules/`.

---

## User messages that trigger this skill

- "Get my tools"
- "Install harness skills from Basilica-Ex-Machina"
- "Bring tester and code-commenter into this project"
- "Install all rules from Basilica-Ex-Machina"
- "Bootstrap OpenCode config in this dev container"
- "Bootstrap Claude Code config in this dev container"
- "Bootstrap Cursor config in this dev container"
- "Copy harness templates and all-for-harness rule from GitHub"

---

## Skip listing (user named items)

User (OpenCode): **"Install tester, code-commenter, and the all-for-harness rule."**

Agent:

1. Host: OpenCode
2. Resolve: `.opencode/skills/tester/`, `.opencode/skills/code-commenter/`, `.opencode/rules/all-for-harness.md`
3. Check for existing paths → permission if conflicts
4. Fetch and write — **no full catalog**
5. Register the rule: add `.opencode/rules/all-for-harness.md` to `instructions` in `.opencode/opencode.jsonc` (always-on in the kit; skipped when the entry is already there)

The same request in Cursor resolves `.cursor/skills/…` and `.cursor/rules/all-for-harness.mdc`. In Claude Code it resolves `.claude/skills/…` and `.claude/rules/all-for-harness.md`. Neither needs a registration step.

User (OpenCode): **"Install the scultore agent."** → `.opencode/agents/scultore.md` plus its sub-agent `.opencode/agents/cinzel.md`. In Claude Code or Cursor: `.claude/agents/scultore.md` / `.cursor/agents/scultore.md` only.

User (OpenCode): **"Install the nest-conventions rule."** → `.opencode/rules/nest-conventions.md`, then its on-demand bullet (path + condition) copied from the remote `AGENTS.md` into the project's `AGENTS.md`.

---

## Show catalog first (bare invocation)

User: **"Get my tools"**

Agent presents (OpenCode shown; swap the root and rule extension for the other hosts):

```markdown
Host: OpenCode

### Skills
| Name | Description |
|------|-------------|
| `tester` | TDD: failing tests first, then minimal code |
| `code-commenter` | Block comments for non-trivial logic after implementation |
| … | … |

### Rules
- `all-for-harness.md`
- `less-talk.md`
- `dont-write-env.md`

### Agents
- `scultore.md` (+ `cinzel.md`)
- `ingegnere.md` (+ `squadra.md`)
- …

### Harness templates
- `architeture_rules_template.md`
- `code_conventions/go_template.md`
- …

### Other
- `AGENTS.md`
- `.opencode/opencode.jsonc`
```

Then ask: **Which items should I install?** (multi-select or bundle OK)

---

## Permission prompts (overwrite conflicts)

Ask before writing when targets already exist:

- `.opencode/skills/tester/` already exists. **Skip, overwrite, or abort?**
- `all-for-harness.md` and `less-talk.md` would overwrite local rules. **Overwrite both, skip existing, or abort?**
- Installing **full kit** would touch 12 paths; 3 already exist. **Skip existing only, overwrite all, or abort?**

Cursor uses `.cursor/skills/` and `.mdc`. Claude Code uses `.claude/skills/` and `.md`.

If the user declines, stop and offer manual raw URLs or:

```bash
gh api repos/BrunoMartino/Basilica-Ex-Machina/contents/.opencode/skills/tester \
  --jq '.[].name'
```

---

## Bundle aliases

| User says | Resolves to (resolved host) |
|-----------|-----------------------------|
| `all skills` | Every folder under `<root>/skills/` |
| `all rules` | Every rule file under `<root>/rules/` (`.md`, or `.mdc` on Cursor) |
| `all agents` | Every file under `<root>/agents/` |
| `harness templates` | `docs/harness/*_template.md` + `docs/harness/code_conventions/*_template.md` |
| `full kit` | All skills + rules + agents for that host + harness templates; on OpenCode also `AGENTS.md` and `.opencode/opencode.jsonc` (same skip / overwrite / abort question when they exist) |

`<root>` is `.opencode`, `.claude`, or `.cursor`.

---

## Example summary (after successful install)

```markdown
**Host**
- OpenCode

**Installed**
- `tester` → `.opencode/skills/tester/` (SKILL.md, examples.md)
- `code-commenter` → `.opencode/skills/code-commenter/`
- `all-for-harness.md` → `.opencode/rules/all-for-harness.md`

**Registered**
- `.opencode/rules/all-for-harness.md` → `instructions` in `.opencode/opencode.jsonc`

**Skipped**
- `less-talk.md` (already present; user chose skip)

**Next**
- Rename and fill harness templates under `docs/harness/` when ready.
```

---

## Dev container note

When shell access to a local clone is unavailable, prefer **`gh api`** or **raw.githubusercontent.com** over asking the user to copy from WSL. Sparse clone to `/tmp` is a last resort after user approval.
