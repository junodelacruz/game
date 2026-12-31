"""Every frame of an attack or reaction from the game, side and front cameras, the floor moving as the character does.
blender -b x.blend --python render_frames.py -- <skill scripts> <out folder>"""
import bpy, math, os, sys
from mathutils import Vector
A = sys.argv[sys.argv.index("--") + 1:]; sys.path.insert(0, A[0]); sys.dont_write_bytecode = True
import render_common as rc, sword
sc = bpy.context.scene; OUT = os.path.abspath(A[1]); os.makedirs(OUT, exist_ok=True)
front, _ = rc.setup(); rc.solid_skin(); front.data.ortho_scale = 9.5; side = rc.side_camera(right=True); side.data.ortho_scale = 9.5; sword.attach("hand")
c = bpy.data.cameras.new("C"); c.sensor_fit = "VERTICAL"; c.angle_y = math.radians(70); g = bpy.data.objects.new("C", c); sc.collection.objects.link(g)
p = math.radians(12); look = Vector((0, -math.cos(p), -math.sin(p))); g.location = Vector((-1.75, 0, rc.FLOOR_Z + 4.5)) - look * 12; g.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()
off = next(n for n in bpy.data.materials["RenderFloor"].node_tree.nodes if n.type == "VECT_MATH")
for f in range(sc.frame_end + 1):
    sc.frame_set(f); off.inputs[1].default_value = (0, -(sc["advance"][f] if "advance" in sc else 0), .5)
    for n, cam, crop in (("game", g, .55), ("side", side, None), ("front", front, None)): rc.shot(cam, f"{OUT}/{n}_{f:03d}.png", 320, crop=crop)
