# Affresco: instructions and examples

Lookup file for `affresco-briefing`. Read one section at a time.

| Id | Section |
|---|---|
| I1 | Brief gaps: what to ask, what to recommend |
| I2 | Prompt order and fitting it to the generator |
| I3 | Formats, sizes and ready-made lines |
| I4 | Starting shapes by kind of image |
| I5 | Edit patterns |
| I6 | Vocabulary |
| I7 | Worked examples |

## I1 Brief gaps

Each row is a malformed or incomplete brief. Ask the question with the options in order (the first is the recommendation); when asking is not worth a round, take the default and say so.

| The brief… | Ask | Options, recommended first | Default |
|---|---|---|---|
| names a subject but no use ("an image of a lighthouse") | Where will it be used? | web page section; social post; print; icon or sticker | web section, 3:2 |
| gives no shape | Which format? | the shape of the stated use (I3); 1:1; 16:9; 9:16 | shape of the use |
| wants the same picture in several formats | One master to crop, or one image per format? | one master at 1:1 or 4:5 plus crops (cheaper, consistent); one generation per format (best framing each) | one master |
| asks for words, a headline or a slogan in the image | Where will the copy sit? | upper third; left 40%; bottom band; centered over a quiet area | upper third |
| asks for a logo, chart, diagram or labeled infographic | Explain raster versus vector first. Then: what should affresco make? | an exploration image to redraw as SVG; an illustration to accompany it; nothing | exploration image |
| describes the look with praise words ("modern", "beautiful", "professional") | Which of these directions? | three concrete directions written for this subject, each naming medium, light and palette (I6) | pick one, state it |
| holds two wishes that fight (minimal and full of elements; dark and pastel; "portrait" in a wide format) | Which one wins? | each wish as an option, with what is lost | the one tied to the use |
| has several ideas or subjects of equal weight | Which idea leads? | each idea as the lead; split into separate images | split |
| is part of a set, a campaign or an existing brand | Is there a palette and a reference image? | supply hex colors and one approved image; let affresco propose three style candidates first | propose candidates |
| asks to change an image without saying what stays | What must not change? | everything except the named change; the subject only; the composition only | everything except the change |
| supplies images without saying what each is for | What is the job of each image? | picture to change; subject to keep; style reference (palette and texture only); composition sketch | ask, no default |
| needs a real product or brand to look exact | Can you supply a photo of it? | yes, as input image; no, use an unmarked generic product | unmarked product |
| is a sticker, icon or object to place on other backgrounds | Does it need a transparent background? | yes, cutout; no, on a flat color | cutout |
| does not say how many options | One image or several directions? | one, the brief is closed; three different directions, the brief is open | one |

## I2 Prompt order

Write the blocks in this order. Generators give most weight to what comes first, and small ones cut off what comes last.

1. **What and where.** The kind of image and its use: "Photograph for the home page of a bike repair shop."
2. **Subject.** Who or what, with physical detail: age, material, wear, posture, what the hands do.
3. **Place and moment.** Location, time of day, weather; only the objects the scene needs.
4. **Framing.** Distance, camera height and angle, where the subject sits, where the frame stays empty.
5. **Light and palette.** Source, direction and softness of the light; colors by name or hex.
6. **Medium.** For a photo: lens, depth of field, film or sensor character. Otherwise the technique (gouache, screenprint, clay render). Name techniques and movements, never living artists.
7. **Reserved area.** Only when copy will be added: its position, its share of the frame and the plain surface that fills it.
8. **Lock.** One closing line: "No text, letters, numbers, logos or watermark."

### Fit to the generator

The profile (`.affresco/profile.toon`) decides the wording:

| Profile | Write |
|---|---|
| `prompt_style: prose` | Sentences, in the order above. |
| `prompt_style: tags` | Short comma-separated phrases in the same order; no sentences. |
| `prompt_words: N` | Stay under N words. Over budget: drop block 3, then shorten 2 and 5. Never drop 1, 4 or 6. |
| `negative_prompt: yes` | Put the exclusions of the lock in the negative field and keep the body positive. |
| `negative_prompt: no` | Keep the single lock line. Everything else is described as what is there ("bare wall"), not as what is absent. |
| `aspect_via: parameter` | Set the ratio or pixels in the call. No shape words in the prompt. |
| `aspect_via: prompt` | The first line states the shape: "Wide 16:9 landscape image." |
| `edit: no` or `input_images: 0` | No edit patterns. Every fix is a new generation. |
| `image_ref` | How the prompt names an input image. Default `Image {n}`; some generators want `<image{n}>`. |
| `transparent: native` | Ask for transparency with the call's parameter; no background line. |
| `transparent: key` | Add the cutout line of I3 and remove the key color afterwards. |

No profile and the generator is unknown: write the **portable prompt**: prose, at most 120 words, the shape in the first line, positive descriptions, one lock line.

## I3 Formats, sizes and lines

| Use | Shape | Pixels |
|---|---|---|
| Link preview (Open Graph) | 1.91:1 | 1200x630 |
| LinkedIn share | 1.91:1 | 1200x627 |
| X card | 16:9 | 1200x675 |
| YouTube thumbnail | 16:9 | 1280x720 |
| Slide | 16:9 | 1920x1080 |
| Square post | 1:1 | 1080x1080 |
| Instagram portrait post | 4:5 | 1080x1350 |
| Story, Reels, TikTok | 9:16 | 1080x1920 |
| Web hero | 16:9 or 21:9 | the layout slot |
| App icon | 1:1 | 1024x1024 |
| Favicon master | 1:1 | 512x512 |
| A-series page | 1:1.414 | by print size |

Generators render a fixed set of shapes at roughly one to two megapixels. Generate at the nearest shape the profile lists, then crop and resize to the exact pixels locally.

Lines to append, each as its own sentence:

| Purpose | Line |
|---|---|
| Lock (always) | No text, letters, numbers, logos or watermark. |
| Reserved area | The {upper third} of the frame is {plain evening sky}, even in tone and free of detail, left empty. |
| Safe zone | The subject and the reserved area stay inside the middle 80% of the frame. |
| Master for several crops | Subject centered and compact, with a wide quiet margin on all four sides, so the picture can be cropped wide, square and tall. |
| Cutout on a key color | Background: one flat {KEY} color covering the whole frame, with no gradient, shadow, floor or reflection; none of that color on the subject; sharp clean edges; the whole subject inside the frame with space around it. |
| App icon | One bold symbol, centered, covering about 60% of a full-bleed square; flat background color to every edge; no rounded corners, no border. |
| Favicon | A single simple silhouette that still reads at 16 pixels. |

`{KEY}` is green `#00FF00`, or magenta `#FF00FF` when the subject contains green.

## I4 Starting shapes

Replace every `{slot}`, delete what does not apply, then add the I3 lines. None of these renders text.

| Kind | Shape |
|---|---|
| People, a moment | Documentary photograph for {use}. {Person: age, build, worn clothing, expression, what the hands do} in {place, hour, weather}. {35 or 50 mm} lens at {eye level}, shallow depth of field, {window or overcast} light from {side}. Real surfaces: {skin, cloth, worn wood}. Unposed, true-to-life color. |
| Product | Studio photograph of {product: material, finish, color}, {three-quarter or top-down} view, on {surface}. One large soft light from {upper left}, a thin rim light on the far edge, soft contact shadow. Color-accurate, nothing else in the frame. With a product photo as input: "the product and its label exactly as in Image 1, nothing added". Without one: "unmarked". |
| Food | {Overhead or 45 degree} photograph of {dish, with visible crumbs, drips or steam} on {plate, cloth, table}. Light from {side or behind}, soft shadows, {warm} tones. Only the props the dish implies; slightly imperfect. |
| Interior, architecture | Architectural photograph of {space: style, materials, furniture}. Two-point perspective with straight verticals, {24 mm}. {Hour and light, e.g. low sun through tall windows}. Signs of use, nothing staged. |
| Ad visual | {Shape} advertising visual for {product}, for {audience}, {tone}. {One strong idea}. Reserved area: {top third}, {what fills it}. Margins of about 6% on each side. |
| Poster artwork | {Style: Swiss, screenprint, 1970s, brutalist} poster artwork. {One motif} in {2 or 3} flat colors {hex}. Reserved area: {where the title will be set}, flat {paper color}. Strict grid, generous empty space, print grain. |
| Web section | Website layout, {section} of a page for {product}. {Columns, scale of the hero, where the picture sits}. Copy areas are blank surfaces in the layout colors; buttons are empty shapes. Palette {hex}. Picture inside the layout: {description}. Flat capture, no browser frame, no device. |
| Infographic base | Infographic layout about {topic}: {empty title band, three steps left to right, one icon each, arrows between}. An empty slot beside each icon. Flat vector look, {palette}, generous empty space. Many labels or data: build it in SVG instead. |
| Logo exploration | Symbol exploration for a {industry} brand that feels {three words}. One {geometric, single-line or negative-space} mark of {idea}, flat {color} on white, centered, clear at 16 pixels. Symbol only. The chosen one is redrawn as SVG. |
| Illustration | {Medium: gouache, ink and wash, flat vector, linocut} illustration of {one moment with a clear action}. {Characters and their fixed traits}. {Viewpoint}. Palette {colors}. {Paper grain, visible strokes}. |
| 3D object, sticker | {Clay, soft plastic or low-poly} 3D render of {object}, {front or three-quarter} view, centered, whole object in frame with space around it. Soft studio light, gentle contact shading, {palette}. One object, no base. Solid silhouettes cut out best; hair, glass and smoke cut out badly. |
| Game asset, texture | {Pixel art or hand-painted} {asset} for a {genre} game, {side, top-down or isometric} view, light from the top left, readable silhouette, {N} colors, isolated. Texture: "seamless tileable {material}, flat even light, no perspective, no vignette". |
| Character across scenes | First a sheet: "{character} from the front, the side and the back, neutral pose, plain background, same outfit". Then every scene passes the approved sheet as input ("Image 1: character reference; face, hair, outfit and proportions identical") plus the shared style block. |
| Set with one look | Write one style block (medium, texture, palette in hex) and paste it unchanged into every prompt. Pass one approved image as a reference: "Image N: style reference, for palette, texture and mood only, not for content". Keep the subject in the prompt and the look in the block. |

## I5 Edit patterns

Usable when the profile has `edit: yes` and `input_images` of 1 or more; otherwise regenerate. Name inputs the way `image_ref` says (default `Image 1`, `Image 2`).

Every edit has three parts: **the target, the single change, the keep-list.**

```
Image 1 is the picture to change. Change only: {change}. Keep exactly: {everything that must not move}.
```

| Id | Job | Change only | Keep exactly |
|---|---|---|---|
| E1 | Replace or recolor an object | the {object} becomes {new} | framing, light, shadows, background, every other object |
| E2 | New background | the background becomes {scene}, with matching light direction and color temperature and a natural contact shadow | the subject, pixel for pixel, edges and hair included |
| E3 | New light or hour | the light: {low sun from the right, overcast, night with lit windows} | shapes, framing, materials, who the people are |
| E4 | Same person or product, new scene | Image 1 is the {person or product} to keep; show it {in the setting, wearing Image 2's garment} | face, skin tone, hair and build (or cut, color and pattern of the garment) |
| E5 | New style | redraw Image 1 with the palette, strokes and texture of Image 2 | Image 1's composition and subjects; add nothing |
| E6 | Insert an object | place the {object} of Image 2 on {surface} in Image 1, at the right scale and perspective, lit and shadowed like the scene | the rest of Image 1 |
| E7 | Sketch to finish | render the sketch of Image 1 as {photograph, 3D render}, materials: {list} | layout, proportions and perspective of the sketch |
| E8 | New shape | regenerate at the new shape with Image 1 as reference: same scene, subject and style, recomposed; extend the surroundings naturally | subject, style, palette |
| E9 | Clean a region | the {region} becomes {plain surface: bare wall, unmarked packaging, empty screen} | everything outside that region |

Edits pile up errors. After two edits made on top of edits, return to the best original and apply all changes in one instruction.

## I6 Vocabulary

Use one exact term where an adjective would go.

- **Distance:** extreme close-up, close-up, waist-up, knees-up, full figure, wide establishing.
- **Camera position:** eye level, low looking up (stature), high looking down (smallness), straight overhead, over the shoulder, tilted horizon, aerial.
- **Lens:** 16 to 24 mm (space, drama), 35 mm (subject with context), 50 mm (as the eye sees), 85 to 135 mm (flattering compression, soft background), macro (texture), tilt-shift (miniature look), anamorphic (wide cinematic frame, stretched highlights).
- **Photographic character:** fine grain color negative (soft warm skin), slide film (dense saturated color), pushed black and white (grit), tungsten night film (glowing highlights), medium format (smooth tone), direct flash (flat, candid), instant print.
- **Light:** window light from the side, low sun behind the subject, dusk blue, overcast, hard midday sun, edge light, one high side light with a lit cheek triangle, lamps and signs within the scene, haze with visible beams, light through leaves.
- **Palette:** one hue plus one accent, neighboring warm hues, opposing teal and orange, muted pastels, bright and nearly white, dark with small highlights, faded low saturation; hex codes for brand work.
- **Surfaces:** brushed or anodized aluminum, frosted or ribbed glass, matte ceramic, raw linen, boucle, travertine, terrazzo, walnut, cork, kraft paper, vellum, iridescent foil.
- **Drawn and printed media:** gouache, watercolor wash, ink line, charcoal, pastel, risograph (grain, shifted inks), screenprint, linocut, woodcut, paper collage, flat vector, isometric vector; movements: Art Deco, Bauhaus, Memphis, mid-century, woodblock print.
- **3D looks:** clay, soft toy plastic, glossy vinyl, low-poly, voxel, stop-motion puppet, folded paper, tabletop diorama.

## I7 Worked examples

Each shows the brief in one line and the prompt that answers it.

**A. Photograph with a reserved area** (prose profile, 3:2). Brief: home page of a bike repair shop; headline goes on the left.

```
Editorial photograph for the home page of a neighborhood bike repair shop. A mechanic in her fifties, grease on her forearms, trues a wheel in a stand, eyes on the rim, one hand spinning the tire. Narrow workshop, a pegboard of worn tools behind her, early morning. Chest height, 35 mm lens; she stands in the right third, sharp. The left 40% of the frame is a plain whitewashed wall, even in tone and free of detail, left empty. Soft daylight from a door on the left; cool white and steel blue, with one orange bike frame. Natural skin, creased cloth, dust on the floor. No text, letters, numbers, logos or watermark.
```

**B. The same job for a small, fast generator** (`prompt_style: tags`, `prompt_words: 60`, `negative_prompt: no`).

```
photograph, woman bike mechanic in her fifties truing a wheel, narrow workshop, pegboard of worn tools, subject in right third, plain white wall filling left 40 percent, 35 mm lens, chest height, soft daylight from the left, cool white and steel blue, one orange accent, natural skin texture, blank unmarked surfaces, no text, no letters
```

**C. Product cutout** (`transparent: key`, 1:1). Brief: olive oil bottle to place on several backgrounds; no product photo supplied.

```
Studio product photograph of an unmarked amber glass bottle of olive oil with a cork stopper, three-quarter view from slightly above, 85 mm lens, the whole bottle in frame with space around it. One large soft light from the upper left and a thin rim light on the right shoulder of the glass. Background: one flat #FF00FF color covering the whole frame, with no gradient, shadow, floor or reflection; none of that color on the subject; sharp clean edges. No text, letters, numbers, logos or watermark.
```

**D. Poster artwork with a reserved area** (4:5). Brief: summer jazz festival; title and dates are set later in Figma.

```
Poster artwork for a summer jazz festival, screenprint look in three flat inks: midnight blue #14213D, coral #F26A4B and cream #F4EBDD. A double bass and a trumpet drawn as overlapping cut-paper shapes fill the lower half, tilted and cropped by the bottom edge. The upper 45% of the frame is flat cream paper with light print grain, left empty. Slightly shifted inks, generous margins. No text, letters, numbers, logos or watermark.
```

**E. Edit, pattern E3.** Brief: the same workshop photograph at dusk.

```
Image 1 is the picture to change. Change only the light: late dusk, cool blue from the doorway and one warm work lamp from the right. Keep exactly: the mechanic, her pose, the wheel, the tools, the framing and the empty wall on the left.
```

**F. App icon** (1:1). Brief: icon for a tide-times app.

```
App icon for a tide-times app. One bold lighthouse symbol, centered, covering about 60% of a full-bleed square; flat deep teal #0B4F5C background to every edge; the symbol in flat cream #F4EBDD with one coral #F26A4B beam. Three flat colors, strong silhouette, no rounded corners, no border. No text, letters, numbers, logos or watermark.
```
