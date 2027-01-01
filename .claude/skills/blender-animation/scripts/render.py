"""Render the loop from front, side and game camera into renders/frames_<name>/ next to the .blend.
A run gets a floor scrolling at its own speed (sliding feet show up); anything else gets a still floor.
Run: blender --background --factory-startup run_v6.blend --python render.py [-- front|side|game]
Name one view to render only that, so the three can run side by side. No name = all."""
import bpy, json, os, sys
H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); sys.dont_write_bytecode = True
import gate, render_common as rc
sc = bpy.context.scene
V = os.path.splitext(os.path.basename(bpy.data.filepath))[0]
R = os.path.join(os.path.dirname(bpy.data.filepath), "renders", f"frames_{V}"); os.makedirs(R, exist_ok=True)
gate.mark(R, bpy.data.filepath)
front, game = rc.setup(); rc.solid_skin()
held = bool(sc.get("sword"))
side = rc.side_camera(right=held)
if held:
    import sword
    swords = {p: sword.attach(p) for p in (("hand", "back") if "sword_swap" in sc else ("hand",))}
    front.data.ortho_scale, side.data.ortho_scale = 10.5, 10                   # room for the blade
N = sc.frame_end; run = "run_cycle" in sc
step = 1 if N <= 60 else 2                                                      # long, slow loops: every 2nd frame is enough
nt = bpy.data.materials["RenderFloor"].node_tree
chk = next(n for n in nt.nodes if n.type == "TEX_CHECKER"); off = next(n for n in nt.nodes if n.type == "VECT_MATH")
if run:
    cycle_studs = sc["run_ground_speed"] * N / sc.render.fps
    chk.inputs["Scale"].default_value = 8 / cycle_studs                         # whole pattern per cycle: no jump at the seam
chk.inputs["Color2"].default_value = (.36, .46, .36, 1)
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if not args or "front" in args:                                                 # for contact_sheet.py
    with open(os.path.join(R, "meta.json"), "w") as f:
        json.dump({"frames": N, "step": step, "fps": sc.render.fps, "contact": int(sc["run_contact"]) if run else None,
                   "speed": sc.get("walk_speed", 20), "backward": run and sc["run_ground_speed"] < 0}, f)
for f in range(0, N, step):
    sc.frame_set(f)
    if held:
        for p, o in swords.items(): o.hide_render = p != sword.place_at(sc, f)
    if run:                                                                     # sideways for a strafe
        moved = -cycle_studs * f / N; way = sc.get("run_ground_side", 0)
        off.inputs[1].default_value = (moved * way, 0, .5) if way else (0, moved, .5)
    for name, cam, crop in (("front", front, None), ("side", side, None), ("game", game, .26 if held else .17)):
        if args and name not in args: continue
        rc.shot(cam, os.path.join(R, f"{name}_{f:03d}.png"), 400, crop=crop)
