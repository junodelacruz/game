# Attack VFX

**Owner:** junodelacruz
**Code:** `src/client/Vfx/`
**Config:** `src/shared/Config/AttackVfx.luau`
**Studio tags:** none

## Purpose
Sword attacks look fast and heavy (issue #84). Done so far: the slash of each combo attack.

## How it works
- `AttackVfx`: watches the attack animations of every player's character. Roblox replicates them, so each client starts
  the effects itself at the clip's `SlashStart` marker and the server sends nothing.
- `SlashShape` (pure, with tests): the shape of a slash over time.
- `SlashView`: draws it with `Beam`s, which need no uploaded images. Finished slashes are kept and reused.

Attacks 1 to 3 are crescent arcs. Attack 4 is a thrust: a spear of light from the sword hip to the target.

### Layers
Every effect has these layers. For the slash:

| Layer | Slash |
| --- | --- |
| Core | Glowing white band behind the leading end, gone first |
| Form | White crescent or spear, made of three strands lying edge to edge |
| Dark backdrop | Two transparent black ribbons behind it, wider than the form |
| Motion | Sweeps out during `reveal`, up to the hit, then drifts on a little |
| Contact | A scratch on the ground where an arc passes close to it |
| Debris | Thin streaks beside it, and slivers thrown off the leading end |
| Tail | The strands shrink apart, break across at their `tears` and wear away from where the swing began |
| Light | A short, weak `PointLight` |

### Rules
- The slash follows the character during `reveal`, then stays where it is.
- `reveal` must match the time from `SlashStart` to the hit, which is 3 frames in every clip.
- An attack added to the combo needs a shape in `slash.shapes`, in the same order.
- Beams are flat. `pitch` and `bank` turn an arc towards the combat camera; check a new shape from there.
- Keep the backdrop's `zOffset` well behind the form's. At -0.3 it was drawn over the white in places.

## Known limits
- A slash further than `maxDistance` from the camera is not shown.
