<p align="center">
  <img src="assets/basilica-ex-machina.png" alt="Basilica Ex Machina" width="810" />
</p>


# Basilica Ex Machina

> *“Code is the residual product of the theory of the project’s construction.”*  
> — adapted from Peter Naur

A collection of **skills**, **rules**, **agents**, and **boilerplates** to start a project with **Claude Code**, **Cursor** or **OpenCode** already guided by conventions, guardrails, and repeatable workflows.

This is not a runnable application: it is the core of a build driven by the project itself — human-written docs, AI-derived especs, and code derived from both.

| IDE / CLI | Kit folder | Rule extension |
|-----------|------------|----------------|
| **Claude Code** | `.claude/` | `.md` |
| **Cursor** | `.cursor/` | `.mdc` |
| **OpenCode** | `.opencode/` + root `AGENTS.md` | `.md` |

Skills, agents, and rules are the same on the three hosts; what differs is the path, the rule file extension and how each host loads them. OpenCode reads the root `AGENTS.md` as its entry point, registers the always-on rules in `.opencode/opencode.jsonc` (`instructions`) and keeps each sub-agent in its own file under `.opencode/agents/`.

**Repository:** [BrunoMartino/Basilica-Ex-Machina](https://github.com/BrunoMartino/Basilica-Ex-Machina)

[Português](README.md)

## What’s included

The toolkit organizes the build **around the project as its core**: humans write the project's theory in `docs/` (with the harness in `docs/harness/`), Graphify keeps the code graph in `graphify-out/`, the AI derives the specifications in `especs/` (design docs, waves, Red/Green phases, handoffs, reports) from that theory, and only then generates code, DB, APIs and tests from `docs/harness/` + `especs/`. Skills, rules and agents are the tools; the core is always the project.

### Agents (`.claude/agents/`, `.cursor/agents/` or `.opencode/agents/`)

`inventore` (ideation) and the build triad — invoked **only by the user**, as the main thread (Claude Code: `claude --agent <name>`; Cursor: as the main agent; OpenCode: the agent switcher or `opencode run --agent <name>`), so each can spawn parallel sub-agents:

| Agent | Role |
|-------|------|
| `inventore` | Ideation, upstream of the triad: operates the `scuola` skill to turn a raw concept into a researched, stress-tested Schizzo (`especs/scuola/<projectName>Schizzo.md`) — clarifies the problem with the user, spawns "astrolabio" sub-agents for web research (community evidence mainly from Reddit, Substack and Medium) and "avversario" sub-agents for the adversarial review through the 7 lenses, and refines until the idea survives. Writes no specs, code or harness docs |
| `scultore` | Wave orchestrator: reads `especs/design-docs/implementation.md` and runs each wave — Red with `tester`, Green with `design-patterns-coder` — for the **DB and Backend** layers, with parallel "cinzel" sub-agents per lane. Never writes frontend: hands that layer to Pittore through a manual handoff (`especs/tdd/wave{N}/`) |
| `pittore` | Frontend and finishing: `/cast` (existing design system) or `/paint` (new design system) with "brush" sub-agents built on the `amaterasu` skill; keeps Graphify up to date, draws the flowchart with `sistina-arch`, checks performance and browser compatibility (Chrome/Safari/Firefox) and audits the code against the harness, flagging backend fixes to Scultore |
| `ingegnere` | Quality and security: detects the stack, installs the static-analysis toolchain (format, static, dead code, cyclomatic/cognitive complexity, security, duplication) with Lefthook running the same Quality Run, reads only the failures from the SARIF/JSON report and fixes in a loop until the gate passes — without breaking the architecture or the design patterns. Spawns "squadra" sub-agents for the `controspia` audits and `coupling-analizer` |

Sub-agents are spawned only by their parent agent, never by the user. In Claude Code and Cursor the parent spawns them as general-purpose sub-agents from its own instructions; in OpenCode each one is a file in `.opencode/agents/`:

| Sub-agent | Parent | Job |
|-----------|--------|-----|
| `astrolabio` | `inventore` | Web research on one angle of the Schizzo |
| `avversario` | `inventore` | Adversarial review of the Schizzo through one lens, in a fresh context |
| `cinzel` | `scultore` | One lane of one wave in one phase (Red or Green), DB/Backend only |
| `brush` | `pittore` | One independent frontend area, in `/cast` or `/paint` mode |
| `canva` | `pittore` | Runtime performance and Chrome/Safari/Firefox compatibility of the changed frontend |
| `scribe` | `pittore` | Runs `legacy-explainer` in update mode so `graphify-out/` matches the code after a frontend pass |
| `squadra` | `ingegnere` | One audit (`controspia` or `coupling-analizer`) over a scope, findings only |

### Using the triad on long projects

**Setup (once):**

1. Generate the harness with `harness-create` (greenfield) or `legacy-explainer` (brownfield), including one `docs/harness/features/feature-{name}.md` per feature.
2. Generate the graph with `legacy-explainer` (`graphify-out/`).
3. Invoke `design-docs-creator` for **every listed feature** — one TDD per feature in `especs/design-docs/`. With more than one feature, the skill also writes `especs/design-docs/implementation.md` with the **waves**.

**How waves are built:** a wave is a set of features that independent agents can implement **in parallel** — no writes to the same files, modules or tables, and no dependency on an artifact of another feature in the same wave. Any dependency (schema, API contract, shared module, migration) pushes the feature to a later wave. Each feature is a **lane** with the paths it may touch; waves are sequential (N+1 starts only once N is merged and green).

**Recommended flow — whole project:**

1. `scultore` in `backend-first` mode — all DB/Backend of every wave, without stopping between them.
2. `pittore` — all the frontend and finishing from the handoffs; backend signals go back to Scultore, which fixes them and closes the final gate.
3. `ingegnere` — security and code quality over the whole repository.

**Per-wave flow:** in `per-wave` mode (default), each wave goes Scultore (DB/Backend) → Pittore (Frontend) → Scultore (exit gate) before the next one; `ingegnere` can run at the end of each wave scoped to `especs/tdd/wave{N}/`.

**Standalone tasks:** each agent can also be called on its own, outside `implementation.md` — Pittore for a redesign (`/cast`, `/paint`), a flowchart or an audit; Ingegnere for a set of paths or the whole repository; Scultore for a specific wave the user names.


### Skills (`.claude/skills/`, `.cursor/skills/` or `.opencode/skills/`)

Specialized instructions the agent can invoke for concrete tasks:

| Skill | Role |
|-------|------|
| `scuola` | Ideation before the feature harness: open-ended questions, web research, adversarial review through 7 lenses in fresh contexts, and refinement; compiles everything asked, researched, debated and decided, plus the Mermaid drawing of the project, into `especs/scuola/<projectName>Schizzo.md`. Operated by `inventore` |
| `harness-create` | Creates harness docs interactively (asks only for what’s missing) and installs the `all-for-harness` rule |
| `tester` | TDD: failing tests first, then minimal code; triangulation on 4 axes (happy, boundary, negative, adversarial); Green handoff in `especs/tdd/fase{N}.md` + `fase{N}Task.md` |
| `design-patterns-coder` | GoF patterns only from the developer’s documentation (docs-mcp `gof-design-patterns`; GitHub fallback); composition over inheritance |
| `code-commenter` | Block comments and documentation for non-trivial logic |
| `design-docs-creator` | Technical design docs: specs, RFCs, and architecture proposals via interactive discovery; Red/Green implementation phases |
| `coupling-analizer` | Module coupling analysis (strength, distance, volatility) |
| `babylon-gardens` | Machine-level static-analysis toolchain (PATH, never a project dependency) + Lefthook for Go, Python, TypeScript/JavaScript, PHP and C#; check-only Quality Run (`check.sh`) with a failures-only `.quality/report.json`. Used by `ingegnere` |
| `legacy-explainer` | Graphify: explains a legacy codebase AND regenerates/updates the graph (`graphify-out/`); fills harness docs |
| `sistina-arch` | Graphify companion: readable architecture page — layered system map, real flows step by step, module zooms, hotspots, anomalies and a generated file census; small diagrams (≤ 12 nodes) with a detail pane; styled and built through `abbelire` |
| `abbelire` | House style for report and documentation artifacts on top of `amaterasu-paint`: fixed tokens, type, skeleton and delivery, widgets vary with the content; build script injects the stylesheet and rejects off-system styling |
| `get-that-task` | Jira lookup: open issues assigned to the user and unassigned |
| `get-my-tools` | Inventories and installs skills, rules, and docs from this toolkit into the current project (useful in dev containers) |
| `wordpress-developer` | Scan and mitigate common WordPress vulnerabilities via the local theme (xmlrpc, feeds, comments, CORS, …) |
| `shopify-developer` | Full Shopify development reference (Liquid, OS 2.0 themes, GraphQL, Hydrogen, Functions) |
| `learn-live-canvas` | LiveCanvas + Picostrap 5 docs and hooks from a synced local cache |
| `node-express-project` | Node+Express+TS scaffold (npm/bun, Zod, Prisma/Drizzle, parallelism, ESM, Vitest) |
| `node-fastify-project` | Node+Fastify+TS scaffold (npm/bun, Zod, Prisma/Drizzle, parallelism, ESM, Vitest) |
| `nest-project` | Optimized NestJS scaffold (SWC/Vite, validators, Prisma/Drizzle, security, Jest) |
| `laravel-project` | Optimized Laravel install with API (Sanctum), Eloquent, FormRequests, PHPUnit, and strict types (Larastan) |
| `django-project` | Django API (DRF) or Vue monolith; pytest, Pydantic, SQLAlchemy, optional pandas/numpy |
| `django-fastapi-project` | Django + FastAPI mounted on the same ASGI; pytest, Pydantic, SQLAlchemy |
| `make-etl-project` | Python ETL project (SQLAlchemy, pandas, numpy) with source/target DBs and pytest per E/T/L stage |
| `create-minio-docker` | Generates MinIO (Dockerfile + docker-compose) and `install.md` for Coolify deploy (API/Console, buckets, credentials) |
| `database-postgres-mcp` | Installs MCP-explorer-for-Postgress and registers it in the agent’s MCP config |
| `build-a-castle` | Installs the Coolify MCP [Ingeniarius-Castellorum](https://github.com/BrunoMartino/Ingeniarius-Castellorum) locally; ends by listing the `.env` vars to fill |
| `build-a-library` | Installs the [Michelangelo-Dev-Inks](https://github.com/BrunoMartino/Michelangelo-Dev-Inks) MCP locally (docs RAG on SQLite/FTS5) and registers it as `docs-mcp` for the models |
| `statera-quaderno` | Installs the [Statera-Quaderno-MCP](https://github.com/BrunoMartino/Statera-Quaderno-MCP) locally (WordPress + WooCommerce content and coupons), one server per store; ends by listing the `.env` vars to fill |
| `build-a-chapel` | Switches the project from this generalist kit to a chapel's kit (registry of chapels; Caporalli-Chapel is the only entry today): copies the chapel's `.claude/`, `.cursor/` and `.opencode/` trees and retires the generalist rules and skills it replaces; retiring the quality gate needs the user's explicit confirmation |
| `build-a-workshop` | Installs a workshop — a Herdr desktop app layout with its mod and theme (L'Officina / `officina-mod` is the only entry today) — on the machine, or updates it in place; nothing is written to the project |

Each skill lives in a folder with `SKILL.md` (and `examples.md` when applicable).

### Amaterasu — creative UI (`.claude/skills/amaterasu/`, `.cursor/skills/amaterasu/` or `.opencode/skills/amaterasu/`)

Caveman (minimal-token) port of the genjutsu plugin, present in the three kits. Explicit invocation; internal modules under `_jutsu/` (not slash skills).

| Skill | Role |
|-------|------|
| `amaterasu-cast` | Motion / micro-interactions: stack scan, design brief (colors/fonts), interaction thesis, implement, quick audit |
| `amaterasu-paint` | Full visual universe: brainstorm, theses, `MASTER.md`, page-by-page implement, full audit |
| `amaterasu-sugoi` | Cinematic websites: scroll-driven video hero (canvas image sequence on GSAP ScrollTrigger), sections with images fused into the background, floating WhatsApp, contact form; detects the stack and reuses existing assets, design tokens and form handlers |

Extras vs upstream: Tailwind **and** Bootstrap; brief for primary/secondary/tertiary/success/danger/warning + fonts (self-host woff2 by default, CDN only if asked); framework breakpoints + centered `max-width: 1920px` container; Go CLI under `_jutsu/ui-ux-pro-max/cli` (`search`, `design-system`, `audit`).

### Controspia — security block (`.claude/skills/controspia/`, `.cursor/skills/controspia/` or `.opencode/skills/controspia/`)

Cybersecurity skills grouped into their own block, with a **dedicated README** ([PT](.claude/skills/controspia/README.md) · [EN](.claude/skills/controspia/README-ENG.md); the same file in the three kits) covering each skill, when to use it and when not to:

| Skill | Purpose |
|-------|---------|
| `owasp-audit` | Source-code audit against the OWASP Top 10 (2021), A01–A10, with runtime verification of fixes |
| `api-audit` | OWASP API Security Top 10 (2023) endpoint by endpoint (REST, GraphQL, RPC): BOLA, BFLA, mass assignment, SSRF |
| `container-audit` | Dockerfiles, Helm/Kustomize, Kubernetes manifests and runtime: privileges, secrets, PSS, network policies, RBAC |
| `incident-triage` | Incident response (NIST SP 800-61): classification, containment, evidence preservation, IOCs |
| `finding-triage` | One finding → defensible disposition (Fixed / Deferred / Accepted Risk) with mitigation plan or accepted risk |
| `offensive/recon` | Attack surface enumeration (passive and active) against authorized targets |
| `offensive/osint-recon` | Open source intelligence: infrastructure, organization, emails, documents, threat intel |
| `offensive/web-pentest` | Black-box / grey-box web pentest in 9 phases (Burp Suite / OWASP ZAP) |
| `offensive/red-legio` | Authorized red-team engagement: RoE, assumed breach, ATT&CK emulation, deconfliction, debrief |
| `report/security-comms` | Translates security work for the board, executives, engineering, customers, legal |

The `offensive/` skills **require explicit authorization for the target** — `recon`, `web-pentest` and `red-legio` open with an authorization check and refuse ambiguous targets; `osint-recon` opens with an ethics check. Upstream: [briiirussell/cybersecurity-skills](https://github.com/briiirussell/cybersecurity-skills) (MIT), partially selected, with `red-team-engagement` renamed to `red-legio`.

### Rules

Rules that steer agent behavior — eight always on, and three conditional ones (marked below) that bind only on the matching target:

| Claude Code | Cursor | OpenCode |
|-------------|--------|----------|
| `.claude/rules/*.md` | `.cursor/rules/*.mdc` | `.opencode/rules/*.md` — the always-on ones registered in `.opencode/opencode.jsonc` (`instructions`), the conditional ones read on demand as `AGENTS.md` prescribes |

- **`all-for-harness`** — docs under `docs/harness/` are binding: the agent reads them before architecture, test, deploy, domain, or feature changes; they win over generic “best practices”; mandatory flow docs → code → graphify. Feature gate: no new feature without `docs/harness/features/feature-{name}.md` with the user’s 4 answers. Installed with the docs by `harness-create`.
- **`graphify-first`** — before inferring architecture/flows/dependencies, consult Graphify (`graphify-out/`) first; if unavailable, ask the user.
- **`persisted-tester`** — existing tests must not be removed or changed by the agent; cover changes with new tests and flag obsolete ones.
- **`babylon-gate`** — no model, agent or sub-agent has the authority to overwrite, bypass or alter the gate (`babylon-gardens`: `lefthook.yml`, hooks, `scripts/quality/*`, `quality-baseline.json`, tool configs, `--no-verify`, inline suppressions, thresholds). Only the user may, by explicit request; the request is recorded as a violation in `docs/harness/forbidden_patterns.md` (`## Babylon Gate violations`) and committed before it is executed.
- **`less-talk`** — no unsolicited explanations, scope extras, or token waste in Agent/Ask mode; Plan mode keeps depth.
- **`dont-write-env`** — never edit `.env`; only `.env.example`.
- **`python-uv-package-manager`** *(conditional — Python targets)* — in Python projects, always use `uv` (`uv add` / `uv run` / `uv sync`); no pip/poetry/conda.
- **`api-pydantic-schemas`** *(conditional — Python targets)* — API endpoints use explicit Pydantic request/response schemas; no raw `dict`/`Any`.
- **`enforces-english`** — skills, harness docs, docs, agents, design docs, and TDD phases (`especs/tdd/…`) must be written in **English**, even when the prompt is not (except verbatim quotes/identifiers).
- **`llm-payloads-toon`** — all data passed to LLMs must be TOON; no exceptions.
- **`nest-conventions`** *(conditional — Nest targets)* — Nest AI-First architecture (explicit DI, feature-first, Import First); binds on Nest targets; wins over generic MVC on Nest. Used by `nest-project` / `harness-create` / `legacy-explainer`.

### Harness docs — boilerplate (`docs/harness/`)

Templates for project rules. Copy each `*_template.md`, drop the `_template` suffix, and fill in for your context:

| Template | Final document | Content |
|----------|----------------|---------|
| `architeture_rules_template.md` | `architecture_rules.md` | Architectural style (MVC by default), modules, allowed patterns |
| `code_conventions/{stack}_template.md` | `code_conventions.md` | A single file for the whole project, picked by the stack detected in the code (greenfield with no code: AskQuestion over the folder's files), always with 7 pillars — Formatting, Naming, Errors, Structure, Interfaces, Tests, Quality and Static Analysis. Opinionated templates: `go_template.md` (Effective Go + Google Style) and `csharp_template.md` (Microsoft C# coding conventions + .NET design guidelines); `generic_template.md` as fallback for stacks without a template (TS, PHP and Python coming) |
| `forbidden_patterns_template.md` | `forbidden_patterns.md` | Anti-patterns and architectures forbidden by default |
| `testing_expectations_template.md` | `testing_expectation.md` | Testing expectations and coverage |
| `deployment_rules_template.md` | `deployment_rules.md` | Deploy rules and environments |
| `domain_invariants_template.md` | `domain_invariantes.md` | Invariants and business rules |
| `operational_constraints_template.md` | `operational_constraints.md` | Operational limits (SLA, quotas, etc.) |
| `features_template.md` | `features/feature-{name}.md` | One file per feature: description, problem, solution + trade-offs, example/context (user’s 4 answers); feature relations |

These documents are the **source of truth** that skills such as `tester` and `design-patterns-coder` consult before implementing. All AI-generated documentation (design docs, `implementation.md`, TDD, waves, Red/Green phases, handoffs, reports) lives in `especs/` and always derives from `docs/`; `docs/` holds only what humans write. Code, DB, tests and every other artifact derive from `docs/harness/` + `especs/`; the rest of `docs/` is read only when the especs fall short or the user asks.

### Other boilerplates

- **`especs/tdd/`** — created by `tester` during Red: `fase{N}.md` (Green plan) and `fase{N}Task.md` (checklist).

## How to use (Claude Code)

1. **Copy** into the target repository:
   - `.claude/skills/`
   - `.claude/rules/`
   - `.claude/agents/` (optional)
   - `docs/harness/*_template.md` and `docs/harness/code_conventions/*_template.md`

   **Alternative (dev container / no local clone):** invoke `get-my-tools` in Claude Code to list and install items from GitHub.

2. **Materialize harness docs**: invoke `harness-create` (greenfield — asks questions and generates each doc from templates, including `features/`, installing `all-for-harness`), or rename and fill the templates manually.

3. **Tune** skills and rules to the project stack (Jira, npm, Graphify, uv/Python, etc.) — many skills assume MCP integrations (Atlassian, docs-mcp, etc.).

4. **Optional — legacy project**: invoke `legacy-explainer` to generate initial documentation from existing code.

5. **Optional — architecture decisions**: invoke `design-docs-creator` before significant features; use `coupling-analizer` for coupling; use `design-patterns-coder` in Green when GoF patterns apply.

6. **TDD**: explicitly ask for **Red** or **Green** (or both); `scultore` runs them per wave — Red with `tester`, Green with `design-patterns-coder`.

7. **Keep** `docs/harness/` and the graph up to date when code, architecture, or domain rules change — invoke `legacy-explainer` after relevant changes; `all-for-harness` and `graphify-first` depend on that.

## How to use (Cursor)

Same steps, swapping `.claude/` for `.cursor/` and rule `.md` for `.mdc`. Cursor’s `get-my-tools` installs under `.cursor/`.

## How to use (OpenCode)

Same steps, swapping `.claude/` for `.opencode/`, and copying two more files: `.opencode/opencode.jsonc` (it registers the always-on rules) and the root `AGENTS.md` (OpenCode’s entry point: the map of rules, harness, agents and skills). Start an agent from the agent switcher or with `opencode run --agent <name>`. In OpenCode, `get-my-tools` installs under `.opencode/`.

## Repository structure

```
.
├── .claude/                 # Claude Code kit
│   ├── agents/              # inventore, scultore, pittore, ingegnere
│   ├── rules/               # *.md
│   └── skills/
│       ├── amaterasu/       # cast/, paint/, sugoi/ + _jutsu/ modules
│       └── controspia/      # Security block (+ offensive/, report/)
├── .cursor/                 # Cursor kit (mirror)
│   ├── agents/
│   ├── rules/               # *.mdc
│   └── skills/
├── .opencode/               # OpenCode kit (mirror)
│   ├── agents/              # the four agents + one file per sub-agent
│   ├── rules/               # *.md
│   ├── skills/
│   └── opencode.jsonc       # registers the always-on rules
├── AGENTS.md                # OpenCode entry point
├── assets/                  # README image
├── docs/                    # Human-written
│   └── harness/             # Templates (incl. code_conventions/ and features)
├── README.md                # Portuguese
└── README-ENG.md            # English
```

`especs/` (AI-generated: design docs, waves, phases, handoffs, reports) is not part of this repository: the skills and agents create it in the target project.

The `drafts/` folder holds work-in-progress drafts and is **not** part of the stable kit (it is in `.gitignore`).

## Principles

- **Simple MVC by default** — no global DDD, Clean/Hexagonal, or CQRS unless explicitly requested (see `forbidden_patterns`).
- **Documentation before structural changes** — the agent reads harness docs; it does not invent rules; features require the user’s 4 answers.
- **GoF patterns only from project docs** — via `design-patterns-coder` / docs-mcp, never from model memory.
- **Closed-scope skills** — each covers one flow (TDD, patterns, audit, quality gate, Jira, …).
- **Editable boilerplate** — generic templates; the concrete project fills in the details.
- **Claude / Cursor / OpenCode parity** — the same kit on the three hosts; keep the three folders aligned when changing skills, rules or agents.

## License

Set an appropriate license when you copy this kit into your repositories.
