"""Build the draw or the sheathe. The values below are draw v2 (issue #46) and sheathe v3 (#95): right arm only, not looping. The output's name picks the clip.
Run: blender --background --factory-startup rig_working.blend --python make_sword_swap.py -- <folder>/draw_v2.blend | sheathe_v2.blend [--force]

A pose is where the arm is, seen from the torso (x right, y up, z back):
  shoulder yaw, pitch, roll | elbow bend | forearm twist (degrees) | shoulder shift x, y, z (studs)
"grip" matches the sheathed sword exactly, so the sword does not jump: solve it again if an attachment moves."""
import bpy, math, os, sys
from mathutils import Matrix, Quaternion, Vector
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE); sys.dont_write_bytecode = True
import check_style

# ============================== TUNING VALUES ==============================
FPS = 30
POSES = {
    "side":  ((0, -3.2, 9.2), 14.5, 0, (0, 0, 0)),                                    # idle v3's arm
    "ready": ((0, 9.1, 16.0), 20.0, 0, (0, 0, 0)),                                    # sword idle v9's arm
    "reach": ((174.4522, 149.4133, -153.8312), 108.522, -10.0, (-0.05206, 0.01241, -0.02283)),
    "grip":  ((-63.6715, 151.3916, 67.8004), 115.1974, -30.0, (0.33563, -0.06814, -0.30633)),
    "pull":  ((133.1714, 38.2832, -141.522), 108.5523, -20.7964, (0.07766, -0.10312, -0.18535)),
    "over":  ((175.4276, 126.5099, -136.9215), 99.1062, -30.0, (-0.18682, 0.29747, 0.24861)),
}
# (frame, pose). The same pose twice is a hold: the server swaps the sword, so it can land a frame or so late.
CLIPS = {
    "draw":    {"from": "back", "swap": 7, "keys": [(0, "side"), (3.5, "reach"), (6, "grip"), (9, "grip"), (11, "pull"), (14, "over"), (18, "ready")]},
    "sheathe": {"from": "hand", "swap": 14, "keys": [(0, "ready"), (6, "over"), (10, "pull"), (13, "grip"), (16, "grip"), (20, "reach"), (25, "side")]},
}
SHOULDER_SINK = 0.02     # studs: wherever the turning shoulder would leave the torso, it is moved back in by this much
# ===========================================================================
BONES = ["RightUpperArm", "RightLowerArm", "RightHand"]
ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(ARGS[0]); NAME = os.path.splitext(os.path.basename(OUT))[0]
CLIP = CLIPS[NAME.split("_")[0]]


def turn(axis, degrees): return Quaternion(axis, math.radians(degrees))

def flip(q): return Quaternion((q.w, -q.x, q.y, -q.z))      # torso axes to the rig's (x left, y up, z forward)

def values(name):
    """A pose as numbers that can be blended: shoulder quaternion, elbow, twist, shift."""
    (yaw, pitch, roll), elbow, twist, shift = POSES[name]
    if name in ("side", "ready"):  q = turn((0, 0, 1), roll) @ turn((0, 1, 0), yaw) @ turn((1, 0, 0), -pitch)
    else: q = turn((0, 1, 0), yaw) @ turn((1, 0, 0), pitch) @ turn((0, 0, 1), roll)
    return [*q, elbow, twist, *shift]

KEYS = [(f, values(n), n) for f, n in CLIP["keys"]]
for (_, a, _), (_, b, _) in zip(KEYS, KEYS[1:]):            # turn the short way round
    if sum(x * y for x, y in zip(a[:4], b[:4])) < 0: b[:4] = [-x for x in b[:4]]

KEYS_HELD = [f for f, _, n in KEYS if n == "grip"]

def slope(i, k):
    """Speed through a key: still at the ends and holds, flowing through the rest without overshooting."""
    if i in (0, len(KEYS) - 1) or KEYS[i][2] in (KEYS[i - 1][2], KEYS[i + 1][2]): return 0.0
    (fa, a, _), (fb, b, _), (fc, c, _) = KEYS[i - 1:i + 2]
    left, right = (b[k] - a[k]) / (fb - fa), (c[k] - b[k]) / (fc - fb)
    if k >= 4 and left * right <= 0: return 0.0
    return (left * (fc - fb) + right * (fb - fa)) / (fc - fa)

def solve(f):
    i = max(j for j in range(len(KEYS) - 1) if KEYS[j][0] <= f or j == 0)
    (fa, a, _), (fb, b, _) = KEYS[i], KEYS[i + 1]
    h = fb - fa; t = (f - fa) / h
    v = [(2*t**3 - 3*t**2 + 1) * a[k] + (t**3 - 2*t**2 + t) * h * slope(i, k)
         + (3*t**2 - 2*t**3) * b[k] + (t**3 - t**2) * h * slope(i + 1, k) for k in range(9)]
    upper = Quaternion(v[:4]).normalized()
    lower = turn((1, 0, 0), v[4]) @ turn((0, 1, 0), v[5])
    return {"RightUpperArm": (Vector((-v[6], v[7], -v[8])), flip(upper)),
            "RightLowerArm": (Vector(), flip(lower)), "RightHand": (Vector(), Quaternion())}


def close_shoulder(arm, torso):
    """Move the upper arm back to the torso if they are apart, by the shortest way."""
    for _ in range(6):
        bpy.context.view_layer.update()
        part = check_style.Part("RightUpperArm")
        if check_style.gap(part, torso) == 0: return
        pairs = [(torso.tree.find_nearest(x), x) for x in part.v]
        hit, x = min(pairs, key=lambda p: p[0][3]); move = hit[0] - x
        hit, x = min(((part.tree.find_nearest(y), y) for y in torso.v), key=lambda p: p[0][3])
        if hit[3] < move.length: move = x - hit[0]
        move *= 1 + SHOULDER_SINK / move.length
        m = arm.matrix_world.inverted().to_3x3() @ move
        arm.pose.bones["RightUpperArm"].location += arm.data.bones["RightUpperArm"].matrix_local.to_3x3().inverted() @ m


def main():
    if os.path.exists(OUT) and "--force" not in ARGS:
        raise SystemExit(f"{OUT} exists: use the next version number instead of overwriting")
    sc = bpy.context.scene; arm = bpy.data.objects["Armature"]
    for o in bpy.data.objects:
        if o.animation_data: o.animation_data_clear()
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    for pb in arm.pose.bones: pb.matrix_basis = Matrix(); pb.rotation_mode = "QUATERNION"
    sc.render.fps, sc.render.fps_base = FPS, 1.0
    sc.frame_start, sc.frame_end = 0, KEYS[-1][0]
    arm.animation_data_create().action = bpy.data.actions.new(NAME)
    last = {}; bpy.context.view_layer.update(); torso = check_style.Part("UpperTorso")
    for f in range(sc.frame_end + 1):
        for name, (loc, q) in solve(f).items():
            pb = arm.pose.bones[name]
            if name in last: q.make_compatible(last[name])
            last[name] = q.copy(); pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=f, group=name)
            if name == "RightUpperArm": pb.location = loc
        close_shoulder(arm, torso)
        arm.pose.bones["RightUpperArm"].keyframe_insert("location", frame=f, group="RightUpperArm")
    # The game shows moments between the frames too: where the shoulder opens there, sink both neighbours further
    pb = arm.pose.bones["RightUpperArm"]
    for _ in range(4):
        for f in range(sc.frame_end):
            sc.frame_set(f, subframe=.5); bpy.context.view_layer.update()
            before = pb.location.copy(); close_shoulder(arm, torso); move = pb.location - before
            if move.length < 1e-6: continue
            for g in (f, f + 1):
                if KEYS_HELD[0] <= g <= KEYS_HELD[1]: continue          # never move the grip pose
                sc.frame_set(g); pb.location += move; pb.keyframe_insert("location", frame=g, group=pb.name)
    sc["sword"] = True; sc["sword_swap"] = CLIP["swap"]; sc["sword_from"] = CLIP["from"]
    sc["clip_bones"] = BONES                    # the clip has no keys for any other bone
    sc.frame_set(0)
    bpy.ops.wm.save_as_mainfile(filepath=OUT)


if __name__ == "__main__": main()
