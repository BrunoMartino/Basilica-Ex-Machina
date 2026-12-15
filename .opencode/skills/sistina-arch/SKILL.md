---
name: sistina-arch
description: >-
  Graphify companion that paints a truthful, readable architecture page of the
  workspace: a layered system map, real flows step by step, module zooms,
  hotspots, anomalies and a full file census. Small diagrams with a detail pane
  instead of one dense canvas. Styled and delivered through abbelire
  (amaterasu-paint). Reads graphify-out first, always censuses the filesystem.
  Use when the user explicitly invokes it, asks for a visual architecture map, a
  graphic mirror of what was built, or an HTML diagram of the codebase.
disable-model-invocation: true
license: MIT
metadata:
  based_on: tt-a1i/archify (MIT)
---

# Sistina Arch

Produce one self-contained HTML page that lets a newcomer read this project's architecture in minutes: what the parts are, how a request travels, where the complexity and the dead weight sit. Same intent as `legacy-explainer`, visual instead of harness docs.

Two laws:

1. **Truth.** Never invent topology. Every node, wire and step maps to a real artefact or relation and cites its path. Every source file is accounted for in the census.
2. **Legibility.** A diagram tells one story. Detail goes to the pane, a zoom or the census, never onto a denser canvas.

## Depends on

`abbelire` → `amaterasu-paint`. Read `.opencode/skills/abbelire/SKILL.md` first: it fixes tokens, classes, skeleton and delivery, and scopes paint. This skill only decides **what** to draw; on conflict abbelire wins.

## Language

All text this skill creates is in **English**, even when the prompt, plan or source is in another language. Product names, paths, identifiers and quoted user answers stay verbatim.

## When to use

Only when the user explicitly invokes this skill, unless the same message says otherwise. Out of scope: fictional systems, diagrams without project evidence, rewriting `docs/harness/`.

## Order (mandatory)

```
0. Evidence lock (graph + filesystem census)
1. Inventory: modules, relations, entry points, flows, hotspots, statuses
2. Plan: one story per diagram
3. Author the body
4. build.sh → fix only what it names (4 rounds max)
5. Visual check, then report
```

## 0 — Evidence lock

1. `graphify-out/graph.json` and `graphify-out/GRAPH_REPORT.md` exist → read the report, fill gaps with `graphify query "<question>" --graph graphify-out/graph.json`, confirm in the cited source. Evidence mode `graph`.
2. Graph or CLI missing → follow the `graphify-first` rule (ask the user). Going on without it = evidence mode `workspace-scan`, stated on the board and in the reply.
3. Always census: every source file, one path per line, to `<scratch>/census.txt` (`git ls-files`, minus vendored, generated, lock and binary files, and minus the agent-kit folders `.claude/`, `.cursor/`, `.opencode/`). Files on disk and absent from the graph count.
4. Never proceed from assumption.

## 1 — Inventory

- **Modules**: real folders, packages, services and external dependencies, by exact name. No generic box (`Frontend`, `Services`) unless it is a real folder.
- **Relations** between modules, with direction and kind (import, call, HTTP, queue, SQL).
- **Entry points** and the flows they start (routes, jobs, CLI, consumers).
- **Hotspots**: branching handlers, high-degree functions, state machines, atypical links, each with `path:symbol` and the reason.
- **Statuses** to `<scratch>/status.tsv`, one line per flagged file: `path<TAB>status<TAB>evidence`.

| Status | Meaning |
|---|---|
| `orphan` | No edges, or on disk and missing from the graph |
| `dead` | No entry point reaches it |
| `edge-case` | Error branch, flag, test-only or exception path |

## 2 — Plan: one story per diagram

| Rule | Value |
|---|---|
| Nodes per diagram | ≤ 12, aim for 5–9 |
| Wires per diagram | ≤ 16 |
| Over a cap | Group one level up (files → folder → parent) or split into a zoom. Never shrink text or grow the canvas to fit more. |
| Reading direction | One per diagram: top → bottom lanes (`.band`) following dependency, or left → right for pipelines |
| Accent | One `.wire-accent` path: the story. `.box-accent` on its start or subject. Everything else muted. |
| Wires | Orthogonal, ≤ 2 bends, never through a box; reorder nodes before accepting a crossing. Label only what the endpoints do not imply (protocol, action). |
| Labels | Title: human name, ≤ 24 chars. Sublabel (mono): path or pattern. Nothing else on the box. |
| Geometry | viewBox width 760; boxes 110–240 × 44–68; gaps ≥ 24; lane label at the left, 11px mono |

| Type | Use for | Form |
|---|---|---|
| `map` | Layers and modules | Lanes + boxes |
| `flow` | Request, job, CI, runbook | `.stepper` (no SVG) |
| `sequence` | One call chain, ≤ 6 participants | Lifelines left → right, messages top → bottom |
| `dataflow` | Pipelines, lineage | Left → right |
| `lifecycle` | State machine, retries | States as boxes, terminal states `.box-ext` |

## 3 — Page

| Section | Content |
|---|---|
| hero | Eyebrow: stack. `h1`: project. Lede: what it is, two sentences. Board: `.tz` = `EVIDENCE · graph` or `workspace-scan`; `.time` = `{{files}} files`; `dl`, 6 pairs (abbelire's cap): `{{dirs}}` directories, modules, relations, entry points, orphan / dead as one pair (`{{orphan}} / {{dead}}`), `{{edge-case}}` edge cases |
| `#map` (required) | One `map` of the whole system in a `.split` with its pane. `.rules` (depends on / must not depend on) only when the harness or the graph states them |
| `#flows` | 1–3 real flows, each a stepper of ≤ 9 steps; each step cites `path:symbol`. More than 3 candidates → one AskQuestion: which to tell |
| `#modules` (required) | Per map node, a `.frame.panel`: `h3 > code` path, one-sentence role, `ul.col-list` of ≤ 8 key files → role. A module that is a story of its own (pipeline, state machine, ≥ 6 related files) also gets a zoom diagram |
| `#hotspots` | Table: symbol · file · why it is complex · fan-in / fan-out |
| `#anomalies` (required) | `.sec-head` + the line `<!-- sistina:anomalies -->` |
| `#census` (required) | `.sec-head` + the line `<!-- sistina:census -->` |
| footer | Sources and evidence mode |

`{{…}}` and the two marker lines are filled by the build from `census.txt` and `status.tsv`; never type file lists or counts by hand. Drop an optional section only when the project has no evidence for it. A request for more depth adds zooms and pane facts; caps never rise.

### Diagram contract

```svg
<svg viewBox="0 0 760 360" width="100%" style="min-width:620px" role="img" aria-label="System map" data-detail="map-detail" data-start="api">
  <defs><marker id="map-aha" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" class="arrowhead-accent"/></marker></defs>
  <rect class="band" x="8" y="14" width="744" height="64" rx="4"/>
  <text x="20" y="50" class="t-mono t-muted" font-size="11">ENTRY</text>
  <path class="wire-accent" data-from="api" data-to="orders" d="M420 72 V102" marker-end="url(#map-aha)"/>
  <g class="node" data-k="api" tabindex="0" role="button" aria-label="API">
    <rect class="box" x="300" y="22" width="240" height="50" rx="5"/>
    <text x="420" y="43" text-anchor="middle" class="t-title" font-size="13">API</text>
    <text x="420" y="61" text-anchor="middle" class="t-mono t-muted" font-size="10.5">src/api/</text>
  </g>
</svg>
<aside class="frame detail" id="map-detail" aria-live="polite"></aside>
```

- Static SVG in the body, wires before nodes. Every wire carries `data-from` / `data-to` equal to a `data-k` of the same diagram. `data-k` is kebab-case; marker ids are prefixed per diagram.
- Stepper: `<div class="stepper" data-flow="create-order"><ol class="steps frame"></ol><article class="frame step-card" aria-live="polite"></article></div>`.
- Write no JavaScript: the viewer is injected and reads one data block at the end of the body. Every node of a diagram with `data-detail` needs an entry in `nodes`.

```html
<script type="application/json" id="sistina-data">
{"nodes": {"api": {"kind": "module", "title": "API", "tags": ["FastAPI"], "role": "one sentence", "facts": ["up to 5"], "path": "src/api/"}},
 "flows": {"create-order": [{"t": "Receive the request", "tags": ["route"], "code": "POST /orders", "what": ["what happens"], "watch": ["errors, edge cases"], "path": "src/api/app.py:create_order"}]}}
</script>
```

Page not in English → add `"labels": {"selected", "what", "watch", "prev", "next"}` to translate the viewer text.

## 4 — Build

```bash
sh .opencode/skills/sistina-arch/scripts/build.sh --title "<project> architecture" \
  --body <scratch>/body.html --files <scratch>/census.txt --status <scratch>/status.tsv \
  -o especs/asBuilt/architecture-map.html
```

The output folder is abbelire's `especs/asBuilt/`, spelled by its folder-naming-case rule (`as_built` under snake_case, `asBuilt` under camelCase or when no convention is documented).

It generates census and anomalies, fills the counts, lints every diagram (caps, wire endpoints, keyboard reach, text ≥ 10px, pane data) and runs the abbelire build with the viewer. Fix only what it names; after four rounds report what remains. Never edit the scripts, the viewer or the stylesheet to pass.

## 5 — Visual check

With Chrome/Chromium, screenshot the page and look: no overlapping labels, no wire through a box, each story readable without the pane. Otherwise give the path to open. Never claim a visual inspection that did not happen. The abbelire audit also applies.

## Output contract

Return: HTML path, evidence mode, diagrams (count and type), flows told, census counts (files, orphan, dead, edge-case), build result, open `TBD`s. Do not claim success if the build failed.
