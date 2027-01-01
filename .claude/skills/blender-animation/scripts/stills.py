"""Stills of chosen frames from front, side, back and game camera, for approving key poses. Saves no .blend.
Run: blender --background --factory-startup poses_v1.blend --python stills.py -- <output folder> 0,6,13
Then lay them out with compare_sheet.py. For a clip that moves only some bones, layer it first with layer_clip.py
(its frames are 6 later than the clip's)."""
import bpy, os, sys
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import gate, render_common as rc

args = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(args[0]); os.makedirs(OUT, exist_ok=True)
gate.mark(OUT, bpy.data.filepath)
sc = bpy.context.scene
front, game = rc.setup(); rc.solid_skin()
held = bool(sc.get("sword"))
side = rc.side_camera(right=held)
back = front.copy(); sc.collection.objects.link(back)       # the front camera, moved behind the character
back.location = Vector((0, 40, .55)); rc._look(back, Vector((0, 0, .55)))
swords = {}
if held:
    import sword
    swords = {p: sword.attach(p) for p in (("hand", "back") if "sword_swap" in sc else ("hand",))}
    front.data.ortho_scale, side.data.ortho_scale = 10.5, 10                   # room for the blade; back shares front's
for f in (int(x) for x in args[1].split(",")):
    sc.frame_set(f)
    for p, o in swords.items(): o.hide_render = p != sword.place_at(sc, f)
    for name, cam, crop in (("front", front, None), ("side", side, None), ("back", back, None), ("game", game, .26 if held else .17)):
        rc.shot(cam, os.path.join(OUT, f"{name}_{f:03d}.png"), 400, crop=crop)
