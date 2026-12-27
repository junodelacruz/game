# Reference sheet prompt

For ChatGPT image generation. Based on the prompt that made the starter sword's sheet.

## Attach
1. **Shape:** an image of a similar weapon, for direction only.
2. **Style:** an image of the art style. For a matching set, use `assets/sword/reference.png`.

If only one is attached, remove the other's line from the prompt.

## Template
Replace every `<...>`. The parts must add up to the total length.

```
Create a model reference sheet for a <one-handed starter sword> for a Roblox dungeon crawler.

Attached images:
- Image 1 is the shape: use it for direction only and do not copy any one weapon.
- Image 2 is the art style: thin black outlines and flat, pastel-like colors.

Design:
- <Curved blade, as in image 1>
- <Short crossguard, wrapped grip, small solid pommel>
- Dark fantasy
- Slightly chunky, exaggerated proportions, so it reads clearly from a high camera
- Overall length about <4> units: <blade 3; guard, grip and pommel 1>
- Flat colors only, at most 4: <steel, dark steel, leather brown, one accent on the pommel>
- Hard-edged shapes. No gradients, textures, engravings, glow or wear

Layout, on one landscape image with a plain white background:
- Front view (flat of the <blade>)
- Side view (edge-on, showing thickness)
- Three-quarter view
- Close-up of the <guard, grip and pommel>, seen from the front
- Color swatches with hex codes, only for colors that appear on the weapon

Front and side views must be orthographic with no perspective, drawn at the same scale, upright with the <tip> up, aligned at the top and bottom. The grip must be exactly vertical. Leave clear white space between the drawings. The design must be identical in every view: same outline, same notches, same light and dark sides. No characters, hands, scenery or shadows.
```

## Added since the sword
Its sheet had these problems, so the template now asks for them outright:
- The purple accent was in the swatches but nowhere on the sword. Say where the accent goes.
- The close-up had its light and dark sides swapped and was missing a notch.
- The side view's tip was lower than the front view's.

## If the sheet comes back wrong
Ask for one fix at a time in the same chat, for example: "Keep everything the same, but make the side view exactly as tall as the front view." Small differences do not matter: the front view wins for outline and the side view for thickness.
