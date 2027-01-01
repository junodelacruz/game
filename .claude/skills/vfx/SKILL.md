---
name: vfx
description: Make or revise a visual effect for this Roblox game (slash, hit, dust, glint, burst, trail, camera shake and so on), from watching the reference frame by frame to a layered plan, code, an in-game check from the combat camera and approval. Use when asked to create, change, retime or tune an effect or the camera shake.
---

# VFX

Effects are drawn in code (`Beam`s, `ParticleEmitter`s, `PointLight`s) and tuned in `src/shared/Config`. The user
approves each one. The finished examples are the attack effects of issue #84: `src/client/Vfx/` and
`docs/systems/attack-vfx.md`.

## Rules
- **One effect at a time.** Do not start the next until this one is approved.
- Each client plays effects itself, from animation markers and replicated values. Do not add remotes for looks.
- No uploaded textures for hard shapes: draw them in code. Uploads cannot be deleted.
- Never copy, trace, upload or commit anything from the reference or another game.
- Leave approved effects alone unless asked.
- Commit and push only when asked, on a new branch from an up-to-date `main`.

## Layers
Plan and check every effect against all of these, so that it reads as one impact and not as a single flat shape.

| Layer | Job | In #84 |
| --- | --- | --- |
| Core | The brightest peak, gone first | Glowing band, star |
| Form | The main shape | White crescent, spear, spikes, broken rings |
| Dark backdrop | A soft black layer behind anything that glows, so white reads on any background | Wider, mostly transparent black copy |
| Motion | It travels or stretches in a clear direction | Sweep, push of the hit, dust kicked back |
| Contact | It reacts to what it touches | Scratch or ring on the ground, dust in the ground's color |
| Debris | Small details | Slivers, sparks, specks |
| Tail | It **tears apart** as it fades: shrinks, breaks, wears away. Never only transparency | Strands split at tears |
| Light | It lights its surroundings | Short, weak `PointLight` |

- A layer may be left out for a reason, such as dust having no light of its own. Say so in the plan.
- **Smoke and dust are the exception:** soft, realistic mist that thins out, with no outline and no cel shading.
  Inked cartoon puffs were rejected, although issue #84 first asked for flat, hard shapes.

## Camera shake and screen warp
What the user asked for (issue #195); the strengths in Config await their approval.
- **No flat overlay lines.** The red diagonal cut across the finisher's impact frames was rejected and removed.
- **The camera's angle and mode never change.** Add shake and warp to the picture only.
- Only your own camera. Your swing hitting: a light shake, at the same moment as the hit freeze, first push the way
  the weapon goes. A new shake replaces the last.
- Blows that matter also warp the picture, each stronger than the one before: block (small shake), parry (more shake,
  with warp), stagger, whether you get it or give it, and the finisher (heavy shake and warp).
- Roblox has no custom shaders: fake warp with a field of view kick and wobble, blur and color correction. No
  brightness changes, so nothing flashes.
- It starts and ends at zero, and changes the picture only: aiming and moving do not shake.
- With reduced motion on the device: no shake, field of view change or blur.
- Values are in `Config/CameraShake` and `Config/ScreenPunch`; the math is the pure `ShakeLogic` and `ScreenPunchShape`.
  `Camera/ScreenPunch.play(name)` shows both. See `docs/systems/guard.md`.

## Steps
1. **Read** [references/techniques.md](references/techniques.md), `docs/art-style.md` and
   `docs/systems/attack-vfx.md`.
2. **Ask** for anything missing: what triggers the effect, who sees it, its size, and a reference.
3. **Watch the reference frame by frame.** The attack reference is `animations/reference/vfx_reference.mp4`, which
   git ignores and which is only in the main checkout. Extract frames into a folder outside the repo and look at them
   in order:
   ```sh
   ffmpeg -i <video> -vf fps=30 <folder>/%04d.png
   ```
   Note what appears on which frame, how long it lasts and how it disappears.
4. **Plan** in a short table: each layer, its shape, its timing in frames (30 per second) and what triggers it.
   **Stop** for approval.
5. **Build.** Reuse what `src/client/Vfx/` has before writing new code. Put values in `src/shared/Config`, and the
   shape over time in a pure module with tests. Run stylua, selene, `lune run tests/run` and `rojo build`.
6. **Check in game from the combat camera**, not from the editor camera. Watch it in motion, on every attack or case
   it is used for, against light and dark backgrounds. Check the console and that no effect parts are left behind.
7. **Show** it, and say what is still a judgment call. **Stop** for approval. Repeat steps 5 to 7 for each change.
8. **Record** the layers and how to tune them in `docs/systems/`, a decision in `docs/decisions.md` if the style
   changed, and what the review taught in [references/techniques.md](references/techniques.md).

## Sound
An effect with a sound follows `docs/sound-style.md`: realistic, layered from CC0 recordings, never synthesized.
The user approves it by ear **before** it is uploaded.
