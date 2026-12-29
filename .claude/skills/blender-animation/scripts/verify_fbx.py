"""Re-import the exported FBX next to the approved animation and compare every bone on every frame. Saves nothing.
Run: blender --background --factory-startup run_v6.blend --python verify_fbx.py"""
import bpy, os, re
P = os.path.splitext(bpy.data.filepath)[0] + "_roblox.fbx"
sc = bpy.context.scene; src = bpy.data.objects["Armature"]
old, olda = set(bpy.data.objects), set(bpy.data.actions)
bpy.ops.import_scene.fbx(filepath=P, anim_offset=0.0)
sc.render.fps = 30; sc.render.fps_base = 1
new = [o for o in bpy.data.objects if o not in old]; dst = next(o for o in new if o.type == "ARMATURE")
acts = [a for a in bpy.data.actions if a not in olda]
print("ACTIONS", [(a.name, tuple(a.frame_range)) for a in acts], "scale", tuple(round(x, 5) for x in dst.matrix_world.to_scale()))
print("BONES", len(dst.data.bones), [b.name for b in dst.data.bones])
par = lambda a: {b.name: b.parent and b.parent.name for b in a.data.bones}
ps, pd = par(src), par(dst); print("NAMES/PARENTS match source:", all(ps[n] == p for n, p in pd.items()))
a = dst.animation_data.action
cs = list(a.fcurves) if hasattr(a, "fcurves") else [c for l in a.layers for s in l.strips for b in s.channelbags for c in b.fcurves]
k = {}
for c in cs:
    m = re.search(r'\["(.+?)"\]', c.data_path)
    if m: k.setdefault(m.group(1), set()).add(len(c.keyframe_points))
print("KEYS PER BONE", k)
if "clip_bones" in sc:
    extra = set(k) - set(sc["clip_bones"])
    if extra: raise SystemExit(f"the clip has keys for bones it must leave alone: {sorted(extra)}")
    print("ONLY THE CLIP'S BONES have keys")
rest = lambda o, n: o.matrix_world @ o.data.bones[n].matrix_local
worst = [0, 0, 0]
for n in pd: worst[0] = max(worst[0], (rest(src, n).translation - rest(dst, n).translation).length)
last = sc.frame_end
print("FRAMES compared", last + 1)
for f in range(last + 1):
    sc.frame_set(f); bpy.context.view_layer.update()
    for n in pd:
        A = src.matrix_world @ src.pose.bones[n].matrix; D = dst.matrix_world @ dst.pose.bones[n].matrix
        worst[1] = max(worst[1], (A.translation - D.translation).length)
        qa = (A @ rest(src, n).inverted()).to_quaternion(); qd = (D @ rest(dst, n).inverted()).to_quaternion()
        ang = qa.rotation_difference(qd).angle * 57.2958; worst[2] = max(worst[2], min(ang, 360 - ang))
print("MAX DIFFERENCE rest pos %.6f studs | animated pos %.6f studs | rotation %.4f deg" % tuple(worst))
zs = [(o.matrix_world @ v.co).z for o in new if o.type == "MESH" for v in o.data.vertices]
print("REST HEIGHT", round(max(zs) - min(zs), 3))
