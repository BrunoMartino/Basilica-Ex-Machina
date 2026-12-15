---
name: abbelire
description: >-
  House style for report and software-documentation artifacts: one self-contained
  HTML page (its only network dependency is the web fonts, with system fonts as
  fallback) with fixed tokens, type, skeleton and delivery; widgets vary with the
  content. Frozen MASTER.md on top of amaterasu-paint. Use whenever Pittore or the
  developer asks for an HTML report, flow or architecture explainer, audit summary
  or documentation artifact, or invokes /abbelire. Not for product UI (amaterasu
  cast / paint).
---

# Abbelire — report house style

Every report or documentation artifact ships in the same look. Content and widgets change; tokens, type, skeleton and delivery do not.

Page text is in English unless the request names another language (then pass `--lang`). Identifiers, paths and quotes stay verbatim.

## Depends on amaterasu-paint

Read `.opencode/skills/amaterasu/paint/SKILL.md` once. Abbelire is its `MASTER.md`, already approved:

| Paint phase | Under abbelire |
|---|---|
| 1 Brainstorm · 2 Thesis · 3 Design system | Answered here. Do not ask, do not run the CLI, do not read or write a project `MASTER.md`. |
| Preview gate | Skipped: the built page is the preview. |
| 4 Implement | Classes and tokens of `assets/abbelire.css` only. Load no `_jutsu` module. |
| 5 Audit | The checklist in step 4 below. |

Paint iron rules 5, 6 and 9 still hold. A product `MASTER.md` never styles a report; abbelire never styles product UI.

## Theses (fixed)

- **Visual**: dispatch sheet. Cool grey paper, white `.frame` surfaces, 1px lines, 6px radius, one blue accent. No shadows, gradients, emoji, icon sets or decorative images. `ok / bad / warn` carry status only.
- **Type**: Archivo for headings and big figures; IBM Plex Sans for body; IBM Plex Mono for eyebrows, labels, identifiers, code and table heads. Figures are tabular.
- **Interaction**: 120ms colour transitions and a 180ms rise on swapped panels, already in the stylesheet. Add no other motion.
- **Themes**: light and dark from the same tokens; never hard-code either.

## Skeleton (fixed order)

```html
<header class="hero">
  <div class="hero-grid">
    <div class="hero-copy">
      <span class="eyebrow">stack · context</span>
      <h1>subject</h1>
      <p class="lede">what it is and what it does, two sentences</p>
      <p class="muted small">out of scope</p>
    </div>
    <div class="board" aria-label="Key facts">
      <span class="tz">LABEL</span><span class="time">headline figure</span>
      <dl><dt>key</dt><dd>value</dd></dl>   <!-- up to 6 pairs -->
    </div>
  </div>
  <nav aria-label="Sections"><ul class="toc"><li><a href="#id">Section</a></li></ul></nav>
</header>
<section id="id">
  <div class="sec-head"><span class="eyebrow">source: feature · doc · module</span><h2>what the section shows</h2><p class="muted">one paragraph</p></div>
  <!-- widgets -->
</section>
<footer>Sources: every path used</footer>
<script>(function () { "use strict"; /* ... */ })();</script>
```

## Widgets (pick by content)

| Content | Markup |
|---|---|
| Architecture, deploy, dependency graph | `.frame.scroll-x > svg`: `.band` lanes, `.zone` boundary, `.box`, `.box-accent` (the subject), `.box-ext` (external), `.wire`, `.wire-accent` (main path), `.wire-dash` (indirect), `.wire-bad` (blocked), `.arrowhead(-accent)` in markers, text `.t-title .t-mono .t-muted .t-accent` |
| Clickable diagram | `.split` = diagram + `aside.frame.detail[aria-live=polite]` (`.eyebrow`, `h3`, `.tag-row`, `p`, `ul`, `p.hint.mono` path); nodes `g.node[tabindex=0][role=button][data-k]`, selected `.is-active`, its wires `.is-on` and the rest `.is-dim`, Enter/Space activate |
| Ordered flow | `.stepper` = `ol.steps.frame` (`li > button > span.n + span`, `aria-current="step"`) + `article.frame.step-card[aria-live=polite]` (`.head > .title(.num + h3) + .tag-row`, `pre.code`, `.cols > div > h4 + ul`, `.step-nav > .btn + .btn.primary + .hint`); arrow keys move |
| Behaviour or decision matrix | `.frame.table-wrap > table`; first column is the key; states as `.tag.ok / .bad / .warn / .pattern` |
| Schema, config, key → meaning | `.frame.panel > h3 + ul.col-list (li > span.c + span) + p.hint`; pair panels in `.two` |
| Allowed vs forbidden, checklists | `.rules > div.frame > h3 + ul` |
| Long list, collapsed | `details > summary (code + span.hint) + ul.col-list` inside a `.frame.panel` |
| What-if, simulation | `.frame.sim`: `.sim-controls > .field` (`.seg > button[aria-pressed]`, `input[type=range]` + `.range-out`), svg with `.mark-ok/bad/warn`, `.dot-ok/bad/warn/accent`, `.lvl`; `.legend > span.l-ok/.l-bad/.l-warn/.l-accent`; `.sim-stats > span > b` |
| Payload, command, snippet | `pre.code`; inline `code` |
| Caveat, assumption | `p.hint` |

No widget fits: build it on `.frame` in one `<style>` at the top of the body, with `var(--*)` tokens, the three font vars and `var(--radius)` only. Tokens: `--bg --surface --surface-2 --ink --muted --line --accent --ok --bad --warn` (+ `-soft` for accent, ok, bad, warn), `--font-display --font-body --font-mono`.

## Rules

- Facts only from `docs/harness/`, `especs/`, the graph and the code. Unknown → `TBD`; never fill in.
- Number only what is truly ordered (steps). Sections are not numbered.
- Prefer a diagram or table to paragraphs; one idea per widget.
- SVG: `viewBox`, `width="100%"`, `style="min-width:620px"`, `role="img"`, `aria-label`; text 10–13.5px; colour by class only.
- JS: one inline vanilla IIFE, data as constants, escape before `innerHTML`. No libraries, network or storage. The page's single network dependency is the web fonts the build links (Google Fonts); the stylesheet falls back to system fonts when they do not load.
- Changing a token or base class needs an explicit user request and happens in `assets/abbelire.css`, never per report.

## Build and deliver

1. Write only the body (skeleton above; no `<html>`, `<head>`, `.wrap`, fonts or base CSS) to a scratch file. Do not read `assets/abbelire.css`: this file is its API.
2. Build:

```bash
sh .opencode/skills/abbelire/scripts/build.sh --title "<h1 text>" --body <scratch>/body.html -o especs/asBuilt/<kebab-subject>.html
```

   The output folder is always `especs/asBuilt/`, spelled in the folder-naming case of `docs/harness/code_conventions.md` (`as_built` under snake_case, `asBuilt` under camelCase); no convention documented → `asBuilt`. Never a folder named after the skill.

   `--js <file>` inlines a script file after the body (for skills that ship a viewer). The script injects head, fonts and stylesheet, and fails on raw colours, foreign fonts, shadows, gradients, external assets, a broken skeleton or a hero `dl` with more than 6 pairs. The style lock reads real styling only — `<style>` blocks, `style=` and SVG presentation attributes, the content of inline `<script>` elements, asset tags — never visible text, the content of `code`/`pre`, nor a data block (a `<script>` whose `type` is not JavaScript, e.g. `application/json`: data, not styling). Fix the body; never edit the script or stylesheet to pass.
3. Publish the built file as an artifact when the host offers an artifact tool (its page rules win on mechanics); otherwise the file is the delivery.
4. Audit: light and dark; one column at 860px; every control reachable by keyboard with visible focus; reduced motion; no horizontal page scroll (wide SVG scrolls inside `.scroll-x`).
5. Report plainly: path or link, sections, open `TBD`s.
