# AGENTS.md

Entry point for OpenCode. It maps the kit under `.opencode/` — rules, harness, agents, sub-agents and skills — and says what to read and when. It holds no rule text of its own: the files it points to are the source of truth.

Never put environment variables, passwords or other secrets in this file.

## 1. Rules (`.opencode/rules/`)

Rules are binding. The always-on rules are injected into every session — primary agents and sub-agents — through `instructions` in `.opencode/opencode.jsonc`, so they are already in context: do not re-read them, obey them.

| Rule | Loaded | Governs |
|------|--------|---------|
| `all-for-harness.md` | always | `docs/harness/` is binding; docs → especs → code; feature gate |
| `graphify-first.md` | always | Query Graphify before inferring anything about the code |
| `babylon-gate.md` | always | Quality gate and Lefthook are never bypassed or altered |
| `persisted-tester.md` | always | Existing tests are never edited or removed by an agent (one limited exception, written in the rule: `ingegnere`) |
| `dont-write-env.md` | always | Never touch `.env`; only `.env.example` |
| `enforces-english.md` | always | Skills, docs, especs, agents and TDD phases are written in English |
| `less-talk.md` | always | Do only what was asked; short answers |
| `llm-payloads-toon.md` | always | Data passed to an LLM is TOON, never JSON |
| `api-pydantic-schemas.md` | **on demand** | Explicit Pydantic request/response models (Python APIs) |
| `python-uv-package-manager.md` | **on demand** | `uv` only for Python packages and environments |
| `nest-conventions.md` | **on demand** | NestJS conventions |
| `raster-boundaries.md` | **on demand** | Image generation never renders text; final logos, charts and diagrams are vector work |

On-demand rules are read, in full, before planning or editing when their condition holds:

- `.opencode/rules/nest-conventions.md` — the target is Nest (`@nestjs/core` in the dependencies, or a root `CONTEXT.md` marked AI-First).
- `.opencode/rules/python-uv-package-manager.md` — the target has Python of its own (`pyproject.toml`, `uv.lock`, `requirements*.txt` or `*.py` outside `.claude/`, `.cursor/`, `.opencode/`).
- `.opencode/rules/api-pydantic-schemas.md` — that Python target exposes an API.
- `.opencode/rules/raster-boundaries.md` — the task generates or edits a raster image (the `affresco` skills).

If a rule file listed here is missing, say so and proceed only with what exists. Never invent a rule.

## 2. Harness (`docs/harness/`)

The harness docs are written by the human (in brownfield, inferred by `legacy-explainer` — see below) and are binding (rule `all-for-harness`). Before planning or editing, identify which kinds of change the task touches and read the matching docs — only those:

| Kind of change | Read |
|----------------|------|
| Architecture | `docs/harness/architecture_rules.md` |
| Code style / conventions | `docs/harness/code_conventions.md` |
| Anti-patterns | `docs/harness/forbidden_patterns.md` |
| Tests | `docs/harness/testing_expectation.md` |
| Deployment | `docs/harness/deployment_rules.md` |
| Domain logic | `docs/harness/domain_invariantes.md` |
| Operations | `docs/harness/operational_constraints.md` |
| New feature / feature change | `docs/harness/features/feature-{name}.md` |

Order of work: `docs/harness/` (human) → `especs/` (AI, derived from the docs) → code (derived from both) → Graphify. Never the reverse.

- A generic best practice that conflicts with a harness doc loses.
- A task that violates a harness constraint is stopped and reported, not implemented.
- No new feature without its `feature-{name}.md` holding the user's four answers; the agent never fills them in.
- AI-generated documentation goes to `especs/`, never to `docs/`. One exception, written in `all-for-harness`: in brownfield, the `legacy-explainer` skill, invoked by the user, writes the inferred harness docs under `docs/harness/` (never the `*_template.md` files).
- No `docs/harness/` yet: say so, and point the user to the `harness-create` skill (greenfield) or `legacy-explainer` (brownfield).

## 3. Agents and sub-agents (`.opencode/agents/`)

Primary agents are started **only by the user** (agent switcher, or `opencode run --agent <name>`). No agent starts another primary agent; the handoff between them is a file plus a message telling the user which agent to switch to.

| Primary agent | Owns | Sub-agents it may spawn |
|---------------|------|-------------------------|
| `inventore` | Ideation: the Schizzo in `especs/scuola/` (`scuola` skill) | `astrolabio` (web research), `avversario` (adversarial lens) |
| `scultore` | DB + Backend waves from `especs/design-docs/implementation.md`: Red (`tester`) → Green (`design-patterns-coder`) | `cinzel` (one lane, one phase) |
| `pittore` | Frontend (`amaterasu` cast/paint, `affresco` for the images it needs), Graphify, `sistina-arch`, harness audit | `brush` (one frontend area), `canva` (performance + browsers), `scribe` (`legacy-explainer`) |
| `ingegnere` | Quality and security gate (`babylon-gardens`), fixes across the codebase | `squadra` (one audit, findings only) |

Sub-agent rules:

- A sub-agent is spawned only by its parent, with the `subagent` tool, and only for the job in its own file. The `permissions` block of each agent file enforces this pairing.
- Sub-agents never spawn sub-agents and never ask the user: open decisions go back to the parent in the report.
- Rules and harness bind sub-agents exactly as they bind the parent. `babylon-gate` and `persisted-tester` have no sub-agent exception.
- Parents pass **paths, never file contents**, and verify a report against the disk (`git status`, test run), not by rereading what the sub-agent wrote.

Flow across agents: `inventore` (Schizzo) → `harness-create` + `design-docs-creator` skills → `scultore` ⇄ `pittore` (one handoff file per wave under `especs/tdd/wave{N}/`) → `ingegnere`.

The built-in `build` and `plan` agents stay available for everything else and obey sections 1 and 2 the same way.

## 4. Skills (`.opencode/skills/`)

Skills are loaded lazily: read `.opencode/skills/<name>/SKILL.md` (or load it with the `skill` tool) right before the first step that needs it, never all upfront. Grouped skills live below their group folder. `controspia`: one level down for `owasp-audit`, `api-audit`, `container-audit`, `finding-triage` and `incident-triage` (`.opencode/skills/controspia/<skill>/SKILL.md`), two levels down for the offensive skills `osint-recon`, `recon`, `red-legio` and `web-pentest` (`.opencode/skills/controspia/offensive/<skill>/SKILL.md`) and for `.opencode/skills/controspia/report/security-comms/SKILL.md`. `amaterasu`: `.opencode/skills/amaterasu/{cast,paint,sugoi}/SKILL.md`; `amaterasu/_jutsu/*` are internal modules, loaded only when cast, paint or sugoi ask for them. `affresco`: `.opencode/skills/affresco/{briefing,install}/SKILL.md`; the other files of the folder (`instructions-example.md`, `quality-example.md`, `symptom-fixes.md`, `install/connections.md`) are lookups, read one section at a time when `briefing` or `install` asks for them. `affresco-briefing` creates and edits raster images under the `raster-boundaries` rule and is called by the user, by `pittore` or by `amaterasu` cast and paint; `affresco-install` connects the image generator.

## 5. Tool names

The kit is shared with Claude Code and Cursor, so some files use their vocabulary. In OpenCode:

| Written in a rule, skill or agent | Use |
|-----------------------------------|-----|
| `AskQuestion`, `AskUserQuestion` | the `question` tool |
| Agent tool, Task tool, "spawn a sub-agent" | the `subagent` tool, with the sub-agent named in section 3 |
| Plan mode | the built-in `plan` agent |
| `CLAUDE.md` | this `AGENTS.md` |
