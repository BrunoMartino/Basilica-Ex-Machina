# Affresco: symptom fixes

Used by `affresco-briefing` step 7 when a result fails a check.

## Procedure

1. **Isolate.** Name the fault in one sentence, where it is (region of the frame) and whether it is local (one region) or global (the whole picture).
2. **Route.**
   - Local, and the profile has `edit: yes`: an edit pattern from `.opencode/skills/affresco/instructions-example.md` I5.
   - Global, or the generator cannot edit: regenerate, changing one block of the prompt (I2).
   - Outside what a generator does well: finish it outside (crop, composite, set the type).
3. **One fix per round.** Restate the keep-list in every edit. After two edits on top of edits, go back to the best original and apply everything in one instruction.
4. Three rounds without passing: stop and report the fault that remains.

## Table

| Symptom | Likely cause | Route |
|---|---|---|
| Looks like generic stock | adjectives where details should be | Regenerate: one concrete detail in the subject (block 2), a named light and lens (5, 6), a named medium. |
| Wrong shape, or the subject is cramped | the shape was not set, or no margin was asked | Regenerate: set the format through the profile's `aspect_via`; state placement and margin in block 4. |
| Letters, fake writing or signs appeared | a name or quoted string in the prompt, or a scene that implies signage | Local: E9, the region becomes a plain surface. Global: regenerate with surfaces described as blank and the lock line last. |
| Reserved area is busy or too small | it was not described | Local: E9 on that area. Otherwise regenerate with position, share and filling surface in block 7. |
| Unrequested objects, clutter | the prompt named too much or left the space undescribed | Local: E9 or E1. Otherwise regenerate describing the empty space as what it is. |
| Hands or faces are wrong | too many people, small figures, complex gestures | Local: E1 on that region with a simple, specific action. Otherwise regenerate closer, with fewer people. |
| Skin looks like plastic | no texture was asked | Regenerate: "documentary photograph, natural skin with visible pores, unretouched, light grain" in block 6. |
| An edit changed too much | missing keep-list, or several changes at once | Redo the edit from the original: one change, full keep-list. |
| Product or logo is inaccurate | it was described instead of shown | Pass the real item as input ("exactly as in Image N"); composite the real logo afterwards. |
| Colors are off the palette | colors named loosely | Regenerate with hex values in block 5. A cast alone: E3, or color-correct outside. |
| Cutout has a colored fringe | the key color is present in the subject, or edges are wispy | Regenerate with the other key color and solid edges. |
| Images of a set do not match | style reworded per prompt | Regenerate with the unchanged style block and the first approved image as style reference. |
| A crop cuts the subject | master without margin | Regenerate the master with the crop-master line (I3); do not slide the crop. |
| Icon is unreadable when small | too much detail | Regenerate: one symbol, two or three flat colors. |
| Prompt was cut off or ignored at the end | longer than the generator reads | Shorten to `prompt_words`, following the cut order of I2. |
