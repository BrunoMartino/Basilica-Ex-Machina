---
description: Image generation never renders text; final logos, charts and diagrams are vector work (affresco skills)
paths:
  - ".affresco/**"
---

# Rule: raster boundaries

Binding for every affresco skill and for whoever calls them. A request that conflicts with this rule is not executed as asked: `affresco-briefing` explains the difference between raster and vector to the user and offers the alternative in the right column.

| The request asks for | Affresco does |
|---|---|
| Words, letters, numbers, captions, a wordmark or UI copy inside the image | Never renders them. It reserves an empty, even area at the position and size the copy needs. The developer or operator sets the copy afterwards in Figma or Photoshop. |
| A final logo, or icons that must match existing SVGs | Generates exploration only. The final mark is drawn as SVG. |
| A chart, diagram, table, labeled map or dense infographic | Does not generate it. It is built in SVG, HTML or a design tool; affresco may supply an illustration to sit beside it. |
| A real brand logo or an exact product label | Leaves a clear spot for it, or keeps it from an input image. It is never redrawn from a description. |

Lettering that already exists in an input image (the label on a photographed product, a sign in a supplied photo) is not generated text. It is kept as part of that image and never typed into the prompt.

No brief, style block or other skill overrides this rule.
