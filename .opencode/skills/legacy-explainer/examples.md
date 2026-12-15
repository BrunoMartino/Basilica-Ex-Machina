# Examples for legacy explainer

Permission prompts, update strategy, harness skeletons. Adapt section titles to the real project; replace placeholder bullets with evidence-backed content from `graphify-out/` and source files. The skeletons carry the final file names the skill writes; when the repo has the matching `docs/harness/*_template.md`, that file is the guide for writing style and format (read it, never modify it) and the skeleton only lists what a legacy analysis must not leave out. A skeleton is used only to create a doc that does not exist yet: a doc that already exists keeps its own sections and is never reshaped to it.

---

## User messages that trigger this skill

- "Explain this legacy codebase and fill the harness docs"
- "Update my graph after these changes" / "Refresh graphify-out"
- "Reinstall graphify and rebuild the graph"
- "I refactored auth — update the knowledge graph"
- "Remove ghost duplicate nodes from the graph"
- "Graphify shows skill version mismatch — fix it"

---

## Permission prompts

Ask before any install, graph write or write to `docs/harness/`. Examples:

- Graphify is not on PATH. **May I install it with `uv tool install graphifyy`?** (Official package: `graphifyy`; CLI: `graphify`.)
- Python 3.10+ is missing. **May I install Python 3 using the OS package manager?**
- `uv` is missing. **May I install `uv` (recommended), or prefer `pipx install graphifyy` instead?**
- `graphify-out/` exists but `check-update` shows 12 changed files. **May I run `graphify update .`?**
- You mentioned a large refactor and duplicate nodes. **May I run `graphify extract . --force` to rebuild the graph?**
- Integration is missing. **May I run `graphify opencode install`, then merge the `.opencode/opencode.json` it generates into `.opencode/opencode.jsonc` and delete the generated file?**
- Version mismatch detected. **May I run `uv tool upgrade graphifyy` and refresh the OpenCode integration?**
- Two of the final harness docs already exist: `docs/harness/architecture_rules.md` (sections: Purpose, System context, Layers, Data flow; last changed 2026-03-02) and `domain_invariantes.md` (sections: Purpose, Orders, Payments; last changed 2026-05-19). Each of them gets an incremental update only: what changed since that date is added or updated in place (`architecture_rules.md`: 14 files changed, in `src/billing/` and `src/auth/`; `domain_invariantes.md`: 6 files changed, in `src/billing/`), and every other line stays exactly as it is. `code_conventions.md` and `operational_constraints.md` do not exist yet and will be created from their templates. **May I write these four under `docs/harness/`?**

If the user declines an install or a graph write, stop and offer manual commands:

```bash
graphify update .
# or full rebuild:
graphify extract . --force
```

If the user declines the `docs/harness/` writes, skip Step 6 and say so; the graph steps do not depend on it.

---

## Change set of an existing doc

What changed in the project since an existing final harness doc was last written — paths only, collected in Step 1 and used to scope Step 6:

```bash
doc=docs/harness/architecture_rules.md
skip=(':!docs/harness' ':!graphify-out' ':!.claude' ':!.cursor' ':!.opencode')
base=$(git log -1 --format=%H -- "$doc")                    # last commit that touched the doc
git diff --name-status "$base" -- . "${skip[@]}"            # added / modified / deleted since (uncommitted changes included)
git ls-files --others --exclude-standard -- . "${skip[@]}"  # new files not tracked yet
```

No commit for the doc (`base` is empty) or no git — the files newer than the doc; this lists additions and changes only, not deletions:

```bash
find . -type f -newer "$doc" -not -path './.git/*' -not -path './docs/harness/*' -not -path './graphify-out/*' \
  -not -path './.claude/*' -not -path './.cursor/*' -not -path './.opencode/*'   # plus the project's dependency and build folders
```

An empty list means that doc is left as it is.

---

## Incremental vs force — decision table

| Signal | Prefer |
|--------|--------|
| Few files changed; small fixes | `graphify update .` |
| `check-update` shows minor pending changes | Incremental |
| Large refactor; many files moved/deleted | `graphify extract . --force` |
| Ghost duplicates; same entity twice in graph | `graphify extract . --force` |
| Graph has fewer nodes after refactor (old nodes linger) | `graphify update . --force` |
| JSON OK; only communities/clustering stale | `graphify cluster-only .` |
| Semantic extraction fails (no API keys) | Ask, then AST: `graphify update . --no-cluster` + `graphify cluster-only .` |

When unsure, ask once: **"Incremental update or full rebuild with --force?"**

---

## Graphify query examples

Run from the project root when `graphify-out/graph.json` exists:

```bash
graphify query "show the auth flow" --graph graphify-out/graph.json
graphify query "what are the main business rules?" --graph graphify-out/graph.json
graphify query "which modules are central to import, payment, or reporting?" --graph graphify-out/graph.json
```

---

## Evidence-backed bullets

**Weak (no evidence):**

- The system uses event-driven architecture everywhere.

**Better:**

- **Fact:** HTTP handlers in `app/api/` delegate to services in `services/` (see `app/api/orders/route.ts`, `services/order_service.ts`).
- **From graph:** `GRAPH_REPORT.md` clusters "checkout" with `PaymentAdapter` (graphify-out).
- **Unknown:** Whether outbox or idempotency is guaranteed—confirm in `...` or DB migrations.

---

## Sample output summary

```
Graph action: incremental update (`graphify update .`)
graphify-out/: graph.json, GRAPH_REPORT.md, graph.html updated
Graph mode: full semantic extraction
Harness (docs/harness/):
  architecture_rules.md — updated (14 files changed since 2026-03-02): added section "Integrations"
    (Stripe webhooks); updated "Layers", "Data flow"; flagged in "Data flow": "every write goes
    through OrderService" (src/billing/refund.ts writes directly)
  domain_invariantes.md — updated (6 files changed since 2026-05-19): updated "Payments" (refund
    window 30 → 14 days, src/billing/policy.ts); nothing added
  code_conventions.md, operational_constraints.md — created
  *_template.md untouched
```

After CLI-only fix (graph already current):

```
Graph action: CLI upgrade (`uv tool upgrade graphifyy`) + `graphify opencode install`
graphify-out/: unchanged (check-update reported no pending changes)
Harness (docs/harness/): operational_constraints.md — updated (2 files changed since 2026-06-11):
  updated "Environments and configuration"; architecture_rules.md, code_conventions.md,
  domain_invariantes.md left as is (no change since they were last written)
```

---

## Skeleton: `docs/harness/architecture_rules.md`

```markdown
# Architecture (from legacy analysis)

## Purpose

## System context

- Runtime / framework:
- Main entrypoints:

## Module boundaries

- …

## Request and data flows

- …

## Integrations

- …

## Architectural decisions

- Decision:
  - Rationale (evidence):

## Open questions

- …
```

---

## Skeleton: `docs/harness/code_conventions.md` (seven pillars)

```markdown
# Go — Code conventions

## Formatting
<!-- gofmt, comments; legacy divergences cited with graph evidence -->

## Naming

## Errors

## Structure

## Interfaces

## Tests
<!-- where the legacy tests actually live vs the target layout -->

## Quality and Static Analysis
<!-- babylon-gardens tools + thresholds for the stack; legacy debt as Accepted Risk, never silenced -->
```

Headings are the seven pillars shared by every template in `docs/harness/code_conventions/`; legacy divergences go inside the section they belong to, never in an extra section.

---

## Skeleton: `docs/harness/domain_invariantes.md`

```markdown
# Domain invariants (from legacy analysis)

## Purpose

## Core entities and relationships

## Business rules

- Rule:
  - Enforcement (code path / DB constraint):

## State machines or lifecycles

## Permissions and roles

## Edge cases and failures

## Open questions

- …
```

---

## Skeleton: `docs/harness/operational_constraints.md`

```markdown
# Operational constraints (from legacy analysis)

## Purpose

## Environments and configuration

## External services and quotas

## Jobs, queues, schedules

## Storage and data retention

## Deployment and runtime assumptions

## Observability

## Security and compliance notes (factual only)

## Open questions

- …
```

---

## Optional: `especs/<project-name>_legacy.md` (only if user requests)

```markdown
# <Project> — legacy overview

## Executive summary

## Architecture snapshot

## Primary use cases

## Business rules overview

## Risky or complex areas

## How to navigate the codebase

## Suggested follow-ups

## References

- graphify-out/GRAPH_REPORT.md
- Key source paths: …
```
