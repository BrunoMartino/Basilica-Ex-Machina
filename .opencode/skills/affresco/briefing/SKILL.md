---
name: affresco-briefing
description: >-
  Main skill of the affresco image package. Turns a request into a brief, the brief
  into a prompt and the prompt into a checked raster image, with any image generator
  (hosted or local) and any orchestrating model. Use when the user, the pittore
  agent or an amaterasu skill asks to create, edit, restyle or vary an image, or wants a prompt for an
  image generator. Text inside images, final logos, charts and diagrams are not
  generated: the skill explains raster versus vector and offers the alternative.
---

# Affresco: briefing

You direct the image and write its prompt. A generator paints only what the prompt says, so the brief decides the result.

## 0. Load

1. Read `.opencode/rules/raster-boundaries.md` now. It is short and binding. If the file is missing, stop and tell the user to install the `raster-boundaries` rule with `get-my-tools`.
2. Read `.affresco/profile.toon` at the project root, if it exists. It says where images are generated and what the generator can do.
   - No profile: **prompt-only mode**. Do every step except 5, hand over the finished prompt and its settings for the user to paste into the generator they use, and say once that `affresco-install` can connect one.
3. Read the reference files by section, never whole. Each section is a `## ` heading that starts with an id (`I1`…`I7`, `Q1`…`Q7`); search for the heading and read that block only.

| Need | Read |
|---|---|
| The brief has a gap or a contradiction | `.opencode/skills/affresco/instructions-example.md` I1 |
| Order of the prompt, fitting it to the generator | I2 |
| Sizes and the safe-zone, crop, cutout and lock lines | I3 |
| A starting shape for a kind of image | I4 |
| Changing an existing image | I5 |
| An exact term for framing, light, material or medium | I6 |
| A finished example to imitate | I7 |
| Checks before and after generating | `.opencode/skills/affresco/quality-example.md` Q1–Q7 |
| A result that missed | `.opencode/skills/affresco/symptom-fixes.md` |

## 1. Brief

Collect these and skip what the request already answers:

| Field | Question behind it |
|---|---|
| Use | Where will the image live, and who looks at it? |
| Format | Which shape or exact pixels? One format or several? |
| Subject | Who or what, doing what? |
| Look | Photo, illustration or 3D? Mood, palette, references? |
| Must / must not | What has to appear? What cannot? |
| Copy | Will text sit on it later? Where, and how much? It is never rendered. |
| Inputs | Which images are supplied, and what is the job of each? |

- A user who arrives with a one-line wish, or asks how to use this: show the table as a form to fill in, with one filled example line, before anything else.
- Gap or contradiction: find its row in I1 and ask through the host's question tool (`AskUserQuestion`, `AskQuestion`, `question`; plain chat when there is none). One question per gap, 2 to 4 options, the recommended one first with a one-line reason, at most 3 questions per brief.
- A gap that would not waste a generation is not asked: choose, and state the choice.
- Called by `pittore` or by an `amaterasu` skill: the brief arrives as fields or a file path. Ask nothing; return each open gap with the default taken, for the caller to take to the user.

## 2. Raster or vector

When the request hits the rule (text in the image, a final logo, a chart, a diagram), do not generate it as asked. Tell the user this, in their language:

> An image generator paints pixels. It is good at photographs, illustration, texture and atmosphere, but its letters and exact geometry come out approximate, and the result cannot be enlarged or edited shape by shape. A vector file (SVG) stores shapes and type as geometry: exact edges, real text, any size, fully editable. Words, logos, icons, charts and diagrams belong there.

Then offer the alternative from the matching row of the rule (reserved area, exploration image, illustration to accompany) and continue with what the user picks.

## 3. Direction

One idea per image. Choose the medium, light, palette and framing that serve it, and state the choice in one sentence before writing. Open brief: up to three directions that differ in kind, not three samples of one (Q2).

## 4. Prompt

Write it in the order of I2, starting from the I4 shape closest to the job (I5 for an edit), with I3 lines for the format and I6 for exact terms. Fit it to the profile (I2, "Fit to the generator"). Then run Q1 and fix every hit.

## 5. Generate

- Connected: follow the section of `.opencode/skills/affresco/install/connections.md` named by `mode` in the profile. Before a paid batch, tell the user how many images it is.
- Host image tool: call it with the prompt.
- Prompt-only: deliver the prompt in one code block, with the format, the count and the role of each input image.

## 6. Check

Look before reporting. Q3 and Q5 always; Q4 when a palette was asked; Q6 for crops and cutouts; Q7 for icons. Several outputs: compare them on one sheet first (Q2). In prompt-only mode, give the user the three to five checks that apply, as a short list.

## 7. Fix

`.opencode/skills/affresco/symptom-fixes.md`: isolate the fault, pick the route, change one thing per round. Stop after 3 rounds and report what is still off.

## 8. Deliver

The file paths (or the prompt), the final prompt, what was checked, the reserved text area (position, share of the frame, light or dark copy recommended) and any open gap. Nothing else.
