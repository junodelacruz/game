# Attack VFX

**Owner:** junodelacruz
**Code:** `src/client/Vfx/`
**Config:** `src/shared/Config/AttackVfx.luau`
**Studio tags:** none

## Purpose
Sword attacks look fast and heavy (issue #84). Done so far: the slash of each combo attack, and
the hit.

## How it works
- `AttackVfx`: watches the attack animations of every player's character. Roblox replicates them, so each client starts
  the effects itself at the clip's `SlashStart` marker and the server sends nothing.
- `SlashShape` (pure, with tests): the shape of a slash over time.
- `SlashView`: draws it.
- `HitShape` (pure, with tests): the shapes of a hit over time, and which swing a hit belongs to.
- `HitView`: draws the hit on the target.
- `Mist`: bursts of soft smoke, also meant for dust. These are `ParticleEmitter`s with a texture built into Roblox.
- `BeamStrip` and `EffectLoop`: what the views share. The other shapes are made of `Beam`s, which need no uploaded images, and
  finished effects are kept and reused.

Attacks 1 to 3 are crescent arcs. Attack 4 is a thrust: a spear of light from the sword hip to the target.

### The hit
- It starts when a dummy's `DummyHealth` drops. The server does not say who hit it, so the client takes the latest swing
  within `maxReach` and `maxDelay`. Two players hitting one dummy at the same moment can get each other's direction.
- The attacker's own client also stops the attack animation for `freeze.time`, once for each swing. It then plays
  faster during `freeze.catchUp`, so the combo's timing does not change. The slash itself keeps moving.
- Like the damage number, it shows as late as the server's answer: a slow connection makes the freeze late too.
- `attacks` has the size of each attack's hit and the way it pushes. The finisher's is bigger.

### Layers
Every effect has these layers.

| Layer | Slash | Hit |
| --- | --- | --- |
| Core | Glowing white band behind the leading end, gone first | Glowing star, gone first |
| Form | White crescent or spear, made of three strands lying edge to edge | Spikes, and two rings already broken into arcs |
| Dark backdrop | Two transparent black ribbons behind it, wider than the form | A wider black strip behind the star, spikes, rings and sparks; a soft dark layer in the smoke |
| Motion | Sweeps out during `reveal`, up to the hit, then drifts on a little | Spikes are longer along the push, and sparks and smoke fly that way |
| Contact | A scratch on the ground where an arc passes close to it | A broken ring on the ground under the target |
| Debris | Thin streaks beside it, and slivers thrown off the leading end | Sparks that fall |
| Tail | The strands shrink apart, break across at their `tears` and wear away from where the swing began | Rings shorten and break again; the smoke spreads and thins out |
| Light | A short, weak `PointLight` | The same, on the target |

### Rules
- The slash follows the character during `reveal`, then stays where it is.
- `reveal` must match the time from `SlashStart` to the hit, which is 3 frames in every clip.
- An attack added to the combo needs a shape in `slash.shapes`, in the same order.
- Beams are flat. `pitch` and `bank` turn an arc towards the combat camera; check a new shape from there.
- Keep the backdrop's `zOffset` well behind the form's. At -0.3 it was drawn over the white in places.
- Smoke is soft, realistic mist with no outline, unlike the hard shapes around it.

## Known limits
- A slash further than `maxDistance` from the camera is not shown.
