"""Stills of the rest pose holding the sword, to compare with Studio. Saves no .blend.
Run: blender --background --factory-startup rig_working.blend --python render_rest.py -- <output folder>"""
import bpy, os, sys
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import render_common as rc
import sword

OUT = os.path.abspath(sys.argv[sys.argv.index("--") + 1]); os.makedirs(OUT, exist_ok=True)
for o in bpy.data.objects:
    if o.animation_data: o.animation_data_clear()
for pb in bpy.data.objects["Armature"].pose.bones: pb.matrix_basis = Matrix()
front, game = rc.setup(); rc.solid_skin(); sword.attach()
for name, cam, crop in (("front", front, None), ("side", rc.side_camera(right=True), None), ("game", game, .17)):
    rc.shot(cam, os.path.join(OUT, f"sword_rest_{name}.png"), 700, crop=crop)
