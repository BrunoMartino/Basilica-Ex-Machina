---
name: harness-create
description: >-
  Interactively creates the project harness docs (architecture rules, coding
  conventions, forbidden patterns, testing expectations, deployment rules,
  domain invariants, operational constraints, per-feature feature-{name}.md
  files) from the Basilica-Ex-Machina
  templates, asking the user only for what the prompt context does not
  provide, and installs the all-for-harness rule alongside them (and
  nest-conventions when the target is NestJS). Use when starting a new
  project, bootstrapping docs/harness/, or when the user asks to create or
  fill harness docs.
disable-model-invocation: true
---

# Harness Create

Builds the `docs/harness/` documents for a project **step by step**, one doc at a time, and finishes by installing the `all-for-harness` rule so the project is bound to them. Nest targets also get `nest-conventions` (Explicit Dependency Architecture — not the MVC template default).

For **brownfield** projects with existing code, prefer [`legacy-explainer`](../legacy-explainer/SKILL.md) (evidence from Graphify). This skill is for **greenfield** or docs-first setups.

## Language

All text and documents this skill creates must be written in **English**, even when the prompt, plan, or source document is in another language. Product names, paths, identifiers, and quoted user answers stay verbatim.

## Source templates

| Template (this kit) | Target document |
|---------------------|-----------------|
| `docs/harness/architeture_rules_template.md` | `docs/harness/architecture_rules.md` |
| `docs/harness/code_conventions/{stack}_template.md` (fallback `generic_template.md`) | `docs/harness/code_conventions.md` (a single file for the whole project) |
| `docs/harness/forbidden_patterns_template.md` | `docs/harness/forbidden_patterns.md` |
| `docs/harness/testing_expectations_template.md` | `docs/harness/testing_expectation.md` |
| `docs/harness/deployment_rules_template.md` | `docs/harness/deployment_rules.md` |
| `docs/harness/domain_invariants_template.md` | `docs/harness/domain_invariantes.md` |
| `docs/harness/operational_constraints_template.md` | `docs/harness/operational_constraints.md` |
| `docs/harness/features_template.md` | `docs/harness/features/feature-{name}.md` (one file per feature, never monolithic) |

If the templates are not in the current repo, fetch them from `Basilica-Ex-Machina` (see `get-my-tools`) or ask the user where they live.

## Feature file section names

`docs/harness/features_template.md` is written in English. A `feature-{name}.md` created from its earlier Portuguese version stays valid: wherever a skill reads, updates or validates a feature file, the two names of a row below are the same section (or question). Match a heading by its name — the text in parentheses is optional. New files are written with the English names; an existing file keeps the names it already has: never rename its headings and never mix the two sets in one file.

| English (written in new files) | Portuguese (accepted in existing files) |
|--------------------------------|------------------------------------------|
| `### Depends on` | `### Depende de` |
| `### Description` | `### Descrição` |
| `### Problem` | `### Problema` |
| `### Solution and trade-offs` | `### Solução e trade-offs` |
| `### Flow (given/when/then)` — Given / When / Then | `### Fluxo (given/when/then)` — Dado / Quando / Então |
| `### Error cases (explicit, never left implicit)` | `### Casos de erro (explícitos, não deixar implícito)` |
| `### Acceptance criteria (what proves it is done)` — `- [ ] Test:` | `### Critério de aceite (o que prova que está pronto)` — `- [ ] Teste:` |
| `### Example / context` | `### Exemplo / contexto` |
| `### Suggested Design Patterns (Gang of Four)` | `### Design Patterns (Gang of Four) Sugerido` |
| 1 - How do you describe the feature? | 1 - Como descreve a feature? |
| 2 - What problem does it objectively solve? | 2 - Qual problema objetivamente ela resolve? |
| 3 - What is the expected solution? Which trade-offs does it involve? | 3 - Qual a solução esperada? Quais trade-offs ela envolve? |
| 4 - What example or context do we have of the problem and the solution? | 4 - Qual exemplo ou contexto temos do problema e da solução? |

## Workflow

Copy and track progress:

```
- [ ] Step 1: Extract known context from the prompt/conversation
- [ ] Step 2: Ask ONLY for missing information (AskQuestion)
- [ ] Step 3: Generate each harness doc, one at a time, confirming with the user
- [ ] Step 3b: Map features — ask the 4 questions per feature, one feature-{name}.md each
- [ ] Step 3c: Validate feature files (4 user answers, dependencies, acceptance criteria)
- [ ] Step 4: Install .opencode/rules/all-for-harness.md (and nest-conventions if Nest) and register them in .opencode/opencode.jsonc
- [ ] Step 5: Summary — docs written, features mapped/pending, open placeholders left for the user
```

### Step 1 — Extract known context

Before asking anything, mine the prompt, conversation, and repo (README, manifests, existing code) for:

- Language, framework, runtime, package manager
- **Stack**, from the code signals (`go.mod`/`*.go` → Go; `package.json` + `tsconfig.json`/`*.ts` → TypeScript; `composer.json`/`*.php` → PHP; `pyproject.toml`/`uv.lock`/`*.py` → Python; `*.csproj`/`*.sln`/`*.cs` → C#). Source files count only when they are the repo's own: never the agent-kit folders (`.claude/`, `.cursor/`, `.opencode/`, which ship `.go`/`.py`/`.php`/`.js` files of their own), `node_modules/`, `vendor/`, virtualenvs or build output. With code present, detection is authoritative — never ask; with several stacks, the predominant one (most source files) selects the template. No code yet — a repo whose only source files are the kit's included — → ask in Step 2.
- Architectural style (default is simple MVC per the templates; **Nest exception below**)
- Whether the target is Nest (`@nestjs/core`, `CONTEXT.md` AI-First, or `nest-conventions` rule)
- Business domain and core entities
- Test runner and testing culture
- Deploy target (VPS, k8s, serverless, shared hosting…)
- Compliance/data sensitivity (PII, payments, health)

**Never ask for something the context already answers.**

**Nest target** (any of: `@nestjs/core`, `CONTEXT.md` with Explicit Dependency Architecture, `.opencode/rules/nest-conventions.md` / `.cursor/rules/nest-conventions.mdc`): architectural style is **NestJS Explicit Dependency Architecture** (feature-first). Do **not** ask MVC vs other. Do **not** treat per-feature `application/` `domain/` `infrastructure/` as enabling global DDD/Clean — that locality is allowed by nest-conventions for complex features only. Read kit `nest-conventions` + project/`nest-project` `CONTEXT.md` and encode them into `architecture_rules.md`, `code_conventions.md`, `forbidden_patterns.md`, and `testing_expectation.md` (unit = direct construction; integration = `TestingModule`; e2e = Nest app).

### Step 2 — Ask only the gaps

Use the AskQuestion tool with the unanswered items. Question bank (pick only what is missing):

| Doc | Questions to fill gaps |
|-----|------------------------|
| architecture_rules | Architectural style? (MVC default / other — **skip if Nest**: Explicit Dependency Architecture.) Modules or bounded areas? Any DDD/Clean exception explicitly enabled? (Nest feature folders are not that exception.) |
| code_conventions | **Only when no code exists yet**: one AskQuestion listing every `*_template.md` in `docs/harness/code_conventions/` — "Which file do you want as the project's code conventions?" (single answer). Never pick for the user. With code present: do not ask; detection decides. When the result is `generic_template.md`: its `TBD:` items (formatter, casing table, test suffix, error shape). |
| forbidden_patterns | Anything forbidden beyond the defaults (DDD/Clean/CQRS global, vague Manager/Helper, etc.)? |
| testing_expectation | Test runner? Coverage focus (behavior vs implementation)? E2E in scope? |
| deployment_rules | Deploy target and pipeline? Feature flags available? Migration policy? |
| domain_invariantes | Core business rules that must never break? (ask for 2–3 concrete examples) |
| operational_constraints | Latency/SLA targets? External services + rate limits? Data retention/PII rules? |
| features | Per feature, the 4 mandatory questions: 1) How do you describe the feature? 2) What problem does it objectively solve? 3) What is the expected solution? Which trade-offs does it involve? 4) What example or context do we have of the problem and the solution? |

Batch questions into a single AskQuestion call when possible. If the user answers "don't know yet", keep the template placeholder and mark it as an open item for the summary.

**Exception for features**: the 4 answers must come from the user — they cannot be invented or complemented by the agent, and "don't know yet" does not produce a placeholder-filled file. The feature stays **pending** (listed in the summary) until the user answers.

### Step 3 — Generate docs one at a time

For each document, in the table order:

1. Copy the template structure (do **not** invent new sections).
2. Fill it with context + answers; keep it concrete and short — these docs are read by agents on every relevant change, so avoid filler prose.
3. Replace only what is known; leave unanswered fields as explicit placeholders (`TBD:` + what is needed).
4. Show the doc (or a diff) and confirm before moving to the next one. If the user says "generate all without confirming", proceed straight through.

**Code conventions** — write the single `docs/harness/code_conventions.md` for the whole project from one template in `docs/harness/code_conventions/`:

- Code present: the template of the detected stack when `docs/harness/code_conventions/` has one (today: `go_template.md`, `csharp_template.md`); otherwise `generic_template.md`, filled for that stack and keeping cohesion with the conventions already in use in the code.
- No code yet: the file the user picked in Step 2.
- Copy the template whole and adapt only what the project context justifies; never dilute an opinionated rule.
- The file keeps the seven pillars, in order, with the exact headings: Formatting, Naming, Errors, Structure, Interfaces, Tests, Quality and Static Analysis. No section removed, renamed, merged, reordered or added — the generic template included.
- Never create a new `{stack}_template.md` — stack templates are written manually by the user.

### Step 3b — Map features (critical harness)

After the seven docs, map the project's features into `docs/harness/features/` following `docs/harness/features_template.md`:

1. List candidate features from the context (and let the user add more).
2. For **each** feature, ask the 4 mandatory questions and record the user's answers verbatim.
3. Write one `docs/harness/features/feature-{name}.md` per feature — never a monolithic file — including: Depends on, Description, Flow (given/when/then), Error cases, Acceptance criteria, Example / context, and agent-suggested Design Patterns (GoF) derived from the 4 answers. A new file uses the English section names; a file that already exists with the Portuguese ones is updated with those (see "Feature file section names").
4. In **greenfield** projects, repeat the loop until the maximum of features is mapped **before** the design docs phase starts. In **brownfield**, map the new feature and how it relates to the existing project.

### Step 3c — Validate feature files

Before the summary, check every `feature-{name}.md` — a section counts under either of its names in "Feature file section names":

- All 4 answers are present and came from the user (none agent-invented).
- Every entry in "Depends on" points to an existing `feature-{name}.md`.
- "Acceptance criteria" exists with testable checklist items.

Files failing validation go to the pending list — do not silently fill the gaps.

### Step 4 — Install the all-for-harness rule

Write `.opencode/rules/all-for-harness.md` into the target project (copy from this kit's `.opencode/rules/all-for-harness.md`). This rule makes the docs **binding**: agents must read and follow them before architectural, testing, deployment, or domain changes.

On OpenCode a rule file is inert until it is registered, so register it in the same step: add `.opencode/rules/all-for-harness.md` to the `instructions` array of the target project's `.opencode/opencode.jsonc`. Create the file when it is missing (`"$schema": "https://opencode.ai/config.json"` plus that array); never add an entry that is already there; edit it as text so its comments and other keys stay.

If the target is Nest, also install `nest-conventions` if missing — **always active**, in this host only (OpenCode): copy the kit's `.opencode/rules/nest-conventions.md` to `.opencode/rules/nest-conventions.md`. On OpenCode the frontmatter does not load a rule: it is always active only when registered, so add `.opencode/rules/nest-conventions.md` to the same `instructions` array. Nest-conventions must not contradict the generated harness — encode the conventions into the docs.

The rule and the docs are a unit — never leave the docs without the rule.

### Step 5 — Summary

Report:

- Docs written (paths)
- Features mapped (`docs/harness/features/feature-{name}.md`) and features **pending** user answers
- Placeholders / open questions left (`TBD:` items per doc)
- Rule installed at `.opencode/rules/all-for-harness.md` (and `nest-conventions` if Nest) and the `instructions` entries added to `.opencode/opencode.jsonc`

## Guardrails

- Do not fabricate business rules, SLAs, or compliance requirements — ask or leave `TBD:`.
- Never write a `feature-{name}.md` with invented answers to the 4 questions — only the user answers them.
- Never consolidate features into a single monolithic file; always one file per feature inside `docs/harness/features/`.
- `docs/harness/code_conventions.md` is always one file with the seven pillars, instantiated from a template in `docs/harness/code_conventions/`. Never create a `{stack}_template.md`; never ask which template to use when code already exists.
- Do not enable DDD/Clean/Hexagonal in `architecture_rules.md` unless the user explicitly requested it. **Nest exception**: follow `nest-conventions` (Explicit Dependency Architecture / feature-first). Per-feature `application/domain/infrastructure` for complex features is not global DDD/Clean.
- Always preserve the unidirectional data flow rule in generated `architecture_rules.md` and `forbidden_patterns.md`: data cycles/loops are only allowed when the alternatives are more complex, more abstract, or require significantly more code, or when the user explicitly requests the loop. Never drop or weaken this rule.
- Do not overwrite an existing filled harness doc without confirmation; offer a diff first.
- Keep each generated doc at or below the template's size — the value is in precision, not volume.
