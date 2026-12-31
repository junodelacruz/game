"""Combo attack 1 (issue #50): attack 3's diagonal slash, upper right to lower left, with a 2 stud step. Not looping.
Stills: blender -b --factory-startup rig_working.blend --python make_sword_attack1_v1.py -- <skill scripts> --stills <folder>
Built from make_sword_attack_v3.py. The sword is heavy: the wind-up eases in slowly, so the strike is 2 frames later."""
import bpy, math, os, sys
from mathutils import Matrix, Quaternion, Vector
ARGS = sys.argv[sys.argv.index("--") + 1:]
sys.path.insert(0, ARGS[0]); sys.dont_write_bytecode = True
import check_style, check_sword, sword

# ============================== TUNING VALUES ==============================
FPS = 30
HIP_X, HIP_ROLL = -0.10, 2.0        # the sword idle's, held: no sideways shift or tilt
WIDEN, TOE_OUT = 0.32, 6.0
READY = dict(hip=(-.13, 0, 0, 0),   # hips: up, forward, pitch, yaw
             chest=(12, 0, 4.5),    # pitch, yaw, roll
             head=(18, 0, .8),      # pitch, yaw, how much of the chest's turn it cancels
             R=(0, -16, 9, 20, 0), L=(0, 9, 9, 14, 0),
             fR=(.38, 0, 0), fL=(-.38, 0, 20))
POSES = {
    "ready": READY,
    "windup": dict(hip=(-.24, -.18, -4, -14), chest=(-4, -24, 3), head=(13, 0, 1), R=(-10, 4, -128, 58, 0), L=(-6, 26, -30, 34, 0),
                   fR=(.42, .22, -8), fL=(-.56, 0, 0)),
    "contact": dict(hip=(-.62, .06, 10, 12), chest=(16, 16, 3), head=(13, 0, 1), R=(4, 14, -88, 10, 0), L=(0, 24, 18, 40, 0),
                    fR=(1.4, 0, 0), fL=(-1.38, 0, 35)),
    "follow": dict(hip=(-.46, .16, 12, 18), chest=(20, 38, 3), head=(13, 0, 1), R=(44, 10, -52, 12, 0), L=(0, 26, 34, 46, 0),
                   fR=(.6, 0, 0), fL=(-1.0, .14, 30)),
}
POSES["settle"] = {**POSES["follow"], "hip": (-.47, .15, 13, 20), "chest": (22, 41, 3), "R": (47, 11, -62, 10, 0), "fR": (.38, 0, 0), "fL": (-.38, 0, 20)}      # drifts on, instead of a dead stop
POSES["lift"] = dict(hip=(-.32, .04, 5, 7), chest=(16, 12, 4), head=(15, 0, .9), R=(4, -8, -36, 36, 0), L=(0, 18, 18, 30, 0), fR=(.38, 0, 0), fL=(-.38, 0, 24))  # over the thigh on the way back
KEYS = [(0, "ready"), (8.5, "windup"), (11, "contact"), (13.5, "follow"), (16.5, "settle"), (21, "lift"), (26, "ready")]
END = 26
# The step: one drive over frames 7 to 15, eased as the game moves the root (AttackLogic.stepDistance).
ADVANCE = [(7, 0), (15, 2.0)]
RIGHT_FOOT = [(6.5, .38), (11, 2.4)]
LEFT_FOOT = [(11, -.38), (16, 1.62)]
RIGHT_UP, LEFT_UP = (6.5, 11), (11, 16)     # frames in the air
RIGHT_LIFT, LEFT_LIFT = .24, .14
# The running version: the hips are the run's, leaning 20, so the chest leans less and does the hips' turning too.
# It starts and ends in the sword run's own pose, and lifts the sword over the thighs on the way back.
_r = dict(hip=(-.1, 0, 20, 0), fR=(0, 0, 0), fL=(0, 0, 0))
RUN_POSES = {
    "ready": dict(chest=(33, -12, -8), head=(45, 0, 1), R=(-30, -29, 31, 6, 0), L=(0, 14, 0, 22, 0), **_r),
    "windup": dict(chest=(-12, -38, 3), head=(18, 0, 1), R=(-10, 4, -128, 58, 0), L=(-6, 26, -30, 34, 0), **_r),
    "contact": dict(chest=(2, 28, 3), head=(18, 0, 1), R=(4, 14, -90, 10, 0), L=(0, 24, 18, 40, 0), **_r),
    "follow": dict(chest=(4, 48, 3), head=(18, 0, 1), R=(40, 10, -72, 12, 0), L=(0, 26, 34, 46, 0), **_r),
    "settle": dict(chest=(5, 51, 3), head=(18, 0, 1), R=(42, 9, -68, 16, 0), L=(0, 26, 34, 46, 0), **_r),
    "lift": dict(chest=(16, 12, 0), head=(28, 0, 1), R=(-10, -14, -36, 40, 0), L=(0, 20, 16, 34, 0), **_r),
}
RUN_KEYS = [(0, "ready"), (6.5, "windup"), (9, "contact"), (11.5, "follow"), (14, "settle"), (19, "lift"), (24, "ready")]
LIFT_EASE = 1.5                     # wind-up: above 1 starts slower, so the sword feels heavy
SHOULDER_SINK = 0.02
# ===========================================================================
arm = bpy.data.objects["Armature"]
rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
parent = {b.name: b.parent.name for b in arm.data.bones if b.parent}

def rot(pitch=0., yaw=0., roll=0.):
    r = math.radians
    return Matrix.Rotation(r(yaw), 4, "Y") @ Matrix.Rotation(r(roll), 4, "Z") @ Matrix.Rotation(r(pitch), 4, "X")

def foot_points(name):
    o = bpy.data.objects[name + "_Geo"]; m = arm.matrix_world.inverted() @ o.matrix_world
    return [m @ v.co - rest[name].translation for v in o.data.vertices]
FOOT = {n: foot_points(n) for n in ("LeftFoot", "RightFoot")}
FLOOR = min(p.y for p in FOOT["LeftFoot"]) + rest["LeftFoot"].translation.y

def solve(P):
    """{bone: local pose matrix} for a pose."""
    basis, pose = {}, {"HumanoidRootNode": rest["HumanoidRootNode"].copy()}
    def on_parent(n): p = parent[n]; return pose[p] @ rest[p].inverted() @ rest[n]
    def local(n, m): basis[n] = m; pose[n] = on_parent(n) @ m
    def world(n, m): local(n, on_parent(n).inverted() @ m)
    up, fwd, pitch, yaw = P["hip"]
    local("LowerTorso", Matrix.Translation((HIP_X, up, fwd)) @ rot(pitch, yaw, HIP_ROLL))
    pitch, yaw, roll = P["chest"]
    local("UpperTorso", rot(yaw=yaw) @ rot(pitch, 0, roll))
    pitch, yaw, level = P["head"]
    turned = (pose["UpperTorso"] @ rest["UpperTorso"].inverted()).to_quaternion()
    local("Head", Quaternion().slerp(turned.inverted(), level).to_matrix().to_4x4() @ rot(pitch, yaw))
    for s, k in (("Left", "L"), ("Right", "R")):
        yaw, roll, pitch, elbow, twist = P[k]
        local(s + "UpperArm", rot(pitch, yaw, roll))
        local(s + "LowerArm", rot(-elbow) @ rot(yaw=twist))
        local(s + "Hand", Matrix())
    for s, sgn, k in (("Left", 1, "fL"), ("Right", -1, "fR")):
        U, L, F = s + "UpperLeg", s + "LowerLeg", s + "Foot"; z, lift, heel = P[k]
        turn = rot(yaw=sgn * TOE_OUT); tread = turn @ rot(heel)
        toe = max(FOOT[F], key=lambda p: p.z - p.y)          # turn the foot about its toes, or a rising heel drags them
        toes = lambda h: (rot(h).to_3x3() @ toe).z
        ankle = rest[F].translation + Vector((sgn * WIDEN, 0, z + toes(20 if s == "Left" else 0) - toes(heel)))
        ankle.y = FLOOR + lift - min((tread.to_3x3() @ p).y for p in FOOT[F])
        l1 = (rest[L].translation - rest[U].translation).length; l2 = (rest[F].translation - rest[L].translation).length
        hip = on_parent(U).translation; d = ankle - hip; dist = d.length
        assert dist < (l1 + l2) * .9999, f"{s} leg cannot reach ({dist:.2f} of {l1 + l2:.2f}): lower the hips"
        d.normalize(); f = turn.to_3x3() @ Vector((0, 0, 1)); f = (f - d * f.dot(d)).normalized()
        a = math.acos((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)); knee = hip + d * (l1 * math.cos(a)) + f * (l1 * math.sin(a))
        def limb(head, tail):
            y = (head - tail).normalized(); x = y.cross(f).normalized()
            m = Matrix((x, y, x.cross(y))).transposed().to_4x4(); m.translation = head; return m
        world(U, limb(hip, knee)); world(L, limb(knee, ankle))
        t = tread.copy(); t.translation = ankle; world(F, t @ rest[F].to_3x3().to_4x4())
    return basis

def smooth(t): t = max(0., min(1., t)); return t * t * (3 - 2 * t)

def along(keys, f):
    """Eased from key to key, still outside them."""
    if f <= keys[0][0]: return keys[0][1]
    for (fa, a), (fb, b) in zip(keys, keys[1:]):
        if f <= fb: return a + (b - a) * smooth((f - fa) / (fb - fa))
    return keys[-1][1]

def foot(keys, f):
    """A foot relative to the root: still on the floor while planted, and eased relative to the hips in the air."""
    (a, za), (b, zb) = keys
    if not a < f < b: return (za if f <= a else zb) - along(ADVANCE, f)
    from_, to = za - along(ADVANCE, a), zb - along(ADVANCE, b)
    return from_ + (to - from_) * smooth((f - a) / (b - a))

def flat(P): return [x for k in ("hip", "chest", "head", "R", "L", "fR", "fL") for x in P[k]]
def unflat(v):
    out, i = {}, 0
    for k, n in (("hip", 4), ("chest", 3), ("head", 3), ("R", 5), ("L", 5), ("fR", 3), ("fL", 3)): out[k] = tuple(v[i:i + n]); i += n
    return out

def at(f, run=False):
    """The pose on a frame, flowing through the keys and still only where a value turns back."""
    ks = [(g, flat((RUN_POSES if run else POSES)[n])) for g, n in (RUN_KEYS if run else KEYS)]
    i = max(j for j in range(len(ks) - 1) if ks[j][0] <= f or j == 0); (fa, a), (fb, b) = ks[i], ks[i + 1]
    def slope(j, k):
        if j in (0, len(ks) - 1): return 0.
        l = (ks[j][1][k] - ks[j-1][1][k]) / (ks[j][0] - ks[j-1][0]); r = (ks[j+1][1][k] - ks[j][1][k]) / (ks[j+1][0] - ks[j][0])
        return 0. if l * r <= 0 else 2 * l * r / (l + r)
    h = fb - fa; t = (f - fa) / h
    P = unflat([(2*t**3 - 3*t*t + 1) * a[k] + (t**3 - 2*t*t + t) * h * slope(i, k) + (3*t*t - 2*t**3) * b[k] + (t**3 - t*t) * h * slope(i + 1, k) for k in range(len(a))])
    if not run and f < ks[1][0]:
        w = smooth((f / ks[1][0]) ** LIFT_EASE); P = unflat([x + (y - x) * w for x, y in zip(ks[0][1], ks[1][1])])
    adv = along(ADVANCE, f); arc = lambda K: math.sin(math.pi * smooth((f - K[0]) / (K[1] - K[0])))
    if run: return P
    P["fR"] = (foot(RIGHT_FOOT, f), RIGHT_LIFT * arc(RIGHT_UP), P["fR"][2])
    P["fL"] = (foot(LEFT_FOOT, f), LEFT_LIFT * arc(LEFT_UP), P["fL"][2])
    return P

def close_shoulder(s, torso):
    """Sink a turned shoulder back into the torso where it would leave it."""
    n = s + "UpperArm"
    for _ in range(6):
        bpy.context.view_layer.update(); part = check_style.Part(n)
        if check_style.gap(part, torso) == 0: return
        hit, x = min(((torso.tree.find_nearest(x), x) for x in part.v), key=lambda p: p[0][3]); move = hit[0] - x
        hit, x = min(((part.tree.find_nearest(y), y) for y in torso.v), key=lambda p: p[0][3])
        if hit[3] < move.length: move = x - hit[0]
        move *= 1 + SHOULDER_SINK / max(move.length, 1e-6)
        arm.pose.bones[n].location += (arm.matrix_world @ arm.pose.bones[n].parent.matrix @ rest[parent[n]].inverted() @ rest[n]).to_3x3().inverted() @ move

def apply(P):
    for n, m in solve(P).items():
        b = arm.pose.bones[n]; b.location, b.rotation_quaternion, _ = m.decompose()
    bpy.context.view_layer.update(); torso = check_style.Part("UpperTorso")
    for s in ("Left", "Right"): close_shoulder(s, torso)
    bpy.context.view_layer.update()

def clean():
    for o in bpy.data.objects:
        if o.animation_data: o.animation_data_clear()
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    for pb in arm.pose.bones: pb.matrix_basis = Matrix(); pb.rotation_mode = "QUATERNION"

def combat_camera():
    """Config/Camera.luau's combat view: distance 12, shoulder 1.75, focus 1.5 above the root, pitch 12, 70 degrees."""
    import render_common as rc
    c = bpy.data.cameras.new("CamCombat"); c.sensor_fit = "VERTICAL"; c.angle_y = math.radians(70)
    o = bpy.data.objects.new("CamCombat", c); bpy.context.scene.collection.objects.link(o)
    root = Vector((0, 0, rc.FLOOR_Z + 3)); p = math.radians(12)
    look = Vector((0, -math.cos(p), -math.sin(p)))
    o.location = root + Vector((-1.75, 0, 1.5)) - look * 12
    o.rotation_euler = look.to_track_quat("-Z", "Y").to_euler()
    return o

def measure(blade, name):
    posed = {n: check_style.Part(n) for n in {x for j in check_style.JOINTS for x in j}}
    gaps = {f"{a}/{b}": round(check_style.gap(posed[a], posed[b]), 3) for a, b in check_style.JOINTS}
    deep = {}
    for check, n, others in check_style.CLIPS:
        q = posed[n]; s = q.high - q.low; k = 8
        g = [Vector(q.low[a] + s[a] * (v[a] + .5) / k for a in range(3)) for v in ((x, y, z) for x in range(k) for y in range(k) for z in range(k))]
        g = [x for x in g if q.contains(x)]
        deep[check, n] = sum(any(posed[o].contains(x) for o in others) for x in g) / max(1, len(g))
    d = {}; check_sword.measure(blade, 0, 0, d)
    import style
    print("KEY", name, "| gaps", {k: v for k, v in gaps.items() if v > .05} or "none", "| too deep",
          {k: round(v, 2) for k, v in deep.items() if v > style.LIMITS[k[0]][0]} or "none", "| sword", {k[0]: round(v, 3) for k, v in d.items()} or "clear", flush=True)

def stills(out):
    import render_common as rc
    os.makedirs(out, exist_ok=True); clean()
    front, _ = rc.setup(); rc.solid_skin(); front.data.ortho_scale = 10.5
    side = rc.side_camera(right=True); side.data.ortho_scale = 10.5; game = combat_camera()
    back = front.copy(); bpy.context.scene.collection.objects.link(back); back.location = Vector((0, 40, .55)); rc._look(back, Vector((0, 0, .55)))
    blade = sword.attach("hand")
    for i, name in enumerate(POSES):
        apply(POSES[name]); measure(blade, name); apply(POSES[name])
        for v, cam, crop in (("game", game, .55), ("side", side, None), ("front", front, None), ("back", back, None)):
            rc.shot(cam, f"{out}/{i}_{v}.png", 420, crop=crop)

UPPER = ["UpperTorso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand"]
MOVING = ("LowerTorso", "UpperTorso", "LeftUpperArm", "RightUpperArm")       # these also have a position

def build(out):
    if os.path.exists(out) and "--force" not in ARGS: raise SystemExit(f"{out} exists: use the next version number instead of overwriting")
    name = os.path.splitext(os.path.basename(out))[0]; run = name.startswith("sword_attack_run"); clean(); sc = bpy.context.scene
    sc.render.fps, sc.render.fps_base = FPS, 1.0; sc.frame_start, sc.frame_end = 0, END; frames = []
    for f in range(END + 1):
        apply(at(f, run)); frames.append({p.name: (p.location.copy(), p.rotation_quaternion.copy()) for p in arm.pose.bones if p.name in solve(READY)})
    arm.animation_data_create().action = bpy.data.actions.new(name); last = {}
    for f, bones in enumerate(frames):
        for n, (loc, q) in bones.items():
            if run and n not in UPPER: continue
            pb = arm.pose.bones[n]
            if n in last: q.make_compatible(last[n])
            last[n] = q; pb.rotation_quaternion = q; pb.keyframe_insert("rotation_quaternion", frame=f, group=n)
            if n in MOVING: pb.location = loc; pb.keyframe_insert("location", frame=f, group=n)
    if run:
        for n, pb in ((p.name, p) for p in arm.pose.bones):
            if n not in UPPER: pb.matrix_basis = Matrix()
        sc["clip_bones"] = UPPER
    else: sc["advance"] = [along(ADVANCE, f) for f in range(END + 1)]
    sc["sword"] = True; sc.frame_set(0); bpy.ops.wm.save_as_mainfile(filepath=out)

if __name__ == "__main__":
    if "--stills" in ARGS: stills(os.path.abspath(ARGS[ARGS.index("--stills") + 1]))
    else: build(os.path.abspath(ARGS[1]))
