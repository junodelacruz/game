# Attack VFX

**Owner:** junodelacruz
**Code:** `src/client/Vfx/`, `src/client/Camera/CameraShake.luau`
**Config:** `src/shared/Config/AttackVfx.luau`, `src/shared/Config/Dust.luau`, `src/shared/Config/AttackSound.luau`,
`src/shared/Config/CameraShake.luau`
**Studio tags:** none

## Purpose
Sword attacks and running look fast and heavy (issue #84). Done so far: a glint on the sword, the slash of
each combo attack, the hit, dust under the feet, sounds, and a light camera shake.

## How it works
- `AttackVfx`: watches the attack animations of every player's character. Roblox replicates them, so each client starts
  the effects itself at the clip's `SlashStart` marker and the server sends nothing. It does the same for the slash and
  swing sound of enemies.
- `SlashShape` (pure, with tests): the shape of a slash over time.
- `SlashView`: draws it.
- `HitShape` (pure, with tests): the shapes of a hit over time, and which swing a hit belongs to.
- `HitView`: draws the hit on the target.
- `GlintView`: draws the glint on the sword's tip.
- `Strokes`: the white lines and broken rings, with their black copies, that the hit and the glint share.
- `Mist`: bursts of soft smoke and dust. These are `ParticleEmitter`s with a texture built into Roblox.
- `StepLogic` (pure, with tests): when a running foot lands, from its height.
- `DustVfx`: kicks up dust at each running step, and where an attack plants a foot.
- `AttackSound`: plays the swing and hit sounds. `VoiceLogic` (pure, with tests) picks which of its players to use.
- `CameraShake` and `ShakeLogic` (pure, with tests): the shake of your own camera.
- `BeamStrip` and `EffectLoop`: what the views share. The other shapes are made of `Beam`s, which need no uploaded images, and
  finished effects are kept and reused.

All four attacks are crescent arcs; attack 4's comes straight down. The named shape `thrust` is a spear of light from the
sword hip to the target, for the charged slash's second hit, the finisher's stab and the enemies' thrusts.

### The glint
- It starts with the attack's clip, not at a marker, and is over about when the slash starts.
- It follows `tip`, a point on the sword part. Another sword model needs its own `tip`.
- `scales` has its size for each attack. The finisher's is bigger.

### The hit
- It starts when a damage target's `TargetHealth` drops (see [attack.md](attack.md#damage-targets)). The server does
  not say who hit it, so the client takes the latest swing within `maxReach` and `maxDelay`. Two players hitting one
  target at the same moment can get each other's direction.
- The attacker's own client also stops the attack animation for the attack's `freeze` (in `attacks`: 0.05 s), once for each
  swing. It then plays faster during `freezeCatchUp`, so the combo's timing does not change. The slash itself keeps moving.
- Like the damage number, it shows as late as the server's answer: a slow connection makes the freeze late too.
- `attacks` has the size of each attack's hit and the way it pushes. The finisher's is bigger.

### Enemies
- An enemy's swing has the slash and the swing sound of the combo attack named by its `effect`. It has no glint and no
  dust.
- The charged slash and the dash swing have two hits, each with its own marker (`SlashStart`, `SlashStart2`), slash,
  sounds, hit flash, freeze and shake (`hits` in `Config/Attack`). The dash swing's are the shapes `rising` and `spin`,
  a full circle around the character; the charged slash uses the combo's first cut and the shape `thrust`.
- An attack whose clip moves differently names its own slash shape (`slash`, from `slash.named` in the config): the red
  sweep `sweepLeft` (level, right to left) the delayed cut `overhead` and both of its thrusts `thrust`. The sound and hit flash stay the effect's,
  but `sweepLeft` and `thrust` have a `push` of their own, so the flash goes the way the blade does.
- `EnemySwingView` plays its clip on each client from the server's clock. It holds the raised pose before `SlashStart`
  (see [enemy.md](enemy.md#swings)), then the slash sweeps out at normal speed.
- When the enemy is defeated or removed, its slash disappears and its sound fades out within `cutTime`. `TargetWatch`
  says when, because an enemy is a damage target until its defeat.
- Its swings are never matched to a hit on a target, so they cause no freeze or shake there.
- A player it hits shows the hit effect of that attack. Each client sees the player's health drop and matches it to an
  enemy's swing, as for targets. There is no freeze, shake or hit sound.

### Dust
- Running: there are no step markers. `DustVfx` reads the height of every player's feet each frame, so any run animation
  works, on every client. A step counts when the foot has been above `step.lift` and comes below `step.land`.
- Attacks: a burst at the clip's `FootDown` marker, under the foot named in `plants`.
- It takes some of the ground's color. Nothing shows when there is no ground right under the foot.

### Sounds
- A swing sounds from the attacker at `SlashStart`, and a hit from the target when its health drops. Every client plays
  them itself, for every player and enemy.
- They use `AudioPlayer` and `AudioEmitter`, heard from the camera. Each sound has up to `maxVoices` players, so that
  several fights at once do not cut each other off.
- How the sounds are designed and built: `docs/sound-style.md`.

### Camera shake
- Only your own camera shakes, once for each swing of yours that hits, at the same moment as the freeze.
- The first push goes the way the sword goes. The finisher's is stronger and longer. A new shake replaces the last one.
- `CameraController` adds it to the picture only. Aiming and moving do not shake.
- Players who turned on reduced motion on their device get no shake.
- A guard, a stun and the finisher also warp the picture; see [guard.md](guard.md#shake-and-screen-warp).

### Layers
Every effect has these layers.

| Layer | Slash | Hit | Dust | Glint |
| --- | --- | --- | --- | --- |
| Core | Glowing white band behind the leading end, gone first | Glowing star, gone first | Dense puff right under the planted foot, gone first (attacks only) | Glowing four-pointed star, gone first |
| Form | White crescent or spear, made of three strands lying edge to edge | Spikes, and two rings already broken into arcs | Soft, pale puffs | Thin circle with a cross in it |
| Dark backdrop | Two transparent black ribbons behind it, wider than the form | A wider black strip behind the star, spikes, rings and sparks; a soft dark layer in the smoke | A soft dark layer behind | A wider black line behind every line |
| Motion | Sweeps out during `reveal`, up to the hit, then drifts on a little | Spikes are longer along the push, and sparks and smoke fly that way | Kicked back against the run, or outward from a planted foot | The circle opens and the cross turns, following the tip |
| Contact | A scratch on the ground where an arc passes close to it | A broken ring on the ground under the target | It starts on the ground, runs along it and takes its color | None on the ground: its light falls on the blade and hands |
| Debris | Thin streaks beside it, and slivers thrown off the leading end | Sparks that fall | Dark specks that fall | Slivers that fly out |
| Tail | The strands shrink apart, break across at their `tears` and wear away from where the swing began | Rings shorten and break again; the smoke spreads and thins out | It slows down, spreads and thins out | The circle breaks, and the cross comes apart from the middle |
| Light | A short, weak `PointLight` | The same, on the target | None of its own: the scene lights it | A short, weak `PointLight` |

### Rules
- The slash follows the character during `reveal`, then stays where it is.
- `reveal` must match the time from `SlashStart` to the hit at normal speed, which is 3 frames in every clip.
- A new run animation must lift its feet above `step.lift` and plant them below `step.land`, strafing included.
- An attack added to the combo needs a shape in `slash.shapes`, a foot in `plants` (Dust), a size in
  `glint.scales` and a shake in `CameraShake`, in the same order.
- Beams are flat. `pitch` and `bank` turn an arc towards the combat camera; check a new shape from there.
- Keep the backdrop's `zOffset` well behind the form's. At -0.3 it was drawn over the white in places.
- Smoke is soft, realistic mist with no outline, unlike the hard shapes around it.

## Known limits
- A slash further than `maxDistance` from the camera is not shown.
