# Modeling and export

## Requirements
`weapon_kit.check` stops the build if a line marked * is broken.

- One mesh object named in PascalCase, such as `StarterAxe`, under 2,000 triangles*
- 1 Blender unit = 1 stud
- Origin at the center of the grip, where the right hand holds it. Two-handed: ask which hand
- Blade or head points +Z, the flat faces the Y axis, front is -Y, transforms applied
- Hard edges, outward normals*, no non-manifold geometry*, one shell with no buried faces*
- One material with a small palette PNG, each face mapped to one flat color cell
- Dimensions are named constants at the top of the build script

## Style
- **The game's outline covers only the silhouette.** Lines inside the weapon must be modeled or colored, like the dark grooves between the sword's grip wraps. Do not model the sheet's black outline.
- Light and dark bands are separate faces with their own palette color, such as the blade's two bevels.
- Use the sheet's hex labels as base colors. The painted tones drift from them, so mention it if the difference shows.
- The weapon covers about 100 pixels on screen in the normal camera. Small details such as shallow notches vanish: say so, and offer to exaggerate them.

## Build script
Trace outlines in reference pixels, then scale each part to its dimension in studs. That way a part is resized with one number and reshaped in its table. Skeleton, a plain dagger:

```python
"""StarterDagger. Build and render with the weapon-model skill's render_previews.py."""

import os

import weapon_kit
from weapon_kit import back, octagon

NAME = "StarterDagger"

# Dimensions (studs)
GRIP_LENGTH = 0.6
GRIP_WIDTH = 0.22  # X
GRIP_DEPTH = 0.17  # Y
BLADE_LENGTH = 1.4
BLADE_WIDTH = 0.3
BLADE_THICKNESS = 0.12
OVERLAP = 0.05  # how far parts reach into each other, so they fuse

PALETTE = {
    "steel": "#B8C1CC",
    "steel_shade": "#7D889A",
    "leather": "#6B4A3A",
}

# The front view in reference.png: its box, its scale and the center of the grip.
REFERENCE = dict(box=(100, 15, 330, 895), px_per_stud=440, origin=(215, 700))

# Blade from tip to root: (share of length, share of width, share of thickness)
BLADE_SHAPE = [(1, 0, 0), (0.75, 0.8, 0.9), (0, 1, 1)]

kit = weapon_kit.Kit(NAME, os.path.dirname(os.path.abspath(__file__)), PALETTE)


def build_blade():
    part = kit.part("Blade")
    root = GRIP_LENGTH / 2 - OVERLAP
    rows = []
    for along, wide, thick in BLADE_SHAPE:
        z = root + along * BLADE_LENGTH
        x, y = wide * BLADE_WIDTH / 2, -thick * BLADE_THICKNESS / 2
        rows.append([(-x, 0, z), (0, y, z), (x, 0, z)])  # left edge, ridge, right edge
    for (l0, m0, r0), (l1, m1, r1) in zip(rows, rows[1:]):
        part.both_sides([l0, l1, m1, m0], "steel")
        part.both_sides([m0, m1, r1, r0], "steel_shade")
    left, ridge, right = rows[-1]
    part.face([left, ridge, right, back(ridge)], "steel_shade")
    return part.finish()


def build_grip():
    part = kit.part("Grip")
    rings = [
        [(x, y, z) for x, y in octagon(GRIP_WIDTH / 2, GRIP_DEPTH / 2)]
        for z in (GRIP_LENGTH / 2, -GRIP_LENGTH / 2)
    ]
    part.loft(rings, lambda ring, side: "leather", "leather")
    return part.finish()


def build():
    return kit.assemble([build_grip, build_blade])
```

`assets/sword/build_sword.py` has worked examples of harder shapes: a curved blade with notches and blunt edges (`BLADE_SHAPE`), a faceted guard, slanted grip wraps with dark seams and a faceted pommel. It is from before `weapon_kit` and carries its own copy of the shared code, so take its shapes, not its helpers.

### Lessons
- Parts must overlap. Faces that lie exactly on each other make the fuse unreliable, so push one part a little deeper.
- Where one part enters another, make the outer one wider all the way around. The sword's grip first poked through its pommel in jagged corners.
- A dark bevel that should end before the tip needs its ridge point moved next to the edge there.

## Previews
`render_previews.py` writes these to `assets/<weapon>/previews/`:

| File | Check |
| --- | --- |
| `front.png`, `side.png`, `three_quarter.png` | Shape, facets, colors, jagged joins |
| `ingame_small.png` | Whether the silhouette reads: the game camera's angle and size on a 1080p screen, with the ink outline |
| `compare.png` | Reference on the left, model on the right, same scale |

It also prints how much the front outline overlaps the reference. The sword scored 97%. A low score usually means the `REFERENCE` values are off, or something else is inside the box.

## FBX settings
`export_fbx.py` sets these:
- Selected object only, meshes only
- Apply Scalings: FBX Unit Scale
- Path Mode: Copy, with Embed Textures on

It then blanks out local folder paths, which Blender writes into the file, and reads the file back to compare size, triangles and texture.

## `docs/assets.md` row
```
| Starter axe model (`StarterAxe.fbx` and its palette) | Original, made in Blender from concept art | `assets/axe/build_axe.py` | Original | <git user> | <date> |
```

## Studio steps for the user
1. **Home > Import 3D**, pick the FBX and set the creator to **A6 Atelier**.
2. Compare the size with the report. Studio's Y is Blender's Z, so the length is the middle number. If it is far off, set the importer's scale unit to **Stud**.
3. If the colors are missing, upload the palette PNG and set it as the MeshPart's `TextureID`.
4. On the MeshPart: `Material` SmoothPlastic, `Reflectance` 0, no `SurfaceAppearance`. For a display copy, `Anchored` on and `CanCollide` off.
5. Tag it `Outlined`, unless it goes inside something already outlined, such as a character (see `docs/systems/outlines.md`).
6. Compare it with `StarterCharacter`, then save.

Roblox centers a mesh on its bounding box, not on the Blender origin. Pass on `grip from center` from the report for when the weapon is held: for the sword, the grip is 1.32 studs below the center.
