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

- **At most 4 Blender processes at once**, counting every script and subagent. No brute-force pose searches that spawn dozens: it drains the user's computer.

## Steps
1. **Read** [references/style-feedback.md](references/style-feedback.md) and [references/rig-and-export.md](references/rig-and-export.md).
2. **Ask** for anything missing: the StarterCharacter's `WalkSpeed` and `HipHeight` (for movement), the `Animate` code if it may have changed, and a reference video if the style is unclear.
3. **Plan** the length, timing and main poses in a short table. Wait for approval.
4. **Pose.** Key only the main poses, then show them as [stills](#comparing) from the front, side, back and game views. Wait for approval before building motion.
5. **Build.** Copy the closest script to the work folder as `make_<name>_v1.py`: `make_run.py` for movement, `make_idle.py` for anything standing. Edit the tuning values at the top; change the motion code only if values are not enough. Then, in Git Bash:
   ```sh
   sh <skill>/scripts/build.sh animations/make_run_v6.py animations/run_v6.blend
   ```
   It builds, checks and renders in parallel, and exits non-zero if anything fails, including the [style checks](#style-checks). Output goes to `renders/` next to the `.blend`: a contact sheet, a GIF at in-game speed and a slow GIF.
   When a choice is uncertain (slide length, lean, speed), build 3 or 4 variants that differ only in that value, show them [side by side](#comparing) and let the user pick.
6. **Look** at the contact sheet yourself and fix every style failure, and anything else that breaks style-feedback.md, before showing it. Then report the check results, what changed and which values control it. Wait for approval, or make the next version.
7. **Record**, after every approval, a row in the [record table](references/style-feedback.md#record): the review rounds and what changed from the first version shown to the approved one. A round is one time you showed something and got a verdict, key poses included. Also add to the rest of style-feedback.md whatever should apply to later animations.
8. **Export** the approved version, then verify it. Both must exit 0, with differences near 0:
   ```sh
   "$BLENDER" --background --factory-startup run_v6.blend --python-exit-code 1 --python <skill>/scripts/export_fbx.py
   "$BLENDER" --background --factory-startup run_v6.blend --python-exit-code 1 --python <skill>/scripts/verify_fbx.py
   ```
9. **Hand over** the Studio import steps from rig-and-export.md. Wait for the asset ID.
10. **Wire it up** on a new branch from an up-to-date `main`: add the ID to `src/shared/Config/Animation.luau`. `CustomAnimations` handles every folder listed in `slots`, so do not add a second script for those. Update the tests, `docs/systems/character.md` and `docs/assets.md`. Run stylua, selene, `lune run tests/run` and `rojo build`, then give the user the Studio test steps.

## From a reference video
For any motion that has a body in it the user can film (finisher, death, emote, hit reaction), **ask for a video before the first draft**. Motion invented from a description is what costs rounds: a hand-invented stagger "looks like hes dancing".

First, for either way below:
- Watch every part of it at 4 frames a second or more (`ffmpeg -i in.mp4 -vf "fps=4,scale=320:-1,tile=5x5" sheet_%02d.png`). If it is footage from a commercial game, stop and tell the user.
- Write the beats with their times (wind-up, strike, hold, pull, fall) and the facing. Agree them in the plan.
- Videos of people stay in `animations/reference/videos/`, which git ignores. Never commit them.

**Reference-first, by hand.** Key the reference's main poses on the beats, then build as above. Change what the game needs (speed of the strike, a readable silhouette from the combat camera) and keep the rest. For a pose that will not pass, change one value at a time, or score a few variants inside one Blender process.

**Converter** (Studio's `generate_animation_from_video`):
1. Make a copy with **one person in frame** (`-vf crop=...`) and only the beats wanted (`-ss`/`-t`). It uploads the video to Roblox, so ask the user first.
2. The file's folder must be an approved upload directory (Assistant Settings > MCP Permissions). Only the user changes that; do not move the file somewhere approved instead. If it does not register, the user converts it in Studio's Animation Editor (from video) and saves it to the rig without publishing. The extra joints it writes (spine, chest, collarbones, toes) do nothing on our rig.
3. It returns a `KeyframeSequence`. If the result names a published asset, tell the user. Run `scripts/dump_keyframes.luau` on it with `execute_luau` and save the JSON it returns.
4. Import it, then check it and fix it like any other clip:
   ```sh
   "$BLENDER" --background --factory-startup <skill>/assets/rig_working.blend --python-exit-code 1 --python <skill>/scripts/import_keyframes.py -- clip.json clip_v1.blend --ground --floor --face --clear-arms --sword --smooth 1 --drift 0.6 --intent "0-150:reacts;150-245:falls"
   ```
   It sometimes mistakes front for back for a second or so (`body flip`): repair that stretch with `--steady A-B` and compare with the video there. A part of the motion it lost (a kneel) can come from another take that caught it: `--splice other.json C-D A-B`. It knows nothing of the sword: set the sword arm and `sword_turn` from the video. Clean up in a make script that opens the imported file, so each fix can be repeated.

Show a video result as reference and render side by side, on the same beats. The checks apply to it in full. Neither way is finished until it has been seen in Studio: [try a draft without uploading](references/rig-and-export.md#trying-a-draft-in-studio).

## Comparing
A GIF is only made of animations that passed `check_style.py`; stills and `.png` sheets are always made, to find faults with. A script of your own that makes GIFs must call `gate.require(blend, ...)` first. Do not work around a refusal: fix the animation, or show the user the failing frame as a still and ask. In a `compare_sheet.py` GIF, name the row of the animation already in the game with `--approved <label>`.
`stills.py` renders chosen frames of a `.blend`, and `compare_sheet.py` puts folders of frames in one image, a row for each label and view:
```sh
"$BLENDER" --background --factory-startup poses_v1.blend --python-exit-code 1 --python <skill>/scripts/stills.py -- renders/poses_v1 0,6,13
python <skill>/scripts/compare_sheet.py renders/poses_v1.png --views front,side,back,game "v1=renders/poses_v1"
python <skill>/scripts/compare_sheet.py renders/lean.png --views side "A 10°=renders/frames_run_v1a" "B 16°=renders/frames_run_v1b" "C 22°=renders/frames_run_v1c"
```
The last form uses the frames `build.sh` already rendered. Name the output `.gif` to play variants side by side, for speed and timing (`--fps` is 30 times the playback speed, so 46.875 for a run). For a clip that moves only some bones, run `layer_clip.py` first; its frames are 6 later than the clip's. After changing these scripts, run `test_compare_sheet.py` and `test_gate.py`.

## Style checks
`check_style.py` measures every half frame and fails the build. Each failure names the check, frame, body parts and value:

```
FAIL gap: frame 13.5, LeftUpperArm/UpperTorso, 0.512 studs (limit 0.05, over it in 61 samples)
```

Slight body clipping prints `WARN` and blocks nothing; heavy clipping, and an arm turning while inside the body, `FAIL`. It covers arm flips (`arm whip`, `arm wander`, `arm through body`), an elbow bent the wrong way, declared poses, hand rotation, sideways hip shift and tilt, head nod and bob, gaps at the joints, clipping and the drawn sword. The limits are in `style.py`, set from the approved animations; how each is meant is in style-feedback.md. **Do not raise a limit or change an approved animation to get a pass.** Show the user the frame and ask.

**Declare what each version is meant to show.** In the make script, set `sc["intent"]` to `"frame:name"` pairs joined by `;`: `overhead` (each holding hand above the head and over it, the blade above it from the combat camera) and `sword seen` (at least half the blade not behind the body from the combat camera), and over a range, `13-20:cut down` (the blade drops without drifting sideways) and `1-20:edge leads` (the sharp, convex side of the blade goes first). Declare `edge leads` over every swing that cuts, not a thrust. `check_style.py -- "6-11:edge leads"` asks it of a clip that does not declare it. Add a measure to `INTENTS` in `check_style.py`, with a test, when a plan names a pose these do not cover. Declare `"20-90:falls"` on a death or knockdown, from where the body starts to drop to the last frame: the hips and head may not come back up, and over those frames hip shift, hip tilt, head nod and head bob are not asked. Declare `"0-150:reacts"` on a hit reaction or stagger before it: the same stance checks are not asked, since they are for idles, runs and attacks.

**Before showing anything**, run the checks again on the exact files being shown, after any merge from `main` too, and fix every `FAIL`. "The same as the approved version" is not a reason to show a failure. Check a fix against the user's words, not only the checks: a pose changed to pass `sword seen` once broke "pull rapidly straight". The checks print only the worst frame for each part, so rerun after each fix.

Look at the front and side views as well as the combat camera. Passing does not replace looking at the renders:
- A gap is only found when the two parts of a joint are apart. A wedge that opens while they still touch elsewhere passes.
- Knees, elbows and ankles overlap by design, so they have no clipping check.

`check_loop.py` and `check_idle.py` still print measurements (feet, seam, lag) without failing the build. After changing the style checks, run `test_style.py`, `test_check_style.py` and `test_import.py`.

## Holding the sword
For an animation played with the sword drawn, add `sc["sword"] = True` in the make script's `main()`, before it saves. Then:
- Renders show the sword in the right hand, placed as `SwordService` places it in game. The side view is from the character's right, so the body does not hide it.
- `build.sh` also runs `check_sword.py`, which reports every frame where the sword cuts the body, head, legs or left arm, or goes below the floor. On the right forearm only the blade counts: the crossguard already sits just inside it at rest.
- An attack can turn the sword in the fist, because the hand never rotates: set `sc["sword_turn"]`, 4 numbers for each frame (see `turn_in_hand` in `sword.py`). `export_rbxmx.py` writes it as a pose named `StarterSword` under `RightHand`, which moves the sword's own joint in game. An FBX export leaves it out.
- With both hands on the handle, set `sc["two_hands"] = True`, so the left hand may touch the sword.
- The sword is added only while rendering and checking. It is never saved into a `.blend` or an FBX.

`render_rest.py` makes stills of the rest pose with the sword, to compare with Studio. After changing the sword scripts, run `test_sword.py`. The run command is at the top of each.

## Clips that move only some bones
For a draw, a sheathe or anything else played over the idle or run. `make_sword_swap.py` is the draw and sheathe: poses in one table, timing in another. A new carry style is a new set of poses.
- The make script sets `sc["clip_bones"]`, plus `sc["sword_swap"]` (frame) and `sc["sword_from"]` (`back` or `hand`) if the sword changes place.
- Build with `build_clip.sh` instead of `build.sh`. It checks the clip alone, then over the idles and over the runs at four points of the stride, using `layer_clip.py`. Lines marked `BODY` come from fading between the two body animations and do not fail the build. Neither do lines marked `ACCEPTED`: over a run, the sword crossing the head, hips or left leg within 3 frames of the swap (issue #58).
- Hold the grip pose for about 3 frames around the swap: the server moves the sword, so it can land a little late.
- Export with `export_rbxmx.py`. It writes a ready-to-publish animation from Studio's joint positions, so the Animation Editor is not needed. Then run `verify_rbxmx.py` on it, which must exit 0. Both also work for a full-body animation that does not loop, such as an attack. Add named moments for effects and code after the file name, as `7=SlashStart`. `export_fbx.py` also works, but the rig file's shoulder is higher than Studio's, so a pose that must line up exactly will be off.
- The FBX export keys only the clip's bones, and `verify_fbx.py` fails if any other bone has keys, which would freeze the legs in game.

## Setup
Blender 5.3 (set `BLENDER` if it is not in the default place), and Python with Pillow. `import_rig.py` is only for a new character model.
