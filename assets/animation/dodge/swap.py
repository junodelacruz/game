"""The sword's draw and sheathe (#216 batch 5). The order and weight of the sheathe follow a reference video the user gave: the arm
swings high, the blade tips over behind the back, lines up, pushes home, and the hand lets go and comes down by the side.
The draw is the same path the other way, faster. Only the right arm is exported, so the body keeps standing or running;
every place and direction here is on the chest, as if it stood at rest (x left, y up from the floor, z forward)."""
import bpy, math, os, sys
from mathutils import Matrix, Quaternion, Vector
import controls as c, checks, setup, stageview as sv, sword

V = Vector
PARTS = ["RightUpperArm", "RightLowerArm", "RightHand"]
DRAW_END, DRAW_SWAP, SHEATHE_END, SHEATHE_SWAP = 18, 7, 25, 14       # Config/Sword styles.back: length and swapTime, in frames
STAND = dict(hips=(0, -.13, 0, 1, 0, 0), chest=(5, 0, 0), head=(2, 0, 0), fL=(.56, .12, 0, 0, 6), fR=(-.56, -.12, 0, 0, -6), cL=(1.75, 2.0, .05), eL=(.6, -.2, -.8))
READY = dict(hips=(-.1, -.2, 0, 2, 0, 2), chest=(13, -4, 3), head=(7, 0, 1), fL=(.8, -.49, 0, 20, 6), fR=(-.8, .38, 0, 0, -6), cL=(1.8, 2.05, .1), eL=(.6, -.2, -.8))


def on_back():
    """Where the sword sits when sheathed, on the chest at rest: the fist's place, the blade's way and its edge."""
    arm = bpy.data.objects["Armature"]; hand, back = swords(); inv = arm.matrix_world.inverted()
    at, rest = inv @ back.matrix_basis, inv @ hand.matrix_basis
    turn = at @ rest.inverted(); F = Matrix([arm["sword_rest"][i:i + 3] for i in (0, 3, 6)])
    grip = turn @ c.HAND["R"]; R = turn.to_3x3().normalized() @ F
    return grip - V((0, c.FLOOR, 0)), R.col[1].copy(), R.col[2].copy()


def swords():
    arm = bpy.data.objects["Armature"]; found = {o.constraints[0].subtarget: o for o in bpy.data.objects if o.type == "MESH" and "Sword_Preview" in o.name}
    if "UpperTorso" not in found: found["UpperTorso"] = sword.attach("back"); bpy.context.view_layer.update()
    return found["CTRL_Sword"], found["UpperTorso"]


def poses():
    grip, blade, edge = on_back(); out = lambda d: tuple(grip - blade * d)          # d studs drawn out along the blade
    HOME = dict(cR=out(0), eR=(-.75, .1, .65), blade=blade, edge=edge)
    HALF = dict(cR=out(.75), eR=(-.9, -.1, .4), blade=blade, edge=edge)
    OUT = dict(cR=out(1.4), eR=(-.95, -.1, .25), blade=blade, edge=edge)
    TIP = dict(cR=(-1.75, 5.45, -.25), eR=(-.9, -.35, .1), blade=(.86, -.2, -.47), edge=edge)
    HIGH = dict(cR=(-1.95, 5.5, .2), eR=(-.8, -.5, -.1), blade=(.8, .45, -.4), edge=(.3, .2, -.9))
    SIDE = dict(cR=(-2.75, 4.2, .55), eR=(-.5, -.7, -.5), blade=(-.35, .85, .4), edge=(-.5, -.4, .75))
    LOW = dict(cR=(-2.05, 2.05, .1), eR=(-.6, -.2, -.8), blade=(-.35, -.3, .89), edge=(0, -.95, -.3))
    LET_GO = dict(cR=(-1.35, 4.95, -.2), eR=(-.85, -.1, .5))
    OPEN = dict(cR=(-2.55, 4.15, .5), eR=(-.5, -.75, -.4))
    HANG = dict(cR=(-1.75, 2.0, .05), eR=(-.6, -.2, -.8))
    REACH = dict(cR=(-2.15, 3.7, .95), eR=(-.9, -.4, .1))
    OVER = dict(cR=(-1.32, 4.8, -.25), eR=(-.85, -.1, .55))
    return dict(
        draw=[(0, "hanging", HANG), (3, "elbow leads the hand up", REACH), (5, "hand over the shoulder", OVER), (7, "takes the grip", HOME),
              (9, "pulls it out", OUT), (11, "blade tips over", TIP), (13, "blade sweeps high", HIGH), (15, "down by the side", SIDE), (18, "ready", LOW)],
        sheathe=[(0, "ready", LOW), (3, "swings out", SIDE), (6, "arm high", HIGH), (8, "blade tips over", TIP), (10, "lined up", OUT), (12, "going in", HALF),
                 (14, "pushed home", HOME), (17, "lets go", LET_GO), (20, "out to the side", OPEN), (25, "hanging", HANG)])


def held(name, f): return f >= DRAW_SWAP if name == "draw" else f < SHEATHE_SWAP


def show(name, frames):
    """The sword in the hand or on the back, for each timeline frame: frames is {timeline frame: clip frame}."""
    for o, mine in zip(swords(), (True, False)):
        o.animation_data_clear()
        for i, f in frames.items():
            on = held(name, f) == mine
            o.hide_viewport = o.hide_render = not on
            o.keyframe_insert("hide_viewport", frame=i); o.keyframe_insert("hide_render", frame=i)


def in_hand():
    """Only the sword in the hand, for a clip that does not move it between places."""
    for o, mine in zip(swords(), (True, False)): o.animation_data_clear(); o.hide_viewport = o.hide_render = not mine


def put(arm, i, body, P, last):
    """Key one pose on a body: the arm and the sword ride the chest."""
    c.key(arm, i, **{k: body[k] for k in ("hips", "chest", "head")}); c.key(arm, i, **{k: v for k, v in body.items() if k not in ("hips", "chest", "head")})
    pb = arm.pose.bones["UpperTorso"]; R = (pb.matrix @ pb.bone.matrix_local.inverted()).to_3x3()
    b, e = P.get("blade") or last[0], P.get("edge") or last[1]
    c.key(arm, i, cR=P["cR"], eR=P["eR"], sword=(R @ V(b), R @ V(e))); return b, e


def cameras():
    sv.cameras(lambda f: 0, middle=(0, 0, .7))
    for n, at in (("back", (-9, 30, 6)), ("side", (-40, 0, 3)), ("front", (-12, -30, 6))):
        o = bpy.data.objects.get("REV_" + n) or bpy.data.objects.new("REV_" + n, bpy.data.cameras.new("REV_" + n))
        if not o.users_collection: bpy.context.scene.collection.objects.link(o)
        o.data.type = "ORTHO"; o.data.ortho_scale = 9; o.data.clip_end = 300; o.location = at; o.rotation_euler = (V((0, 0, .7)) - o.location).to_track_quat("-Z", "Y").to_euler()


def keyposes(name, folder=None, cams=("REV_back", "REV_side", "REV_front"), size=(260, 260)):
    arm, sc = bpy.data.objects["Armature"], bpy.context.scene; rows = poses()[name]; c.clip(arm, "KEY_" + name, [])
    first = next(P for _, _, P in rows if "blade" in P) if name == "draw" else rows[0][2]; was = (first["blade"], first["edge"])
    for i, (f, label, P) in enumerate(rows): was = put(arm, i, READY if held(name, f) else STAND, P, was)
    c.smooth(arm); show(name, {i: r[0] for i, r in enumerate(rows)}); last = len(rows) - 1; sc.frame_start, sc.frame_end = 0, last; cameras()
    found = {k: v for k, v in checks.run(arm, 0, last).items() if not k.startswith(("turn", "slide"))}
    if folder: sv.shoot(range(last + 1), folder, cams, size)
    return dict(reach=c.reach(arm, 0, last), checks=found, grip=[round(x, 2) for x in on_back()[0]], blade=[round(x, 2) for x in on_back()[1]], edge=[round(x, 2) for x in on_back()[2]])


def timed(name):
    """The clip's keys: the approved poses, with the hand still on the grip for a frame on both sides of the swap."""
    rows = [(f, P) for f, _, P in poses()[name]]; home = dict(rows)[DRAW_SWAP if name == "draw" else SHEATHE_SWAP]
    if name == "draw": rows = [({3: 2.1, 5: 4.1}.get(f, f), P) for f, P in rows] + [(6, home)]
    else: rows += [(13, home), (15, home)]; rows = [({12: 11.7}.get(f, f), P) for f, P in rows]
    rows = sorted(rows, key=lambda r: r[0]); blade = (home["blade"], home["edge"])
    return steady([(f, {**P, "blade": P.get("blade", blade[0]), "edge": P.get("edge", blade[1])}) for f, P in rows], name == "draw")


def steady(rows, from_back):
    """Turn the edge only as the blade's swing turns it, and share what is left over the way, so the sword does not spin in
    the fist. Each key gets the sword's turn as four numbers, which mix smoothly."""
    order = rows if from_back else rows[::-1]; blade, edge = (V(order[0][1][n]).normalized() for n in ("blade", "edge")); gone, path = [0.], [edge]
    for _, P in order[1:]:
        b = V(P["blade"]).normalized(); q = blade.rotation_difference(b); edge = q @ edge; gone.append(gone[-1] + q.angle); path.append(edge); blade = b
    end = V(order[-1][1]["edge"]); end = (end - blade * end.dot(blade)).normalized(); twist = math.atan2(edge.cross(end).dot(blade), edge.dot(end)); out, was = [], None
    for (f, P), e, g in zip(order, path, gone):
        b = V(P["blade"]).normalized(); e = Matrix.Rotation(twist * g / gone[-1], 3, b) @ e; q = c.frame(b, e).to_quaternion()
        if was and q.dot(was) < 0: q.negate()
        was = q; out.append((f, {"cR": P["cR"], "eR": P["eR"], "turn": tuple(q)}))
    return out if from_back else out[::-1]


def ease(keys, f):
    """Smooth curves through the keys that never overshoot one."""
    fs = [k[0] for k in keys]
    if f >= fs[-1]: return sides(dict(keys[-1][1]))
    i = max(j for j in range(len(fs) - 1) if fs[j] <= f); h = fs[i + 1] - fs[i]; t = (f - fs[i]) / h; out = {}
    for n in keys[0][1]:
        vals = []
        for a in range(len(keys[0][1][n])):
            col = [P[n][a] for _, P in keys]; d = [(col[j + 1] - col[j]) / (fs[j + 1] - fs[j]) for j in range(len(col) - 1)]
            m = lambda j: 0 if j in (0, len(col) - 1) or d[j - 1] * d[j] <= 0 else 2 * d[j - 1] * d[j] / (d[j - 1] + d[j])
            vals.append((2*t**3 - 3*t*t + 1) * col[i] + (t**3 - 2*t*t + t) * h * m(i) + (3*t*t - 2*t**3) * col[i + 1] + (t**3 - t*t) * h * m(i + 1))
        out[n] = tuple(vals)
    return sides(out)


def sides(P):
    R = Quaternion(P.pop("turn")).normalized().to_matrix(); return {**P, "blade": tuple(R.col[1]), "edge": tuple(R.col[2])}


def go(name, folder=None, cams=("REV_back", "REV_side", "REV_front"), size=(260, 260), still=False):
    """Key every frame of a clip and measure it. The stance under it only shows the game's crossfade; still leaves it out for the export."""
    arm, sc = bpy.data.objects["Armature"], bpy.context.scene; keys = timed(name); last = DRAW_END if name == "draw" else SHEATHE_END; c.clip(arm, name, [])
    a, b = (STAND, READY) if name == "draw" else (READY, STAND); was = None
    for f in range(last + 1):
        t = min(1, f / 12); t = t * t * (3 - 2 * t); body = {k: tuple(x + (y - x) * t for x, y in zip(a[k], b[k])) for k in a}
        if still: body = {**STAND, "hips": (0,) * 6, "chest": (0,) * 3, "head": (0,) * 3}
        was = put(arm, f, body, ease(keys, f), was)
    c.smooth(arm); show(name, {f: f for f in range(last + 1)}); sc.frame_start, sc.frame_end = 0, last; cameras()
    found = {k: v for k, v in checks.run(arm, 0, last).items() if not k.startswith("slide") and "Leg" not in k and "Foot" not in k}
    if folder: sv.shoot(range(last + 1), folder, cams, size)
    return dict(reach=c.reach(arm, 0, last), checks=found, turns=arm_turns(last), jump=jump(DRAW_SWAP if name == "draw" else SHEATHE_SWAP))


def arm_turns(last):
    arm = bpy.data.objects["Armature"]; was, out = {}, {}
    for f in range(last + 1):
        bpy.context.scene.frame_set(f)
        for n in PARTS[:2] + ["CTRL_Sword"]:
            b = arm.pose.bones[n]; ref = arm.pose.bones["UpperTorso"] if n == "CTRL_Sword" else b.parent; q = (ref.matrix.inverted() @ b.matrix).to_quaternion()
            if f: x = math.degrees(was[n].rotation_difference(q).angle); out.setdefault(n, []).append(round(min(x, 360 - x)))
            was[n] = q
    return {n: " ".join(map(str, v)) for n, v in out.items()}


def jump(f):
    """The most any point of the sword moves as it changes place on frame f, in studs."""
    bpy.context.scene.frame_set(f); hand, back = swords(); keep = [(o, o.hide_viewport) for o in (hand, back)]; out = 0
    ad = [(o, o.animation_data.action) for o in (hand, back)]
    for o, _ in ad: o.animation_data.action = None; o.hide_viewport = False
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
    A, B = (o.evaluated_get(dg).matrix_world.copy() for o in (hand, back)); out = max(((A @ v.co) - (B @ v.co)).length for v in hand.data.vertices)
    for o, act in ad: o.animation_data.action = act
    for o, h in keep: o.hide_viewport = h
    return round(out, 3)
