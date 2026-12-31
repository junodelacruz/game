"""The four attacks of the combo (issue #50), from the approved key poses in combo_keys_v1.py.
blender -b --factory-startup rig_working.blend --python make_combo_v1.py -- <skill scripts> <out.blend> <1-4>
Snappy: jump into the wind-up, drift deeper in it, accelerate through the hit, overshoot, settle, hold."""
import bpy, math, os, sys
A = sys.argv[sys.argv.index("--") + 1:]; sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [A[0], HERE]
import combo_pose as c, make_sword_attack1_v3 as base
from combo_keys_v1 import K
from mathutils import Matrix, Quaternion, Vector
V = Vector
# ============================== TUNING VALUES ==============================
FPS = 30
# Frames: in the wind-up, strike starts, hit, end pose, next attack can start, back in the idle.
# step: the root's way forward (AttackLogic.stepDistance). feet: frames in the air and height.
T = {
    1: dict(wind=4, strike=6, hit=9, end=11, chain=16, stop=26, step=[(4, 0), (10, 2.0)], R=(3, 9, .3), L=(6, 12, .05), back=((16, 21), (20, 25)), pop=2),
    2: dict(wind=3, strike=6, hit=9, end=11, chain=16, stop=26, step=[(5, 0), (9, .5)], R=(4, 8, .08), L=(6, 10, .08), back=((16, 21), (20, 25)), pop=2.5),
    3: dict(wind=5, strike=7, hit=10, end=12, chain=17, stop=27, step=[(1, 0), (8, 2.0)], L=(1, 7, .3), R=(8, 12, .08), back=((21, 26), (17, 22)), pop=2.2),
    4: dict(wind=5, strike=8, hit=11, end=13, chain=21, stop=32, step=[(5, 0), (12, 3.0)], R=(4, 11, .35), L=(7, 13, .05), back=((21, 27), (26, 31)), pop=1.8),
}
# On the way back to the idle the arms bend towards this guard in front, so the sword passes around the body
GUARD = dict(arm=((-.55, -.35, 1), .95), blade=(-.25, .1, 1), edge=(0, -1, .1), elbowR=(-1, -.5, -.3), armL=((.7, -.6, .6), .9), elbowL=(1, -.2, -.5), hold=(0, .52))
LEAD = dict(hips=1.0, chest=.5, arm=0., blade=-.4)      # frames each part is ahead: the hips pull the chest, the arm, then the blade
DRIFT, OVER = dict(hips=.10, chest=.10, arm=.05, blade=.03), .09                                  # how much deeper the wind-up drifts, and how far the end pose is overshot
ACCEL = 1.8                                             # above 1 the strike starts slow and is fastest at the hit
SETTLE = 4                                              # frames to come back from the overshoot
SKIM = .16                                              # how far attack 3's blade tilts up as it passes the floor
LAND = .07                                              # studs the body sinks as the hit lands
# ===========================================================================
smooth = base.smooth
def along(keys, f): return base.along(keys, f)

def idle():
    """The sword idle, measured into the same terms as the key poses."""
    base.apply(base.POSES["ready"]); arm, rest = c.arm, c.rest; blade = c.Sword()
    place = lambda n: (arm.pose.bones[n].matrix @ rest[n].inverted()).to_3x3().normalized()
    def angles(m): e = m.to_4x4().to_euler("XZY"); return tuple(math.degrees(x) for x in (e.x, e.y, e.z))   # rot() is yaw @ roll @ pitch
    R = base.READY; up, fwd, pitch, yaw = R["hip"]; P = dict(hips=((base.HIP_X, up, fwd), (pitch, yaw, base.HIP_ROLL)), chest=R["chest"], head=angles(place("Head")))
    for s, sg in (("Left", 1), ("Right", -1)):
        t = arm.pose.bones[s + "Foot"].matrix.translation; P["foot" + s[0]] = (t.x, t.z, 0, R["f" + s[0]][2], sg * base.TOE_OUT)
        m = arm.pose.bones[s + "UpperArm"].matrix; e = arm.pose.bones[s + "LowerArm"].matrix.translation
        h = arm.pose.bones[s + "Hand"].matrix @ rest[s + "Hand"].inverted() @ c.HOLD[s]; mid = (m.translation + h) / 2
        P["elbow" + s[0]] = tuple((e - mid).normalized()); h = h - V((0, c.FLOOR, 0)); P["fist" if s == "Right" else "left"] = tuple(h)
    m = place("RightHand") @ blade.frame; P["blade"], P["edge"] = tuple(m.col[1]), tuple(m.col[2])
    bpy.data.objects.remove(blade.o); return P

def terms(P):
    """A key pose with both arms as directions from their shoulders, so they travel with the body."""
    (x, y, z), (pitch, yaw, roll) = P["hips"]; P = {**P, "hips": ((base.HIP_X, y, z), (pitch, yaw, base.HIP_ROLL))}   # no sideways shift or tilt
    c.solve(P); Q = {k: v for k, v in P.items() if k not in ("fist", "left", "both", "arm")}; Q.update(c.solve.last)
    if Q["head"][0] < 11: Q["head"] = (HEAD, *Q["head"][1:])
    return Q

HEAD = 14                                               # pitch, all through: no nodding
def mix(a, b, w): return tuple(mix(x, y, w) for x, y in zip(a, b)) if isinstance(a, (tuple, list)) else a + (b - a) * w
def swing(a, b, w):
    a, b = V(a).normalized(), V(b).normalized(); q = a.rotation_difference(b); return tuple(Quaternion(q.axis, q.angle * w) @ a)
def aim(a, b, w):
    q, r = c.frame(*a).to_quaternion(), c.frame(*b).to_quaternion(); d = r @ q.inverted()
    if d.w < 0: d.negate()
    m = (Quaternion(d.axis, d.angle * w) @ q).to_matrix(); return tuple(m.col[1]), tuple(m.col[2])

def where(t, f, DRIFT):
    """(from, to, share) between the five keys at a frame: start, wind-up, hit, end, idle."""
    if f < t["wind"]: x = max(0, f) / t["wind"]; return 0, 1, 1 - (1 - x) ** t["pop"]
    if f < t["strike"]: return 1, 2, -DRIFT * smooth((f - t["wind"]) / (t["strike"] - t["wind"]))
    if f < t["hit"]: return 1, 2, -DRIFT + (1 + DRIFT) * ((f - t["strike"]) / (t["hit"] - t["strike"])) ** ACCEL
    if f < t["end"]: return 2, 3, (1 + OVER) * (1 - (1 - (f - t["hit"]) / (t["end"] - t["hit"])) ** 1.6)
    if f < t["chain"]: return 2, 3, 1 + OVER * (1 - smooth((f - t["end"]) / SETTLE))
    return 3, 4, smooth((f - t["chain"]) / (t["stop"] - t["chain"]))

def foot(t, keys, s, f):
    """Still on the ground while planted; only moves in the air."""
    adv = along(t["step"], f); far = t["step"][-1][1]; a, b, h = t[s]; k = "foot" + s
    spots = [(keys[0][k][0], keys[0][k][1]), (keys[3][k][0], keys[3][k][1] + far), (keys[4][k][0], keys[4][k][1] + far)]
    a2, b2 = t["back"][0 if s == "R" else 1]
    if f < b: i, w, h = 0, smooth((f - a) / (b - a)), h
    else: i, w, h = 1, smooth((f - a2) / (b2 - a2)), .16
    (x0, z0), (x1, z1) = spots[i], spots[i + 1]
    if w in (0, 1): return x0 + (x1 - x0) * w, z0 + (z1 - z0) * w - adv, 0
    # In the air it is eased relative to the hips, so a long step stays inside the leg's reach. It swings a little wide
    a, b = (a, b) if i == 0 else (a2, b2); r0, r1 = z0 - along(t["step"], a), z1 - along(t["step"], b); up = math.sin(math.pi * w)
    return x0 + (x1 - x0) * w + (.12 if s == "L" else -.12) * up, r0 + (r1 - r0) * w, h * up

def pose(n, keys, f):
    t = T[n]; P = {}
    def at(part):
        lead = (0 if n == 3 and part == "blade" else LEAD[part]) * smooth(f / 3) * (1 - smooth((f - t["end"] - SETTLE) / 1))
        i, j, w = where(t, f + lead, 0 if n == 3 and part in ("arm", "blade") else DRIFT[part]); return keys[i], keys[j], w
    a, b, w = at("hips"); P["hips"] = mix(a["hips"], b["hips"], w)
    thud = LAND * max(0, 1 - abs(f - t["hit"] - 1) / 2.5); (x, y, z), turn = P["hips"]; P["hips"] = ((x, y - thud, z), turn)
    for s in "RL":
        fx, fz, lift = foot(t, keys, s, f); q = mix(a["foot" + s], b["foot" + s], max(0, min(1, w)))
        P["foot" + s] = (fx, fz, lift, q[3], q[4])
    a, b, w = at("chest"); P["chest"] = mix(a["chest"], b["chest"], w); P["head"] = mix(a["head"], b["head"], w)
    def part(name, blend):
        """Blend two keys; on the way back, bend the path towards the guard."""
        a, b, w = at(name)
        if b is not keys[4] or f <= t["chain"]: return blend(a, b, w)
        g = {**b, **GUARD}; return blend(blend(a, g, w), blend(g, b, w), w)
    def arms(a, b, w):
        q = {k: (swing(a[k][0], b[k][0], w), min(1.0, mix(a[k][1], b[k][1], w))) for k in ("arm", "armL")}
        q |= {k: swing(a[k], b[k], w) for k in ("elbowR", "elbowL")}
        q["round"] = n == 3; q["hold"] = (max(0, min(1, mix(a["hold"][0], b["hold"][0], w))), mix(a["hold"][1], b["hold"][1], w)); return q
    def edges(a, b, w): return dict(zip(("blade", "edge"), aim((a["blade"], a["edge"]), (b["blade"], b["edge"]), w)))
    P |= part("arm", arms); P |= part("blade", edges)
    if n == 3 and t["strike"] < f < t["hit"]:                       # the tip skims over the floor, not through it
        x, y, z = P["blade"]; P["blade"] = (x, y + SKIM * math.sin(math.pi * (f - t["strike"]) / (t["hit"] - t["strike"])), z)
    return P

def turned(a, b, w): return tuple(x.copy().slerp(y if x.dot(y) >= 0 else -y, w) for x, y in zip(a, b))

def arms_before(n, key, rest_pose):
    """The arms' solution at the end of the attack before, reached the same way, so chained attacks meet exactly."""
    near = {}
    for i in range(1, min(n, 3)):
        keys = [rest_pose if i == 1 else key(i - 1, "end"), key(i, "wind-up"), key(i, "hit"), key(i, "end"), rest_pose]
        for f in range(0 if i == 2 else T[i]["wind"], T[i]["chain"] + 1):
            c.solve(pose(i, keys, f), near)
    if n == 4:                                                    # attack 3's left arm reaches all the way from attack 2's end
        near = arms_before(3, key, rest_pose); keys = [key(2, "end"), key(3, "wind-up"), key(3, "hit"), key(3, "end"), rest_pose]
        for f in range(T[3]["chain"] + 1):
            if f == T[3]["wind"]: near.pop("Right", None)
            if f == T[3]["end"]: near.pop("Left", None)
            c.solve(pose(3, keys, f), near)
    return near

def build(out, n):
    if os.path.exists(out) and "--force" not in A: raise SystemExit(f"{out} exists: use the next version number instead of overwriting")
    base.clean(); rest_pose = terms(idle()); base.clean()
    key = lambda i, p: terms(K[f"{i} {p}"])
    keys = [rest_pose if n == 1 else key(n - 1, "end"), key(n, "wind-up"), key(n, "hit"), key(n, "end"), rest_pose]
    t = T[n]; sc = bpy.context.scene; sc.render.fps, sc.render.fps_base = FPS, 1.0; sc.frame_start, sc.frame_end = 0, t["stop"]
    blade = c.Sword(); near, frames, turns = {}, [], []
    def joints(P, seed=None): c.solve(P, {} if seed is None else dict(seed)); return dict(c.solve.arms)
    near = arms_before(n, key, rest_pose)
    rest_arms, first, wound = joints(rest_pose), joints(keys[0], near), joints(keys[1]); guard = joints({**rest_pose, **GUARD}); struck = [None, wound, joints(keys[2]), joints(keys[3])]
    for f in range(t["stop"] + 1):
        # Out of the strike the arms turn at their joints instead of reaching for a point: no flips
        P = pose(n, keys, f); w = where(t, f, 0)[2]
        if f < t["wind"] and n in (1, 4): P["joints"] = {s: turned(first[s], wound[s], w) for s in first}
        if f < t["wind"] and n == 3: P["joints"] = {"Right": turned(first["Right"], wound["Right"], w)}
        if n == 3 and t["strike"] < f < t["end"]:                 # the left arm folds up fast here: turn it at its joints too
            i, j, x = where(t, f, 0); P["joints"] = {"Left": turned(struck[i]["Left"], struck[j]["Left"], x)}
        if f > t["chain"]: P["joints"] = {s: turned(turned(held[s], guard[s], w), turned(guard[s], rest_arms[s], w), w) for s in held}
        notes = [x for x in c.apply(P, blade, near) if "turned" not in x]
        if f == t["chain"]: held = dict(c.solve.arms)
        if notes: print("NOTE", n, f, notes, flush=True)
        frames.append({p.name: (p.location.copy(), p.rotation_quaternion.copy()) for p in c.arm.pose.bones if p.name in BONES}); turns += list(blade.turn)
    bpy.data.objects.remove(blade.o)
    c.arm.animation_data_create().action = bpy.data.actions.new(os.path.splitext(os.path.basename(out))[0]); last = {}
    for f, bones in enumerate(frames):
        for name, (loc, q) in bones.items():
            pb = c.arm.pose.bones[name]
            if name in last: q.make_compatible(last[name])
            last[name] = q; pb.rotation_quaternion = q; pb.keyframe_insert("rotation_quaternion", frame=f, group=name)
            if name in base.MOVING: pb.location = loc; pb.keyframe_insert("location", frame=f, group=name)
    for fc in fcurves(c.arm.animation_data.action):
        for k in fc.keyframe_points: k.interpolation = "LINEAR"
    sc["sword"] = True; sc["sword_turn"] = turns; sc["advance"] = [along(t["step"], f) for f in range(t["stop"] + 1)]
    if n > 2: sc["two_hands"] = True
    sc.frame_set(0); bpy.ops.wm.save_as_mainfile(filepath=out)

BONES = ["LowerTorso", "UpperTorso", "Head"] + [s + p for s in ("Left", "Right") for p in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")]
def fcurves(action):
    try: return list(action.fcurves)
    except AttributeError: return [fc for l in action.layers for s in l.strips for b in s.channelbags for fc in b.fcurves]

if __name__ == "__main__": build(os.path.abspath(A[1]), int(A[2]))
