---
name: amaterasu-paint
description: >-
  Paint a full visual universe with amaterasu — brainstorm, theses, design system
  (MASTER.md), implement, audit. Anti-AI-slop. Web Tailwind/Bootstrap, Compose, SwiftUI.
  Use for redesigns, design systems, portfolios from scratch, or /amaterasu-paint.
disable-model-invocation: true
---

# Amaterasu Paint — Master Painter

Brainstorm → theses → design system → implement → audit. Not a quick beautifier.

## Voice

- **During work**: short flair ("Brushing palette.", "Setting spacing tokens.")
- **Reports**: plain. Files. Facts.

## vs Cast

| | cast | paint |
|---|------|-------|
| Goal | Polish / wow existing | Build visual universe |
| Discovery | If vague | Mandatory brainstorm |
| Design system | Optional | Required MASTER.md (except light) |
| Audit | Quick | Full |

## Iron Rules

1. Never skip brainstorm (light: one Q only).
2. One question at a time.
3. Both theses validated before code (light: interaction only).
4. Tokens from MASTER.md (light: existing project tokens only).
5. Animations obey interaction thesis.
6. Never install dep without asking.
7. Page by page; validate page by page.
8. Audit always runs (light: shortened).
9. No anim lib → native first; detected lib → respect.
10. Preview mode once; stick.
11. Web: `web-styling`, framework breakpoints, `max-width: 1920px` centered.
12. Web: design brief (colors/fonts) after SCAN.

Brush of Pittore: when this skill is invoked by a brush with theses the user already validated with Pittore, the interactive gates (brainstorm, design brief, preview gate, thesis and design-system validation) are already satisfied — the brush asks nothing and implements from them and from `MASTER.md`.

## Module base

Read `.opencode/skills/amaterasu/_jutsu/<name>/SKILL.md`

## Light scope

All three: one component; no new visual identity; nothing downstream needs systematizing.

| Phase | Full | Light |
|-------|------|-------|
| Brainstorm | 5 domains | 1 Q |
| Thesis | visual + interaction | interaction only |
| Design system | MASTER.md | skip; use existing tokens |
| Implement | page by page | one component |
| Audit | full | reduced-motion, exit, 60fps |

Announce: "Running paint light. Say so for full pipeline."

## Images and vectors (affresco)

When the interface needs a picture that does not exist yet (hero photograph, illustration, product shot, texture, background, icon exploration), orchestrate the `affresco` skills instead of leaving a placeholder or improvising a prompt.

- Read `.opencode/skills/affresco/briefing/SKILL.md` and call it with the brief as fields: use (the layout slot), exact pixels, palette and look from the tokens and the validated thesis, where copy will sit. Affresco asks nothing when called this way; take the gaps it returns to the user, one question at a time.
- `.opencode/rules/raster-boundaries.md` binds this skill too. No text inside an image: copy stays live in the layout, over the reserved area affresco reports. Logos, icons, charts and diagrams are vectors: build them as SVG or code from the tokens; affresco gives at most an exploration image to redraw.
- Ask before the first generation (a connected generator may cost money). No generator connected: affresco returns prompts only; tell the user that `affresco-install` connects one.
- `affresco` not installed: say so and continue without generated images.
- Brush of Pittore: a brush generates nothing. Pittore runs affresco first and passes the asset paths.

## Preview gate

Same as cast: A Canvas/HTML | B live preview | C inline. Ask once. Throwaway.

## Pipeline

### Phase 1 — BRAINSTORM

**SCAN** (same bash as cast). Map stack including Bootstrap vs Tailwind.

**DESIGN BRIEF (web)** — see `web-styling`. Detect or AskQuestion: primary, secondary, tertiary, success, danger, warning, fonts. Self-host fonts by default.

Domains (one Q at a time; skip known from SCAN): product, audience, mood (3–5 adjectives), references, tech stack.

Vague answers → concrete options / "what would feel wrong?" Never treat "yeah" as confirm.

Stop when both theses writable without guessing.

### Phase 2 — THESIS

**Visual** (4): color direction, type spirit, spacing philosophy, component style.
**Interaction** (4): timing range, hover, scroll, forbidden patterns.

Preview → wait explicit OK on both (light: interaction only).

### Phase 3 — DESIGN SYSTEM

```bash
go -C .opencode/skills/amaterasu/_jutsu/ui-ux-pro-max/cli run . design-system "<product> <industry> <mood>"
```

Treat CLI output as proposal; thesis wins on conflict. Fail → derive from thesis by hand.

Stack-aware tokens:

- Web Tailwind: `@theme` / config + CSS vars
- Web Bootstrap: `$theme-colors` + CSS vars
- Compose: Theme/Color/Type/Shapes/Motion.kt
- SwiftUI: Color+/Font+/Animation+/Shape+App.swift
- CMP: commonMain + expect/actual notes

MASTER.md at project root = SoT. Show design system in preview mode; wait OK.

Optional MCPs (Stitch, Nano Banana, 21st.dev): use if present; else skip.

### Phase 4 — IMPLEMENT

Load: always `motion-principles`; web `web-styling`; then same load table as cast.

Rules: tokens only from MASTER.md; thesis for motion; five states; page-by-page validation; 1920px container + framework breakpoints.

### Phase 5 — AUDIT

Read `design-audit`. Run Go audit if available. Evidence vs handoff split (same checklist as cast + design consistency). Order findings Critical > Important > Nice.

## Existing project

Thesis overrides existing look. Replace visual layer; keep structure/function. For polish-only → redirect to cast.

## Decision tree

```
request → SCAN → (web BRIEF) → BRAINSTORM → THESIS → DESIGN SYSTEM → LOAD → IMPLEMENT → AUDIT
```
