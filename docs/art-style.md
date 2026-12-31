# Art Style

An inked, low-poly look: near-black outlines, flat color bands and no shine.
Reference: `assets/sword/reference.png`, the starter sword concept art.

## Outlines
- Items, interactables, NPCs, enemies and players get an outline. Floors, walls and scenery do not.
- The color is near-black (16, 13, 18). White means "you can click this" and appears only on hover.
- Outlines are Roblox `Highlight`s, about 2 pixels wide at any distance. That is clear from the normal camera and
  fine in dialogue shots, but thinner up close than in the concept art.
- Only the silhouette gets a line. Two outlined objects that overlap do have a line between them.
- **Lines inside an object are part of the asset.** Paint or model them, like the dark wraps on the sword's grip.
  Where a line matters, such as between guard and blade, put it in the palette texture or the mesh.

How it works and how to tag an object: `docs/systems/outlines.md`.

### Why not an inverted hull
An inverted hull is a slightly larger, inside-out black copy of the mesh. This compares it with `Highlight`; the
hull was not built or tested.

| | Highlight (used) | Inverted hull |
| --- | --- | --- |
| Thickness | Fixed, about 2 pixels | Any, and thicker up close |
| Lines inside the object | None | Some, where one part sticks out in front of another |
| Work per asset | A tag | An extra mesh, which must also follow animations |
| Limit | 255 at once | None, but every object is drawn twice |

Reconsider it for single hero items if close-ups need a heavier line.

## Flat color
Roblox has no custom shaders, so there are no true cel bands. The look comes from the assets and the lighting:

- Model bands as separate low-poly faces, and color them from a small flat palette. No gradients or photo textures.
- Use `SmoothPlastic` with `Reflectance` 0, and no `SurfaceAppearance`.

## Lighting
**Not final.** The place's lighting and environment are still a foundation and will change. Nothing in `Lighting`
was changed for the outlines, and they do not depend on it.

These values are a starting point for that work. They are untested.

| Property | On 2026-12-27 | Proposed | Why |
| --- | --- | --- | --- |
| `Ambient` | 70, 70, 70 | 140, 140, 150 | Softer shadows, flatter color |
| `OutdoorAmbient` | 70, 70, 70 | 170, 170, 180 | Same, outdoors |
| `Brightness` | 3 | 1.5 | Less contrast between lit and shaded faces |
| `EnvironmentDiffuseScale` | 1 | 0 | No sky tint on the palette colors |
| `EnvironmentSpecularScale` | 1 | 0 | No shine |
| `GlobalShadows` | on | on | Keeps objects on the ground |
| `DepthOfField`, `Bloom`, `SunRays` | present | off | They blur or glow over clean lines |
| `Atmosphere` | present | review | Haze washes out distant colors |

## Combat animation

The movement reference is Ghost of Tsushima; the look stays the inked low-poly style above.

- Big, slow wind-up; the blade crosses in 2 or 3 frames; hold the pose briefly, then flow into the next wind-up.
- The whole body acts: crouch, step and hips, not only the sword arm.
- Never copy, trace or upload anything from another game.
