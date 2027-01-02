# Rig, Animate and export

## Rig (`assets/rig_working.blend`)
- Standard R15 names. 1 unit = 1 stud. In Blender the character faces -Y and its left is +X.
- Poses are in armature space: +X = left, +Y = up, +Z = forward.
- Hip to ankle is 1.8 studs. Legs are straight at rest, so hips must drop a little for the knees to bend.
- Shoulder pivots sit at the inner top of each arm, so an arm swung inward cuts into the torso.
- Animate body bones only, never the facial bones.
- `render_common.solid_skin()` keeps the head visible.
- `stageview.py` copies the combat camera from `src/shared/Config/Camera.luau`. Compare them before rendering.

- **The rig file is not identical to `StarterCharacter`.** In Studio the shoulder pivot is 0.19 studs lower and `BodyBackAttachment` 0.46 studs lower; the parts themselves match. Read positions from Studio, not from the rig file, when something must line up exactly.

## Sword
- `sword.py` holds copies of `RightGripAttachment`, `GripAttachment` and the mesh's size and origin from Studio. If the sword model or an attachment moves, update them and `docs/systems/sword.md` together.
- At rest the blade points straight forward with the cutting edge down.

## How `Animate` plays movement
- Playback speed is `speed / 16 * 1.25 / height scale`, where height scale is `HipHeight / 2`. At the game's `WalkSpeed` 20 and `HipHeight` 2 the clip plays 1.5625x faster than authored. Play previews at this speed.
- So planted feet must move at **12.8 studs/s in the clip**, whatever `WalkSpeed` is: playback scales with it.
- Below 12.8 studs/s, walk and run blend at 1x and feet slide. That is only noticeable while starting and stopping, unless `WalkSpeed` itself is below 12.8.
- The walk and run slots both hold the run, because the game has no walking.
- `Animate` forces its own tracks to Core priority. Publish movement as Movement and idles as Idle anyway.

## Export
`export_rbxmx.export(character, path, last_frame, ...)` writes every frame from Studio's own joint positions and checks the file. Options:
- `loop=True, priority="Movement"` or `"Idle"` for runs and idles; the default plays once at Action.
- `parts=[...]` keys only those parts, for a clip played over another, such as a draw or a flinch without the legs.
- A whole-body clip whose legs must be able to wait: export it whole, then cut it in two with `export_rbxmx.split(path, body_out,
  legs_out)`. `parts` would put the hips' turn into the chest, and it would count twice.
- `markers=[(7, "SlashStart")]` for moments the code waits for. Read the clip's current markers in the code first.
- `travel=function` takes out the distance the game itself moves the root.

Give each export a new name; it does not overwrite. The sword's turn is a pose named `StarterSword` under `RightHand`. Convert with
`to_rbxm.luau`, upload through Studio's Open Cloud tool as an Animation under A6 Atelier, and read the asset ID from the operation.
The folder must be in Assistant Settings > MCP Permissions > Local file access, which only the user changes.

Clips blended by direction (run, strafes, backpedal) all start with the left foot planted.

**Set IDs from code only.** Editing them in `Animate` or in Avatar Settings > Custom Clips did not work. Keep Animation Packs on Standard R15 and Clips on Player Choice.

## Trying a clip in Studio without uploading
Put the `.rbxmx` in a temporary folder under the main folder's `src/shared`, and set the config ID to
`KeyframeSequenceProvider:RegisterKeyframeSequence(sequence)`. Remove it afterwards (docs/WORKFLOW.md section 7).

## Studio test
Run `rojo serve`, connect, press Play, and paste this in the Command Bar (client view). For movement, right-click far away straight after:
```lua
task.delay(2, function() for _, t in game.Players.LocalPlayer.Character.Humanoid.Animator:GetPlayingAnimationTracks() do print(t.Animation.AnimationId, "weight", t.WeightCurrent, "speed", t.Speed) end end)
```
A load error in Output usually means the wrong owner published the animation.
