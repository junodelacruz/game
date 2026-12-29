"""Export an approved animation for Roblox Studio. The .blend is never saved, so edits here are export-only.
Run: blender --background --factory-startup run_v6.blend --python export_fbx.py
Writes run_v6_roblox.fbx next to the .blend.
Settings follow create.roblox.com/docs/avatar/emotes/export"""
import bpy, os
OUT = os.path.splitext(bpy.data.filepath)[0] + "_roblox.fbx"
if os.path.exists(OUT): raise SystemExit(f"{OUT} exists: not overwriting")
sc = bpy.context.scene; arm = bpy.data.objects["Armature"]
KEEP = {"Root", "HumanoidRootNode", "LowerTorso", "UpperTorso", "Head"} | {s + p for s in ("Left", "Right")
        for p in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")}

# The sword is for renders and checks only (sword.py). One saved into the file means something went wrong.
if any(o.name.startswith("Sword") for o in bpy.data.objects): raise SystemExit("the .blend holds a sword: not exporting")

# Export copy only: attach the whole head to Head, then leave out the facial bones and helper meshes.
for o in list(bpy.data.objects):
    if o.type == "MESH" and not o.name.endswith("_Geo"): bpy.data.objects.remove(o)
head = bpy.data.objects["Head_Geo"]; head.vertex_groups.clear()
head.vertex_groups.new(name="Head").add(range(len(head.data.vertices)), 1.0, "REPLACE")
bpy.context.view_layer.objects.active = arm; arm.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for b in [b for b in arm.data.edit_bones if b.name not in KEEP]: arm.data.edit_bones.remove(b)
bpy.ops.object.mode_set(mode="OBJECT")
assert {b.name for b in arm.data.bones} == KEEP
sc.frame_set(0)
# A clip that moves only some bones (a draw) must have no keys for the rest, or it would freeze them in game
if "clip_bones" in sc: print("CLIP moves only", list(sc["clip_bones"]))

bpy.ops.export_scene.fbx(
    filepath=OUT, check_existing=False, object_types={"ARMATURE", "MESH"},
    global_scale=1.0, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
    axis_forward="-Z", axis_up="Y",              # same axes as the source FBX
    use_custom_props=True, path_mode="COPY", embed_textures=True,
    add_leaf_bones=False, primary_bone_axis="Y", secondary_bone_axis="X",
    bake_anim=True, bake_anim_use_all_bones="clip_bones" not in sc, bake_anim_use_nla_strips=False,
    bake_anim_use_all_actions=False, bake_anim_force_startend_keying=False,
    bake_anim_step=1.0, bake_anim_simplify_factor=1e-4 if "clip_bones" in sc else 0.0)   # 0 would also keep the keys of still bones
