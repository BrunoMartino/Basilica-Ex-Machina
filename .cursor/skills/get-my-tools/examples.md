# Examples for get-my-tools

Invocation patterns, permission prompts, and sample output. Source repo: [BrunoMartino/Michelangelo-Dev-Toolkit](https://github.com/BrunoMartino/Michelangelo-Dev-Toolkit) (`main`).

Paths follow the **resolved host**. The runtime wins over the folder this skill was read from.

| Host | Skills | Rules |
|------|--------|-------|
| OpenCode | `.opencode/skills/<name>/` | `.opencode/rules/*.md` |
| Claude Code | `.claude/skills/<name>/` | `.claude/rules/*.md` |
| Cursor | `.cursor/skills/<name>/` | `.cursor/rules/*.mdc` |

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
- "Install harness skills from Michelangelo-Dev-Toolkit"
- "Bring tester and code-commenter into this project"
- "Install all rules from Michelangelo-Dev-Toolkit"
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

The same request in Cursor resolves `.cursor/skills/…` and `.cursor/rules/all-for-harness.mdc`. In Claude Code it resolves `.claude/skills/…` and `.claude/rules/all-for-harness.md`.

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

### Harness templates
- `architeture_rules_template.md`
- `code_conventions/*_template.md`
- …

### Other
- `especs/testsReadme.md`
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
gh api repos/BrunoMartino/Michelangelo-Dev-Toolkit/contents/.opencode/skills/tester \
  --jq '.[].name'
```

---

## Bundle aliases

| User says | Resolves to (resolved host) |
|-----------|-----------------------------|
| `all skills` | Every folder under `<root>/skills/` |
| `all rules` | Every rule file under `<root>/rules/` (`.md`, or `.mdc` on Cursor) |
| `harness templates` | `docs/harness/*_template.md` |
| `full kit` | All skills + rules for that host + harness templates + `especs/testsReadme.md` |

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

**Skipped**
- `less-talk.md` (already present; user chose skip)

**Next**
- Rename and fill harness templates under `docs/harness/` when ready.
```

---

## Dev container note

When shell access to a local clone is unavailable, prefer **`gh api`** or **raw.githubusercontent.com** over asking the user to copy from WSL. Sparse clone to `/tmp` is a last resort after user approval.
