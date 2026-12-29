---
name: blender-animation
description: Make or revise a character animation for this Roblox game (idle, run, attack, emote and so on) with headless Blender, from timing plan to FBX export and wiring the published ID into the game. Use when asked to create, change, retime, render or export a character animation, or to add a published animation ID.
---

# Blender animation

Scripts build each animation from tuning values, check it, render it and export it. The user approves each stage and does all publishing.

## Rules
- Stop for approval after the plan, after the key poses, after every version and before export.
- No gaps between body parts. Slight clipping between body parts is fine; the sword and other objects should not clip (see style-feedback.md).
- Never publish or upload. The user does it in Studio, under the group A6 Atelier.
- Headless Blender only, no Blender MCP. Never rename bones or change the rig file.
- Never overwrite a version: save v2, v3 and so on. Work in `animations/` in the repo root, which git ignores.
- Commit and push only when asked.

## Steps
1. **Read** [references/style-feedback.md](references/style-feedback.md) and [references/rig-and-export.md](references/rig-and-export.md).
2. **Ask** for anything missing: the StarterCharacter's `WalkSpeed` and `HipHeight` (for movement), the `Animate` code if it may have changed, and a reference video if the style is unclear.
3. **Plan** the length, timing and main poses in a short table. Wait for approval.
4. **Pose.** Show the main poses as stills from the game and side views. Wait for approval before building motion.
5. **Build.** Copy the closest script to the work folder as `make_<name>_v1.py`: `make_run.py` for movement, `make_idle.py` for anything standing. Edit the tuning values at the top; change the motion code only if values are not enough. Then, in Git Bash:
   ```sh
   sh <skill>/scripts/build.sh animations/make_run_v6.py animations/run_v6.blend
   ```
   It builds, checks and renders in parallel. Output goes to `renders/` next to the `.blend`: a contact sheet, a GIF at in-game speed and a slow GIF.
   When a choice is uncertain (slide length, lean, speed), build 3 or 4 variants that differ only in that value, show them side by side and let the user pick.
6. **Look** at the contact sheet yourself and fix anything that breaks style-feedback.md before showing it. Then report the check results, what changed and which values control it. Wait for approval, or make the next version.
7. **Record** what changed between the first and the approved version in style-feedback.md, when it should apply to later animations.
8. **Export** the approved version, then verify it. Both must exit 0, with differences near 0:
   ```sh
   "$BLENDER" --background --factory-startup run_v6.blend --python-exit-code 1 --python <skill>/scripts/export_fbx.py
   "$BLENDER" --background --factory-startup run_v6.blend --python-exit-code 1 --python <skill>/scripts/verify_fbx.py
   ```
9. **Hand over** the Studio import steps from rig-and-export.md. Wait for the asset ID.
10. **Wire it up** on a new branch from an up-to-date `main`: add the ID to `src/shared/Config/Animation.luau`. `CustomAnimations` handles every folder listed in `slots`, so do not add a second script for those. Update the tests, `docs/systems/character.md` and `docs/assets.md`. Run stylua, selene, `lune run tests/run` and `rojo build`, then give the user the Studio test steps.

## Holding the sword
For an animation played with the sword drawn, add `sc["sword"] = True` in the make script's `main()`, before it saves. Then:
- Renders show the sword in the right hand, placed as `SwordService` places it in game. The side view is from the character's right, so the body does not hide it.
- `build.sh` also runs `check_sword.py`, which reports every frame where the sword cuts the body, head, legs or left arm, or goes below the floor. On the right forearm only the blade counts: the crossguard already sits just inside it at rest.
- The sword is added only while rendering and checking. It is never saved into a `.blend` or an FBX.

`render_rest.py` makes stills of the rest pose with the sword, to compare with Studio. After changing the sword scripts, run `test_sword.py`. The run command is at the top of each.

## Setup
Blender 5.3 (set `BLENDER` if it is not in the default place), and Python with Pillow. `import_rig.py` is only for a new character model.
