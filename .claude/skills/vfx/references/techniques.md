# Techniques and mistakes

From the approved effects of issue #84. Numbers live in `src/shared/Config` (`AttackVfx`, `Dust`, `CameraShake`);
read them there as a starting point instead of copying them here.

## The look
The attack reference has big white crescent arcs far larger than the blade, thin streaks, faint rings around the
strike, a bright core, and a cross-and-circle glint on the sword's tip.

## Building blocks
All in `src/client/Vfx/`.

| Module | Use it for |
| --- | --- |
| `BeamStrip` | A shape whose width changes along it. It also makes the invisible anchor part |
| `Strokes` | White lines and broken rings with their black copies |
| `Mist` | Soft smoke and dust, from a texture built into Roblox |
| `EffectLoop` | Updating effects each frame; it stops when none are showing |
| `SlashShape`, `HitShape` | Shapes over time as plain numbers, with tests |

## Techniques
- **Black copy:** draw the same strip again in black, wider, mostly transparent, with a lower `zOffset` and no glow.
- **Core:** `LightEmission` 1 and a higher `Brightness` than the form, and a shorter life.
- **Tearing:** split the form into strands lying edge to edge. In the fade they shrink apart, break across at set
  joints and wear away from where the swing began, each at its own speed. Draw rings already broken into arcs.
- **Timing:** a slash sweeps out from `SlashStart` to the hit (3 frames in every attack clip), follows the character
  during that time, then stays where it is and drifts a little.
- **Markers, not timers:** start effects from the animation's markers. Where a clip has none, read the motion (dust
  reads the height of the feet).
- **Weight on a hit:** stop the attacker's animation for 0.05 s, then play faster to catch up, so the combo's timing
  does not change. The slash keeps moving.
- **Flat shapes on screen:** turn the hit and the glint to face the camera. Sparks, smoke and the ground ring
  do not.
- **Reuse:** keep finished effects in a pool, so that a swing creates nothing new.
- **Skip far effects:** show nothing further than `maxDistance` from the camera.
- **Ground:** raycast for it. Show no contact layer when there is none, and give dust some of the ground's color.

## Mistakes to avoid
- **A backdrop too close to the form.** At a `zOffset` of -0.3 the black was drawn over the white in places. Keep it
  well behind.
- **A level arc.** Beams are flat, so the combat camera sees it edge-on. Tilt it with `pitch` and `bank`.
- **A thrust straight ahead.** The body hides it from the combat camera. Start it out by the sword hip.
- **Inked cartoon smoke.** Rejected; use soft mist.
- **Judging from the config.** Every new shape needs a look in game from the combat camera.
- **A shake hidden under the impact frames.** The finisher's 0.75 s shake was mostly spent while the frames held. It
  has to outlast them (1.3 s).

## Recording for approval
Record with the Studio MCP's `video_capture` in a playtest, cut frames with ffmpeg to check them, and send the user
the videos before they have to ask. To get there without playing well:
- Block, parry, stagger: from the server, `GuardResult:FireClient(player, character, enemyRoot, "block" | "parry" |
  "stun")`.
- Finisher: the enemy's health is server state, so setting `Humanoid.Health` does not open it. Set
  `lowHealthShare = 1` in `Config/Finisher` for the playtest only, then revert.

## Limits that are accepted
- The server does not say who hit, so two players hitting one target at once can get each other's hit direction.
- Hit effects and the freeze wait for the server's damage, so they are late on a slow connection.
