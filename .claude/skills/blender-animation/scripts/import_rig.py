"""Import the FBX into an empty scene, save rig_working.blend, print rig facts.
Run: blender --background --factory-startup --python import_rig.py -- <character.fbx> <new_rig.blend>
Only needed when the character model changes; assets/rig_working.blend is the current rig."""
import bpy, os, sys
from mathutils import Vector
FBX, OUT = (os.path.abspath(p) for p in sys.argv[sys.argv.index("--") + 1:][:2])
if os.path.exists(OUT): raise SystemExit(f"{OUT} exists: not overwriting")

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 30
if hasattr(bpy.ops.import_scene, "fbx"):
    bpy.ops.import_scene.fbx(filepath=FBX)
else:
    bpy.ops.wm.fbx_import(filepath=FBX)
bpy.context.view_layer.update()

f = lambda v: tuple(round(x, 4) for x in v)
print("UNITS", bpy.context.scene.unit_settings.system, bpy.context.scene.unit_settings.scale_length)
for o in bpy.data.objects:
    print("OBJ", o.name, o.type, "parent=", o.parent and o.parent.name, o.parent_type, o.parent_bone,
          "loc", f(o.location), "rot", f(o.matrix_world.to_euler()), "wscale", f(o.matrix_world.to_scale()))
    if o.type == "MESH":
        c = [o.matrix_world @ Vector(b) for b in o.bound_box]
        print("   bbox", f([min(v[i] for v in c) for i in range(3)]), f([max(v[i] for v in c) for i in range(3)]),
              "verts", len(o.data.vertices), "vgroups", [g.name for g in o.vertex_groups],
              "mats", [m and m.name for m in o.data.materials], "mods", [m.type for m in o.modifiers])
    if o.type == "ARMATURE":
        for b in o.data.bones:
            M = o.matrix_world
            print("   BONE", b.name, "<-", b.parent and b.parent.name, "head", f(M @ b.head_local), "tail", f(M @ b.tail_local),
                  "X", f((M.to_3x3() @ b.x_axis).normalized()), "Z", f((M.to_3x3() @ b.z_axis).normalized()), "deform", b.use_deform)
print("ACTIONS", [(a.name, f(a.frame_range)) for a in bpy.data.actions])
print("IMAGES", [(i.name, i.filepath, i.packed_file is not None, tuple(i.size)) for i in bpy.data.images])
bpy.ops.wm.save_as_mainfile(filepath=OUT)
