---
name: legacy-explainer
description: >-
  Graphify companion: explains an existing codebase AND regenerates or updates
  its knowledge graph. Maintains the CLI and graphify-out/ (install,
  incremental --update, --force rebuild for refactors and ghost duplicates),
  then writes the project's harness docs under docs/harness/ (architecture
  rules, code conventions, domain invariants, operational constraints) with
  evidence-backed content, using the *_template.md files only as format
  guides. Use when the
  user explicitly invokes it, asks to explain a legacy codebase, update or
  rebuild the graph, or refresh graphify-out/ and harness docs.
disable-model-invocation: true
---

# Legacy Explainer (Graphify: explain + update graph + harness docs)

## When to use

- Apply **only when the user explicitly invokes this skill**, unless the same message says otherwise.
- **Explain mode**: brownfield understanding, documentation refresh, keeping the harness docs consistent with the code.
- **Update mode**: after code changes that stale `graphify-out/` (features, fixes, refactors), ghost duplicates, CLI reinstall/upgrade, or skill version mismatch.
- Most invocations do both: update the graph, then re-explain (write the harness docs this skill owns — see Step 6; one that already exists is never replaced, it only receives an incremental update for what changed since it was last written).
- Run by a sub-agent for a graph refresh (Pittore's scribe): the graph only — Steps 1–5. Step 6 runs only when its prompt says the user asked for the harness docs.
- **Out of scope**: explaining a single small function without a project-wide pass; deleting `graphify-out/` (`graphify uninstall --purge` only on explicit request).

Follow always-apply project rules (including harness gates under `.opencode/rules/`). On a Nest target, also follow `nest-conventions`.

## Language

All text and documents this skill creates must be written in **English**, even when the prompt, plan, or source document is in another language. Product names, paths, identifiers, and quoted user answers stay verbatim.

## Execution order (mandatory)

```
1. Diagnose: CLI, graphify-out/, integration, pending changes
2. If install or graph write needed → STOP → ask permission
3. Fix CLI if needed → refresh project integration
4. Build/update graph (initial | incremental | force | cluster-only | AST fallback)
5. Verify outputs (graph.json + GRAPH_REPORT.md)
6. Explain: read + query graph, verify source → create the missing harness docs, update the existing ones incrementally
```

### Gate: no harness output without Graphify

Before `graphify-out/` exists with `graph.json` and `GRAPH_REPORT.md`:

- Do **not** read the codebase to draft or update harness docs.
- Do **not** create or edit any file under `docs/harness/`.
- Do **not** fall back to "source inspection only" as a substitute for the graph.

If Graphify is unavailable and the user declines install, **stop**: explain what's missing and offer the exact commands they can run later.

## Step 1 — Diagnose (read-only)

1. `graphify --version` / `which graphify` — CLI on PATH?
2. `graphify-out/graph.json` + `graphify-out/GRAPH_REPORT.md` — graph exists and matches this repo?
3. Project integration for this host (OpenCode) — the graphify section in `AGENTS.md`, `.opencode/plugins/graphify.js` and its `plugin` entry (from `graphify opencode install`, which writes that entry to `.opencode/opencode.json`; this skill then folds it into the kit's `.opencode/opencode.jsonc` — see Step 3). A leftover `.opencode/opencode.json` next to `opencode.jsonc` is a finding. Never install another host's integration.
4. If the graph exists: `graphify check-update .` — pending file changes?
5. Which of the four final harness docs this skill writes already exist (`docs/harness/architecture_rules.md`, `code_conventions.md`, `domain_invariantes.md`, `operational_constraints.md`) — for each one found, its sections (headings), when it last changed and its **change set**: the project files added, changed or removed since then, as a list of paths (commands in [examples.md](examples.md), "Change set of an existing doc"). Do not open those files yet.

Record findings for the permission prompt. Do not install or write yet.

## Step 2 — Permission gate (always)

**Stop and ask** before:

- installing Python (3.10+), `uv`, `pipx`, or `graphifyy` (official PyPI name; CLI is `graphify`),
- any command that **writes** to `graphify-out/` (extract, update, cluster-only, rebuild),
- refreshing project integration (`graphify opencode install`), together with merging the `.opencode/opencode.json` it generates into `.opencode/opencode.jsonc` and deleting the generated file (Step 3),
- creating or appending to `.graphifyignore`,
- any write to `docs/harness/` (Step 6). In the question, state doc by doc what this run will do: a final harness doc that already exists (Step 1, item 5) receives an **incremental update** — say so, give its change set in one line (how many files, in which areas) and say that every line those changes do not touch stays exactly as it is; a doc that does not exist yet is **created** in the format of its `*_template.md` guide. An existing doc with an empty change set is not written.

While waiting: no repo exploration for harness content, no writes to `docs/harness/*`. On Linux/WSL prefer `python3`; never silently install OS packages. Prompts and examples: [examples.md](examples.md).

## Step 3 — CLI install / reinstall / upgrade (when needed)

Only if diagnosis shows missing/broken CLI, version mismatch, or the user asked for an upgrade:

| Manager | Install/Reinstall | Upgrade |
|---------|-------------------|---------|
| **uv** (preferred) | `uv tool install graphifyy` (`--force` to reinstall) | `uv tool upgrade graphifyy` |
| **pipx** | `pipx install graphifyy` / `pipx reinstall graphifyy` | `pipx upgrade graphifyy` |

After any CLI fix, refresh integration: `graphify opencode install`. Details: [safishamsi/graphify](https://github.com/safishamsi/graphify).

**One OpenCode config file.** `graphify opencode install` writes `.opencode/opencode.json` (the `plugin` entry for `.opencode/plugins/graphify.js`) next to the kit's `.opencode/opencode.jsonc`. OpenCode merges every config file it finds, so both would load, but the project keeps one. Right after every install, when `.opencode/opencode.jsonc` exists (approved in Step 2):

1. Read the generated `.opencode/opencode.json` and copy each top-level key into `.opencode/opencode.jsonc`, editing it as text so its comments and existing keys stay: a missing key is added; an array (`plugin`) gains only the entries it does not have yet; an existing value that differs is kept and reported, never overwritten.
2. Check that `opencode.jsonc` still parses and holds every entry of the generated file, then delete `.opencode/opencode.json`.

`.opencode/plugins/graphify.js` and the `AGENTS.md` section stay where the installer wrote them. With no `opencode.jsonc` in the project, leave the generated `opencode.json` alone. The installer only knows `opencode.json`: after a `graphify opencode uninstall`, remove the `plugin` entry from `opencode.jsonc` by hand.

## Step 4 — Build or update the graph

**Kit folders stay out of the graph.** Before any command of this step, make sure `.graphifyignore` at the repo root (gitignore syntax) lists `.claude/`, `.cursor/`, `.opencode/`; append the missing lines, never rewrite the file. Those folders hold the agent kit — skills with their own scripts and templates — not the project: indexed, they outnumber the project's own nodes and become its god nodes. A graph built without these lines is rebuilt with `graphify extract . --force`.

Pick **one** strategy; ask once if unclear (incremental vs full rebuild):

| Scenario | Command |
|----------|---------|
| No `graphify-out/` yet (initial build) | `graphify .` |
| Few changes / small fixes | `graphify update .` |
| Large refactor, ghost duplicates, stale nodes after deletions | `graphify extract . --force` (or `graphify update . --force`) |
| JSON OK, only clustering stale | `graphify cluster-only .` |
| No LLM backend (ask first) | `graphify update . --no-cluster` then `graphify cluster-only .` |

Prefer **incremental** when `check-update` shows minor changes; prefer **`--force`** on ghost duplicates or broad refactors.

## Step 5 — Verify

1. `graphify-out/graph.json` and `GRAPH_REPORT.md` exist and were updated (mtime/content).
2. Note mode (full semantic vs AST-only) and commit/hash from `GRAPH_REPORT.md`.

If verification fails: stop, report errors and manual recovery commands — do **not** proceed to harness docs.

## Step 6 — Explain: read graph, write the harness docs

1. Read `graphify-out/GRAPH_REPORT.md`; query gaps: `graphify query "..." --graph graphify-out/graph.json` (auth flow, business rules, central modules).
2. Read the existing harness docs if present (`docs/harness/architecture_rules.md`, `code_conventions.md`, `domain_invariantes.md`, `operational_constraints.md`) — they override guesswork when reconciling.
3. Open and verify important **source files** for security, auth, and money paths; never trust the graph alone there.
4. Write the **final** harness docs. A doc that does not exist yet is **created**, in the writing style and format of its `*_template.md` guide; one that already exists is never replaced — it receives an **incremental update** (rules below the list):
   - `docs/harness/architecture_rules.md` — guide: `docs/harness/architeture_rules_template.md`
   - `docs/harness/code_conventions.md` — a single file for the whole project, instantiated from the kit's `docs/harness/code_conventions/{stack}_template.md` for the stack detected in the code (predominant stack if several; files under `.claude/`, `.cursor/`, `.opencode/` are the kit's and never count as the project's code), else from `generic_template.md` keeping cohesion with the conventions the code already uses; always the seven pillars (Formatting, Naming, Errors, Structure, Interfaces, Tests, Quality and Static Analysis). Never ask which template in brownfield; never create a `{stack}_template.md`
   - `docs/harness/domain_invariantes.md` — guide: `docs/harness/domain_invariants_template.md`
   - `docs/harness/operational_constraints.md` — guide: `docs/harness/operational_constraints_template.md`

   The `*_template.md` files are guides for writing and format only: read them, never create, edit, rename or delete one (`features_template.md` and the `code_conventions/` templates included). When a guide is not in the repo, use the matching skeleton in [examples.md](examples.md) and say so.

   **Incremental update of a doc that already exists** — only what was done since the doc was last written goes in; fewer tokens spent and a doc that stays consistent are the point:
   - Scope items 1 and 3 to the doc's change set (Step 1, item 5): query the updated graph for those paths and what they connect to, to see what is new, changed or removed, and open only the source files that confirm it. Do not re-derive the rest of the project and do not re-read code the change set does not reach. An empty change set means no edit to that doc.
   - **Add** what is new in the section where it belongs, in the doc's own style; open a new section only when no existing one fits.
   - **Update** in place the statements those changes made inaccurate. A statement the code no longer supports is corrected to the current fact or, when the current fact is not clear from the graph and the source, kept and flagged in place with a short note (what no longer backs it, with the path). Never drop one silently: the summary names each one and says whether it was updated or flagged.
   - Leave every other line exactly as it is — wording, order, formatting, manual edits and sections the graph does not back included. Do not reformat the doc to its guide, reorder it or reword unchanged text.
   - Apply targeted edits to the file; never write it again whole.
5. **Features harness** (`docs/harness/features/feature-{name}.md`, per `docs/harness/features_template.md`): create/update **one file per feature**, individually — feature files are never consolidated into one file.
   - For features identified in the graph, fill Depends on / Description / Flow from Graphify evidence, citing the sources. A new file uses the template's English section names; a file that already has the earlier Portuguese ones keeps them — mapping in [`harness-create`](../harness-create/SKILL.md), "Feature file section names".
   - For **new** features (brownfield: the feature being added and how it relates to the existing project), the 4 mandatory questions (describe, problem, solution + trade-offs, example/context) must still be answered **by the user** — graph evidence informs but never replaces the answers. Features without user answers stay pending; do not fabricate them.
6. Generate `especs/<project-name>_legacy.md` **only** if the user explicitly asked for that narrative.

**Nest target** (`@nestjs/core`, `CONTEXT.md` AI-First, or `nest-conventions`): Graphify **is** the derived architecture IR. Progressive disclosure — `GRAPH_REPORT.md` + `graphify query` for the feature, then that feature folder, then direct deps; do not dump the app. Encode kit `nest-conventions` + `CONTEXT.md` into the harness docs created in this step, and into an existing one only inside its incremental update (Explicit Dependency Architecture, not MVC). Record violations (`@Global()`, distant tokens, god modules, `ModuleRef.get()` as DI). Do not write a hand-maintained `ARCHITECTURE.md` that duplicates the graph.

**What this skill may write under `docs/harness/` — nothing else:**

| Path | What a run does |
|------|-------------|
| `architecture_rules.md`, `code_conventions.md`, `domain_invariantes.md`, `operational_constraints.md` | Missing: created in the format of its `*_template.md` guide. Existing: incremental update only (item 4) — what changed since it was last written is added or updated in place, every other line stays as it is; never replaced whole |
| `features/feature-{name}.md` | Created or updated one file at a time (item 5); the user's answers to the 4 questions are never rewritten |

Never touched, on any run: every `*_template.md`, and the harness docs this skill does not own (`forbidden_patterns.md`, `testing_expectation.md`, `deployment_rules.md`).

Skeletons: [examples.md](examples.md).

## Guardrails

- Never run `graphify uninstall --purge` unless explicitly requested.
- When writing the harness docs, always keep the unidirectional data flow rule (data cycles/loops only when the alternatives are more complex, more abstract, or require significantly more code, or on explicit user request). Cycles found in the graph are documented as violations or justified exceptions — never as grounds to remove or weaken the rule.
- Never install tooling or write to `graphify-out/` / `docs/harness/` before the permission gate.
- Never replace a final harness doc that already exists, whole or section by section, and never reformat, reorder or reword its unchanged lines: it only receives the incremental update of Step 6, item 4.
- If the user only wants a graph refresh without docs, skip Step 6 and say so; if they only want docs and the graph is current, start at Step 6 — after Step 1, item 5 and the Step 2 gate for the `docs/harness/` writes.
- **Nest**: follow `nest-conventions` + `CONTEXT.md` when encoding the harness docs; do not fall back to MVC; do not treat per-feature layer folders as global DDD/Clean.

## Output contract

- Harness docs readable by humans and agents; clear sections and bullets.
- **Facts vs assumptions** labeled; open questions listed with what to read next.
- **Evidence** cited: `graphify-out/GRAPH_REPORT.md`, `graph.json`, and source paths for non-obvious claims.
- End with a short summary: graph action taken (install/incremental/force/cluster-only/AST-only), `graphify-out/` files touched, graph mode + commit/hash, harness docs per doc (final names under `docs/harness/`) — created, or updated with the sections added and the sections updated, or left as is (empty change set) — and every statement the code no longer supports with whether it was updated or flagged, feature files created/updated under `docs/harness/features/` and the ones **pending** user answers to the 4 questions, manual commands for anything skipped or failed.
