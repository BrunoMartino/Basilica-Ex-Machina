---
name: build-a-chapel
description: >-
  Switches the current project from Basilica's generalist kit to a chapel's
  files and working mode by copying that chapel's .claude/, .cursor/ and
  .opencode/ trees.
  Registry of chapels; Caporalli is the only entry today. Use when the user
  invokes build-a-chapel or asks to install Caporalli-Chapel / a Buskar chapel.
disable-model-invocation: true
---

# Build a chapel

Invoking this skill **replaces Basilica's generalist pattern** in the current project with the chapel's agents, skills, rules, and Stage 1 ritual.

Not a catalog installer. No subset picker. Never write `.env`.

## Chapel registry

| id | name | repo | retire stems |
|----|------|------|----------------|
| `caporalli` | Caporalli-Chapel | `https://github.com/buskar-solucoes/Caporalli-Chapel.git` | `all-for-harness`, `babylon-gate`, `babylon-gardens`, `harness-create`, `dont-write-env`, `api-pydantic-schemas`, `nest-conventions`, `python-uv-package-manager`, `enforces-english` |

Adding a chapel later = one row. Do not invent chapels. Do not fetch a repo absent from this table.

## Resolve chapel

1. User named an id or name in the prompt → that row.
2. Registry has **exactly one** row → use it (no question).
3. Registry has **two or more** and the user did not name one → **one** AskQuestion listing id + name.

## Flow

```
1. Resolve chapel
2. Optional: one AskQuestion to confirm overwrite of project .claude/, .cursor/ and .opencode/ (and root AGENTS.md)
3. Gate confirmation (mandatory when the row's retire stems include babylon-gate or babylon-gardens) — see "Retiring the quality gate"
4. Fetch that repo's .claude/, .cursor/ and .opencode/ trees, plus its root AGENTS.md when it ships one (gh / sparse clone / raw)
5. Copy into the current project (overwrite matching paths)
6. Delete retire stems on every host whose tree was copied — see "Retire per host"
7. Verify every host — see "Verify"
8. One-line summary: chapel id, repo, trees copied, files retired, gate retired or kept
```

Default destination: project `.claude/` + `.cursor/` + `.opencode/` (and the root `AGENTS.md` that OpenCode reads). Never `~/.cursor/skills-cursor/`.

A host tree the chapel repo does not ship is not invented: leave that host as it is (nothing copied, nothing retired there) and name it in the summary.

## Retire per host

For each retire stem, on each host whose tree was copied, delete what is still present:

| Host | Skill folder | Rule file | Rule registration to remove |
|------|--------------|-----------|-----------------------------|
| Claude Code | `.claude/skills/<stem>/` | `.claude/rules/<stem>.md` | — (every file in `.claude/rules/` is loaded) |
| Cursor | `.cursor/skills/<stem>/` | `.cursor/rules/<stem>.mdc` | — (every file in `.cursor/rules/` is loaded) |
| OpenCode | `.opencode/skills/<stem>/` | `.opencode/rules/<stem>.md` | the rule's path in `instructions` of `.opencode/opencode.jsonc`, and its row / on-demand entry in the root `AGENTS.md` |

On OpenCode a rule is active only when it is registered, so retiring is both steps: delete the file **and** remove its registration. The chapel's own rules must end registered the same way (their paths in `instructions`, or listed as on-demand in `AGENTS.md`); when the chapel's `.opencode/opencode.jsonc` / `AGENTS.md` were copied in step 5 they already carry that — only remove what points at a retired stem.

## Retiring the quality gate

`babylon-gate` (rule) and `babylon-gardens` (skill) are the project's quality gate. The `babylon-gate` rule gives only the user the authority to remove it, by asking explicitly in the current conversation. Invoking this skill is not that request.

1. Before deleting either stem, open **one** AskQuestion that names both and states that the chapel retires the quality gate; retire them only on an explicit yes in this conversation.
2. On yes: follow the `babylon-gate` override record procedure **before** deleting — append the entry to `docs/harness/forbidden_patterns.md` under `## Babylon Gate violations` (the rule's entry format, request verbatim), commit that record on its own through the normal hooks, and only then delete the two stems on every host.
3. On no, or no answer: keep `babylon-gate` and `babylon-gardens` on every host, retire the other stems, and say in the summary that the gate was kept.

## Verify

Run on every host whose tree was copied, before the summary:

- No retire stem is left as a skill folder or a rule file (except the gate stems when the user kept the gate).
- OpenCode: every path in `instructions` of `.opencode/opencode.jsonc` exists on disk, and neither that list nor `AGENTS.md` names a retired rule.
- `all-for-harness` and `all-for-specs` are not both active on any host (rule file present; on OpenCode, also registered).

A failed check is fixed or reported in the summary; never report the install as done with a host left in the mixed state.

## Guardrails

- Explicit user invoke only (`disable-model-invocation`).
- Full chapel install — not a pick-list of skills.
- Retire list is per-row; Caporalli must not leave both `all-for-harness` and `all-for-specs` active on any host (`.claude/`, `.cursor/`, `.opencode/`).
- The quality gate (`babylon-gate`, `babylon-gardens`) is never retired without the user's explicit confirmation and the committed override record.
