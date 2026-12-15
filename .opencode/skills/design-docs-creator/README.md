# Technical Design Doc Creator

A Claude Code skill that guides agents to create comprehensive **Technical Design Documents (TDDs)** through interactive discovery, following industry standards (Google Design Docs, RFC, ADR, SRE, OWASP, PCI DSS).

**Skill file:** [`SKILL.md`](SKILL.md)

## What It Does

The agent produces well-structured TDDs for two kinds of work item — **features** and **fixes** (issues, tickets, tasks that correct code without necessarily changing a feature) — with up to **21 sections**, adapted to project size and type:

| Category | Sections |
|----------|----------|
| **Mandatory (8)** | Header & Metadata, Technical Solution, Context Pillars, Context, Problem Statement, Scope, Risks, Implementation Plan |
| **Critical (4)** | Security Considerations, Testing Strategy, Monitoring & Observability, Rollback Plan |
| **Suggested (9)** | Success Metrics, Glossary, Alternatives Considered, Dependencies, Performance Requirements, Migration Plan, Open Questions, Roadmap / Timeline, Approval & Sign-off |

The skill automatically adapts to:

- **Project size** — Small (< 1 week), Medium (1–4 weeks), Large (> 1 month)
- **Project type** — Integration, Feature, Refactor, Infrastructure, Payment, Auth, Data migration

### Architecture-first, not implementation

TDDs document **decisions and contracts**, not code:

| Include | Avoid |
|---------|-------|
| API contracts, data schemas, architecture diagrams | CLI commands, code snippets |
| High-level service responsibilities | Framework-specific syntax |
| Rollback *strategy* (e.g. feature flag) | Tool-specific rollback commands |

If the implementation stack changes (NestJS → Express, TypeORM → Prisma), the TDD should still be valid.

### Feature vs. fix

Planning and implementation are identical; only the **Context Pillars** (the verbatim source) change:

| Type | Context Pillars | Where the answers come from |
|------|-----------------|-----------------------------|
| **Feature** | 4 questions | `docs/harness/features/feature-{name}.md`, or the user |
| **Fix** | 2 questions — Problem description, Solution description | Problem: the user or the originating card/ticket/task. Solution: the user, or the place the user points to |

If the type is not stated and cannot be inferred, the agent **asks "feature or fix?" first**.

## When to Use

```
Create a TDD for Stripe payment integration
Write a design doc for the API redesign
Create a tech spec for migrating to microservices
Help me document the payment integration architecture
Create a design doc for ticket PROJ-123 (checkout total rounding bug)
```

Also use when:

- Starting a new feature or integration
- Fixing an issue / ticket / task that corrects code
- Planning a migration or system replacement
- Needing stakeholder approval before implementation

### When NOT to Use

- README files or general project documentation
- API reference docs (endpoint catalogs)
- Trivial config changes without code correction

## Interactive Workflow

The skill runs a **9-step** process:

1. **Work item type** — Feature or fix: stated by the user, inferred unambiguously, or asked via `AskQuestion` first
2. **Initial gathering** — Project name, size, type, context clarity (via `AskQuestion` when useful)
3. **Context Pillars** — Feature: read the 4 questions/answers from `docs/harness/features/feature-{name}.md`; if missing, ask the user the 4 questions. Fix: Problem description from the user or the originating ticket; Solution description from the user or the source the user points to. Answers are copied verbatim and never invented by the agent
4. **Design pattern choice** — Mandatory `AskQuestion`: the user picks the pattern (feature: among those suggested in the feature file; fix: the existing pattern or "keep existing structure")
5. **Mandatory information** — Problem statement, scope, technical approach, risks, implementation plan
6. **Critical sections** — Security, monitoring, rollback (enforced by project type)
7. **Suggested sections** — Success metrics, glossary, alternatives, etc. (offered, not forced)
8. **Generate document** — Markdown TDD from section templates in `SKILL.md` (`especs/design-docs/tdd-feature-{name}.md` or `tdd-fix-{name}.md`)
9. **Confluence integration** — Optionally publish if a Confluence Assistant skill is available

Mandatory sections **cannot be skipped**. The agent asks clarifying questions instead of guessing.

### Multi-item runs → implementation waves

When the run covers **more than one** work item (features, fixes or a mix), the agent also writes `especs/design-docs/implementation.md` (next to the per-item TDDs): the fixed shape the `scultore` and `pittore` agents read — rules of execution, Wave 0 (platform prerequisites), then ordered **waves** grouping the lanes that can be implemented **in parallel by independent agents**: one lane per code feature folder (it may carry several items) with owned paths per layer (DB, Backend, Frontend) and a migration range, dependencies pushing items to later waves, exit criteria per wave, blocked items, a Mermaid dependency graph and a feature index. Two items that write the same file, table or contract are never placed in the same wave.

### Critical sections by project type

| Project type | Required |
|--------------|----------|
| Payment, Auth | Security Considerations (mandatory) |
| Production | Monitoring & Observability, Rollback Plan (mandatory) |
| Integration | Dependencies, Security (highly recommended) |
| All | Testing Strategy (highly recommended) |

### Sections by project size

| Size | Sections used |
|------|---------------|
| **Small** (< 1 week) | Mandatory + Testing Strategy (sections 1–8, 10) |
| **Medium** (1–4 weeks) | Mandatory + Critical + Dependencies + Open Questions (1–12, 16, 19) |
| **Large** (> 1 month) | All 21 sections, fully detailed |

## Examples

### Payment integration (medium/large)

**Request:**

```
Create a TDD for integrating Stripe payments into our subscription system
```

**What happens:**

1. Agent asks about project size and type
2. Agent collects problem statement, scope, and technical approach
3. Payment type detected → **Security section becomes mandatory**
4. Agent asks for security requirements, monitoring metrics, and rollback plan
5. Agent generates the TDD and summarizes included/missing sections

**Result:** Context, scope, architecture, API contracts, security (PCI DSS), testing, monitoring, rollback, implementation timeline.

### Simple feature (small)

**Request:**

```
Write a design doc for adding user profile pictures
```

**Result:** Streamlined TDD with context, problem statement, scope, technical solution, risks, implementation plan, and testing strategy.

### Migration project (large)

**Request:**

```
Create a TDD for migrating our database from PostgreSQL to MongoDB
```

**What happens:**

1. Agent identifies a migration/refactor project
2. Agent requests migration strategy, data mapping, and rollback plan
3. Agent offers Migration Plan and related optional sections

**Result:** Full TDD including Migration Plan, Rollback Plan, Testing Strategy, and phased implementation.

## What to Expect

The agent will ask targeted questions, for example:

- **Work item type (when not stated or inferable):** Is this design doc for a feature or a fix?
- **Context Pillars — feature (when `feature-{name}.md` is missing):** How do you describe the feature? What problem does it objectively solve? What is the expected solution and its trade-offs? What example or context do we have?
- **Context Pillars — fix:** What is the problem (or which ticket/card describes it)? What is the solution (or where is it already written)?
- **Problem:** What problem are we solving? Why now? Impact if we don't?
- **Scope:** What is in V1? What is explicitly out of scope?
- **Technical approach:** Main components, data flow, APIs affected?
- **Payment/Auth:** Authentication, encryption, PII, compliance (GDPR, PCI DSS)?
- **Production:** Metrics to monitor, rollback triggers and steps?

After generation, expect a summary like:

```
✅ TDD Created: "[Project Name]"

**Sections Included**:
✅ Mandatory (8/8): All present
✅ Critical (3/4): Security, Testing, Monitoring
⚠️ Missing: Rollback Plan (recommended for production)
```

## Tips for Best Results

**Provide context early:**

```
Create a TDD for integrating Stripe payments. We need subscriptions,
webhooks, and PCI DSS compliance. This is for our SaaS product.
```

**Be explicit about scope:**

```
Create a TDD for user authentication. In scope: email/password, JWT, password reset.
Out of scope: OAuth, 2FA, social login (V2).
```

**Mention project size:**

```
Create a TDD for the database migration. Large project, expected ~2 months.
```

**State security requirements upfront (payment/auth):**

```
Create a TDD for Stripe integration with PCI DSS compliance, webhook
signature validation, and encrypted payment method token storage.
```

## Related Skills in This Repo

Use alongside other harness skills depending on the TDD topic:

| Skill | When it complements a TDD |
|-------|---------------------------|
| [`coupling-analizer`](../coupling-analizer/SKILL.md) | Evaluating module coupling before or during architecture design |
| [`controspia/owasp-audit`](../controspia/owasp-audit/SKILL.md) | OWASP Top 10 source audit: cryptographic failures, hardcoded secrets, access control, logging and monitoring failures — feeds Security Considerations |
| [`controspia/api-audit`](../controspia/api-audit/SKILL.md) | OWASP API Security Top 10 audit of the endpoints in the API contracts (authentication, authorization, rate limiting) |
| [`tester`](../tester/SKILL.md) | TDD implementation after the design is approved |
| [`legacy-explainer`](../legacy-explainer/SKILL.md) | Brownfield context before writing a migration/refactor TDD |
| [`get-that-task`](../get-that-task/SKILL.md) | Linking Epic/Ticket metadata to Jira issues |

The harness docs gate (`.opencode/rules/all-for-harness.md`) applies: for architecture or domain changes documented in a TDD, align with `docs/harness/` when those files exist in the project.

## Integration with External Tools

### Confluence

After generating a TDD, the agent may offer:

```
Would you like me to publish this TDD to Confluence?
- I can create a new page in your space
- Or update an existing page
```

Requires a Confluence Assistant skill or MCP integration.

### Jira / Linear

The Header & Metadata section includes an Epic/Ticket field. Link manually or use [`get-that-task`](../get-that-task/SKILL.md) / Atlassian MCP to create or reference issues.

## Example Output Structure

```markdown
# TDD - [Project Name]

| Field     | Value   |
|-----------|---------|
| Tech Lead | @Name   |
| Status    | Draft   |

## Technical Solution
## Context Pillars
## Context
## Problem Statement & Motivation
## Scope
### ✅ In Scope (V1)
### ❌ Out of Scope (V1)
## Risks
## Implementation Plan
## Security Considerations
## Testing Strategy
## Monitoring & Observability
## Rollback Plan
```

## Troubleshooting

**The agent keeps asking questions** — Expected. Mandatory sections require explicit input.

**Skip a section** — Mandatory sections cannot be skipped. For optional sections:

```
Skip the Alternatives Considered section for now
```

**TDD too detailed** — Specify size:

```
This is a small project (< 1 week), keep it simple
```

**Missing content** — Request additions:

```
Add a section on performance requirements
```

## After Creating a TDD

1. Review all sections against the validation checklists in `SKILL.md`
2. Share with the team for feedback
3. Get stakeholder sign-off (Approval section for large projects)
4. Implement using the TDD as the guide
5. Update the document as decisions evolve

## References

Industry patterns followed: [Google Engineering Practices](https://google.github.io/eng-practices/), [Google SRE Book](https://sre.google/sre-book/table-of-contents/), [OWASP Top 10](https://owasp.org/www-project-top-ten/), [Architecture Decision Records](https://adr.github.io/).
