# Rig, Animate and export

## Rig (`assets/rig_working.blend`)
- Standard R15 names. 1 unit = 1 stud. In Blender the character faces -Y and its left is +X.
- The make scripts work in armature space: +X = left, +Y = up, +Z = forward.
- Hip to ankle is 1.8 studs. Legs are straight at rest, so hips must drop a little for the knees to bend.
- Shoulder pivots sit at the inner top of each arm, so an arm swung inward cuts into the torso.
- Animate body bones only, never the facial bones.
- Renders need `render_common.solid_skin()`, or the head is invisible.
- `render_common.py` copies its game camera from `src/shared/Config/Camera.luau`. Compare them before rendering.

- **The rig file is not identical to `StarterCharacter`.** In Studio the shoulder pivot is 0.19 studs lower and `BodyBackAttachment` 0.46 studs lower; the parts themselves match. Read positions from Studio, not from the rig file, when something must line up exactly.

## Sword
- `sword.py` holds copies of `RightGripAttachment`, `GripAttachment` and the mesh's size and origin from Studio. If the sword model or an attachment moves, update them and `docs/systems/sword.md` together.
- At rest the blade points straight forward with the cutting edge down.

## How `Animate` plays movement
- Playback speed is `speed / 16 * 1.25 / height scale`, where height scale is `HipHeight / 2`. At the game's `WalkSpeed` 20 and `HipHeight` 2 the clip plays 1.5625x faster than authored. Previews use this speed (`WALK_SPEED` in `contact_sheet.py`).
- So planted feet must move at **12.8 studs/s in the clip**, whatever `WalkSpeed` is: playback scales with it. This is `GROUND_SPEED` in `make_run.py`.
- Below 12.8 studs/s, walk and run blend at 1x and feet slide. That is only noticeable while starting and stopping, unless `WalkSpeed` itself is below 12.8.
- The walk and run slots both hold the run, because the game has no walking.
- `Animate` forces its own tracks to Core priority. Publish movement as Movement and idles as Idle anyway.

## Export (already set in `export_fbx.py`)
Apply Scalings = FBX Unit Scale, no leaf bones, bake animation on, NLA Strips / All Actions / Force Start-End off, simplify 0. Facial bones and helper meshes are left out of the export copy. The `.blend` is not changed.

## Studio steps for the user
1. Open the Animation Editor on the `StarterCharacter` rig, then **⋯ > Import > From FBX Animation**.
2. Turn **Looping** on (for loops), rename the last keyframe `End`, and set the priority.
3. Publish under the group **A6 Atelier**, never a personal account, and send the asset ID.

**Uploading through Open Cloud:** `export_rbxmx.py` exports a clip with `scene["run_cycle"]` as looping at Movement priority, and anything else as playing once at Action. The upload accepts only the binary format, so convert the `.rbxmx` to `.rbxm` first (Lune's `roblox` library can: `deserializeModel`, then `serializeModel`).

**Sideways and backward clips:** set `scene["walk_speed"]` to the speed in the game, `run_ground_side` for a strafe, and a negative `run_ground_speed` for a backpedal, so the previews and the foot-slide check match. Start every clip with the left foot planted, because the game blends them.

**A version without the legs** of a full-body clip, to layer over a run: `python strip_legs.py <name>.rbxmx <name>_upper.rbxmx`. The hips' turn moves into the waist and their drop is lost.

For the draw, sheathe and attacks, use `export_rbxmx.py` instead of the FBX: it writes the animation with looping off, priority Action and keys for the clip's own bones only, from Studio's joint positions. If you do import a draw or sheathe FBX: **Looping off**, priority **Action**. After importing, only the right arm may have keyframes. If other parts are listed, delete their tracks before publishing.

The run looks slower in the editor than in the GIF, because only the game speeds it up.

**Set IDs from code only.** Editing them in `Animate` or in Avatar Settings > Custom Clips did not work. Keep Animation Packs on Standard R15 and Clips on Player Choice.

## Trying a draft in Studio
No upload is needed. Put the exported `.rbxmx` in a temporary folder under the main folder's `src/shared` (Rojo syncs it as a `KeyframeSequence`) and set the config id to `KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)`. Record it with video capture, then remove the folder and restore the main folder (docs/WORKFLOW.md section 7). For a death: Roblox switches the avatar's joints off at death and respawns after about 3 s, which cuts a longer clip off.

## Studio test
Run `rojo serve`, connect, press Play, and paste this in the Command Bar (client view). For movement, right-click far away straight after:
```lua
task.delay(2, function() for _, t in game.Players.LocalPlayer.Character.Humanoid.Animator:GetPlayingAnimationTracks() do print(t.Animation.AnimationId, "weight", t.WeightCurrent, "speed", t.Speed) end end)
```
A load error in Output usually means the wrong owner published the animation.
