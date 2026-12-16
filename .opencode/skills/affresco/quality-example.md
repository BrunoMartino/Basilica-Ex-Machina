# Affresco: quality checks

Lookup file for `affresco-briefing`. Read one section at a time. Commands assume a shell with ImageMagick 7 (`magick`); without them, do the same check by eye.

| Id | Section | When |
|---|---|---|
| Q1 | Prompt pre-flight | before every generation |
| Q2 | Attempts | before generating more than one image |
| Q3 | Image | every result |
| Q4 | Color | a palette or a set was asked |
| Q5 | Text | every result |
| Q6 | Cuts and crops | several formats, exact pixels or a cutout |
| Q7 | Icons and favicons | icons |

## Q1 Prompt pre-flight

Read the prompt as the generator will: every noun gets painted, every vague word becomes its default. Fix each hit before sending.

| Check | A hit is | Fix |
|---|---|---|
| Praise words | "masterpiece", "8k", "4k", "ultra detailed", "best quality", "award-winning", "stunning", "trending on…" | Delete them and describe the look. Keep one only if the generator's own documentation asks for it. |
| Too thin | fewer than about 15 words | Add subject detail, framing and light. |
| Over budget | more words than `prompt_words` | Cut in the order given in I2. |
| Shape conflict | "portrait", "vertical" or "tall" in a wide frame; "landscape", "wide" or "panoramic" in a tall one | Remove the word or change the format. |
| Text request | any quoted string, or a word asking for lettering (headline, caption, slogan, label, wordmark) | Remove it and reserve the area (rule). |
| Missing lock | a generation prompt without the lock line, or without the exclusions in the negative field | Add it once, at the end. |
| Negations in the body | "no cars", "without people" in the description | Say what is there instead: "empty street". Generators often paint what is named. |
| Photo without a camera | no lens, distance or light direction | Add all three. |
| Two leading subjects | more than one thing competing for the center | Choose one; the other becomes background or its own image. |
| Reserved area vague | "space for text" | State position, share of the frame and the surface that fills it. |
| Cutout with a scene | background, floor, sky or horizon words in a cutout prompt | Remove them; the subject sits on the key color. |
| Key color in the subject | green subject on a green key | Switch the key to magenta `#FF00FF`. |
| Edit without a keep-list | only the change is stated | Add "Keep exactly: …" (I5). |
| Inputs without roles | images passed with no job each | One role line per image. |
| Set without a shared block | style reworded from prompt to prompt | Paste the same style block unchanged. |

## Q2 Attempts

- Closed brief: one image. Open brief: up to three, each a different direction (medium, light or composition), never three samples of one prompt.
- Before a paid or slow batch, tell the user how many images it is.
- Change one thing per attempt. If the generator exposes a seed, keep it fixed while testing a wording change, and change it only to get a new sample of an unchanged prompt.
- Several outputs: put them on one numbered sheet, choose by number, and open at full size only the finalists.

```bash
magick montage -label '%f' a.png b.png c.png -tile 3x -geometry 512x512+8+8 sheet.jpg
```

- A small local fault on a good image is fixed by an edit (`.opencode/skills/affresco/symptom-fixes.md`), not by a new batch.
- Three rounds without passing: stop and report the gap.

## Q3 Image

Look at the delivery size first, then at 100%.

| Look at | Pass when |
|---|---|
| Subject | It is what the brief asked, in the asked number, doing the asked action. |
| Composition | The subject sits where the brief placed it; nothing important touches an edge. |
| Bodies | Hands have five fingers and a plausible grip; faces are symmetrical; limbs connect. |
| Geometry | Horizons are level, verticals are straight, repeated objects are not melted together. |
| Focus | The sharpest thing is the subject. |
| Surface | No smeared patches, doubled edges, banding in gradients or pasted-looking objects. |
| Extras | Nothing appears that the brief excluded or did not ask for. |

## Q4 Color

| Look at | Pass when |
|---|---|
| Palette | The dominant colors match the hex values of the brief. Reduce the image to six colors and compare. |
| Cast | Whites and grays are neutral, or tinted the way the brief asked. |
| Range | No large area is burnt to pure white or sunk to pure black, unless asked. |
| Reserved area | Its tone is even enough for copy; decide whether light or dark copy will read on it and report that. |
| Set | Images of one set share palette, white balance and contrast; compare them side by side. |

```bash
magick in.png -resize 200x200 -colors 6 -unique-colors txt:-
```

## Q5 Text

The image must carry no letters, and the reserved area must be usable.

- Crop the reserved area at full resolution and look: empty, even, at the position and size of the brief.
- Crop the places where generators add lettering on their own: signs, shop fronts, packaging, screens, book spines, clothing, the corners (watermark, signature).
- OCR, when available, is only an alarm: any string it finds is confirmed on the crop. It misreads decorative shapes.
- Lettering that came from an input image is compared against that image: same position, same characters.
- Report the reserved area as position plus share of the frame, for whoever sets the copy.

```bash
magick in.png -crop 1536x512+0+0 +repage crop.png
```

## Q6 Cuts and crops

- Several formats from one picture: generate one master at 1:1 or 4:5, never at an extreme shape. A wide master cropped to 9:16 keeps a strip about a third of its width.
- The subject and the reserved area stay inside the middle 80% of the master.
- Cut every format from the original master, not from an already resized copy.
- Check the two most extreme crops first (the widest and the tallest): subject whole, reserved area whole.
- A crop that cuts the subject is fixed with a new master with more margin, not by sliding the crop.
- A format that matters most deserves its own generation.
- Cutout: view it over a light and over a dark background. A colored fringe means the key color leaked; rerun with the other key color and solid edges.

## Q7 Icons and favicons

- Judge the icon at 32 and 16 pixels, not at full size. If the symbol turns to mush, simplify the prompt and regenerate.
- One symbol, two or three flat colors. Gradients and glow survive at 512 pixels and vanish at 16.
- The symbol stays inside the middle 80%; the artwork is a full-bleed square, because each platform applies its own corner mask.
- Sizes to derive from the master: 16, 32, 48 (favicon), 180 (Apple touch icon), 192 and 512 (web app).
- An icon that must match existing vector icons is drawn in SVG (rule).

```bash
magick icon.png -resize 32x32 icon-32.png
```
