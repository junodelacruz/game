---
name: animation
description: Make, redo or retime a character animation for this Roblox game (idle, run, attack, guard, hit reaction, death, finisher and so on) live in the user's open Blender through the Blender MCP, from reference video to key poses, previews, export and wiring the ID into the game. Use for any character animation work, or to add a published animation ID.
---

# Animation, live in Blender

Animate in the Blender window the user has open, so they can watch, play and edit. This replaced the headless
`blender-animation` skill on 2027-01-01, after the finisher and deaths came out far better this way.

Two skills work together:
- `animate-roblox-characters` (third party, in `~/.claude/skills`, from github.com/dillydog580/animate-roblox-characters): how to
  animate. Load it first and follow its phases. If it is missing, ask the user before installing it.
- This one: our rig, sword, controls, checks, export and the user's taste. **Where they differ, this one wins.**

## Rules
- **Only the user's open Blender, through the MCP** (`execute_blender_code`; `result` must be a dict). Never start or quit
  Blender, run it headless, or use the `*_for_cli` tools. If the MCP does not answer, ask the user to open Blender and connect it.
- **One session animates at a time**: there is one Blender. No brute-force pose searches.
- Before opening a file, check that the open one has no unsaved work of the user's. Tell them when you are posing and when it is free.
- One approval of the plan and key poses, then work through to a preview. The user approves every finished clip in Blender.
- Ask before downloading, installing or uploading anything. Uploads go under the group A6 Atelier.
- Videos of people stay in `animations/reference/videos/`, which git ignores. Never commit them, or any render.

## Steps
1. **Read** [style-feedback.md](references/style-feedback.md) and [rig-and-export.md](references/rig-and-export.md).
2. **Reference.** Ask for a video of the user doing the motion, unless they say to go without. Sample it at 4 frames a second
   or more, and measure when the hips, feet and chest move. Ask whether it was acted at game speed: the finisher's were slower.
   Keep the order and the weight, and set the speed for the game.
3. **Plan** in a short table: beats with frames, where the weight is, which foot carries it. For a clip already in the game,
   start from its length, hit and marker times in `src/shared/Config`. Wait for approval, once.
4. **Scene.** Copy `assets/rig_working.blend` to `animations/<name>/<name>_v1.blend`, open it, and **in a separate call**
   (a file just opened has no window yet) run `setup.solo` or `setup.pair`.
5. **Key** in `assets/animation/<name>/<clip>.py`: rows of `(frame, {parts})`, read by `controls.clip`. Order: hips and chest,
   then feet, then arms, then the sword and head. [finisher/](../../../assets/animation/finisher) is the model to copy.
6. **Look** from the side, front and combat camera with `stageview.shoot`, key poses first and in-betweens after. Fix what is wrong before going on.
7. **Measure** with `checks.run` and `controls.reach`, and read every line. Fix or name each fault; never report a clip as clean when it is not.
8. **Show it**: save, set the frame range, leave the view on the clip, and say how to play it (Space). Add GIFs with the third-party
   skill's `build_animation_preview.py`. Wait for approval.
9. **Record** the approval and any new taste in style-feedback.md.
10. **Export** with `export_rbxmx.export`, which also verifies the file. Upload after a yes, then put the ID and the new times in the
    config, and update `docs/assets.md` and the system's doc. Run stylua, selene, `lune run tests/run` and `rojo build`.
11. **Studio test** before any merge (docs/WORKFLOW.md section 7).

## Scripts
Put `scripts/` and the clip's folder on `sys.path` in Blender. Reload modules after editing them.

| File | What |
| --- | --- |
| `controls.py` | IK controls for hands, feet, elbows, knees and the sword; `key`, `clip`, `reach`, `drag_sword` |
| `setup.py` | `solo` and `pair`: the scene from the plain rig file; `IDLE`, the approved sword idle as a pose |
| `stage.py` | The sword in the fist, the second character, hands that ride the chest, the finisher's distances |
| `stageview.py` | The combat, side, quarter and front cameras; fast Workbench pictures |
| `checks.py` | Floor, sword in the body, arms in the torso, elbows, knees, sudden turns, sliding feet, on every frame |
| `export_rbxmx.py` | The KeyframeSequence, checked on Studio's joints |
| `to_rbxm.luau` | The binary file the upload needs: `lune run to_rbxm.luau <in.rbxmx> <out.rbxm>` |
| `sword.py`, `render_common.py` | Where the sword sits in Studio; floor, lights and skin |

`checks.py` prints measurements, not verdicts. A strike turns the arm fast and a falling body drags its toes: judge those by eye.
A knee up to 4° past straight is the rig's rest pose.
