# Attack VFX

**Owner:** junodelacruz
**Code:** `src/client/Vfx/`
**Config:** `src/shared/Config/AttackVfx.luau`, `src/shared/Config/Dust.luau`, `src/shared/Config/AttackSound.luau`
**Studio tags:** none

## Purpose
Sword attacks and running look fast and heavy (issue #84). Done so far: the slash of each combo attack, the hit,
dust under the feet, and sounds.

## How it works
- `AttackVfx`: watches the attack animations of every player's character. Roblox replicates them, so each client starts
  the effects itself at the clip's `SlashStart` marker and the server sends nothing.
- `SlashShape` (pure, with tests): the shape of a slash over time.
- `SlashView`: draws it.
- `HitShape` (pure, with tests): the shapes of a hit over time, and which swing a hit belongs to.
- `HitView`: draws the hit on the target.
- `Mist`: bursts of soft smoke and dust. These are `ParticleEmitter`s with a texture built into Roblox.
- `StepLogic` (pure, with tests): when a running foot lands, from its height.
- `DustVfx`: kicks up dust at each running step, and where an attack plants a foot.
- `AttackSound`: plays the swing and hit sounds. `VoiceLogic` (pure, with tests) picks which of its players to use.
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

### Dust
- Running: there are no step markers. `DustVfx` reads the height of every player's feet each frame, so any run animation
  works, on every client. A step counts when the foot has been above `step.lift` and comes below `step.land`.
- Attacks: a burst at the clip's `FootDown` marker, under the foot named in `plants`.
- It takes some of the ground's color. Nothing shows when there is no ground right under the foot.

### Sounds
- A swing sounds from the attacker at `SlashStart`, and a hit from the target when its health drops. Every client plays
  them itself, for every player.
- They use `AudioPlayer` and `AudioEmitter`, heard from the camera. Each sound has up to `maxVoices` players, so that
  several fights at once do not cut each other off.
- How the sounds are designed and built: `docs/sound-style.md`.

### Layers
Every effect has these layers.

| Layer | Slash | Hit | Dust |
| --- | --- | --- | --- |
| Core | Glowing white band behind the leading end, gone first | Glowing star, gone first | Dense puff right under the planted foot, gone first (attacks only) |
| Form | White crescent or spear, made of three strands lying edge to edge | Spikes, and two rings already broken into arcs | Soft, pale puffs |
| Dark backdrop | Two transparent black ribbons behind it, wider than the form | A wider black strip behind the star, spikes, rings and sparks; a soft dark layer in the smoke | A soft dark layer behind |
| Motion | Sweeps out during `reveal`, up to the hit, then drifts on a little | Spikes are longer along the push, and sparks and smoke fly that way | Kicked back against the run, or outward from a planted foot |
| Contact | A scratch on the ground where an arc passes close to it | A broken ring on the ground under the target | It starts on the ground, runs along it and takes its color |
| Debris | Thin streaks beside it, and slivers thrown off the leading end | Sparks that fall | Dark specks that fall |
| Tail | The strands shrink apart, break across at their `tears` and wear away from where the swing began | Rings shorten and break again; the smoke spreads and thins out | It slows down, spreads and thins out |
| Light | A short, weak `PointLight` | The same, on the target | None of its own: the scene lights it |

### Rules
- The slash follows the character during `reveal`, then stays where it is.
- `reveal` must match the time from `SlashStart` to the hit, which is 3 frames in every clip.
- A new run animation must lift its feet above `step.lift` and plant them below `step.land`, strafing included.
- An attack added to the combo needs a shape in `slash.shapes` and a foot in `plants` (Dust), in the same order.
- Beams are flat. `pitch` and `bank` turn an arc towards the combat camera; check a new shape from there.
- Keep the backdrop's `zOffset` well behind the form's. At -0.3 it was drawn over the white in places.
- Smoke is soft, realistic mist with no outline, unlike the hard shapes around it.

## Known limits
- A slash further than `maxDistance` from the camera is not shown.
