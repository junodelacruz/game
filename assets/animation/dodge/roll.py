"""The dodge roll (#216 batch 5). Order and weight follow the Meshy clip Roll Dodge 1, which the user chose: lunge, reach for the
ground, over the left shoulder with the legs thrown up, tuck on the back, up over the right foot into a run.
Poses are angles on the body, because a tumbling body has no fixed places. `go` turns every frame of them into controls."""
import bpy, math, os
from mathutils import Matrix, Vector
import controls as c, checks, stageview as sv, swap

V, rot = Vector, c.rot
END, DISTANCE, START_SPEED = 15, 12, 1.5                            # Config/Dodge: duration, distance, startSpeed
MARKERS = [(1, "TakeOff"), (10, "Land")]
SINK = .05                                                          # the back presses into the floor a little

# hips (y, z), body (pitch, yaw, roll), chest, head (pitch, yaw, roll); legs (thigh forward, knee bend, out, toes pointed);
# cR, cL the fists on the chest with eR, eL their elbows; blade and edge in the world
K = {
    0: dict(hips=(-.3, .25), body=(28, -6, 0), chest=(22, -14, 0), head=(-12, 10, 0), legR=(92, 104, 4, 5), legL=(0, 25, 4, 30),
            cR=(-2.0, 2.75, -.5), eR=(-.6, -.1, -.8), cL=(.75, 3.5, 1.45), eL=(.8, -.5, -.2), blade=(-.45, -.05, -.89), edge=(0, -1, 0)),
    2: dict(hips=(.12, .4), body=(74, -12, -10), chest=(34, -24, 0), head=(14, 10, 0), legR=(62, 78, 6, 35), legL=(2, 30, 6, 40),
            cR=(-2.25, 3.2, -.1), eR=(-.5, -.3, -.8), cL=(.95, 5.3, .75), eL=(.9, -.4, -.2), blade=(-.7, .1, -.7), edge=(0, -1, 0)),
    4: dict(hips=(-.5, .1), body=(116, -22, -26), chest=(48, -22, 0), head=(55, 0, 20), legR=(55, 45, 8, 40), legL=(25, 35, 10, 45),
            cR=(-2.3, 3.5, .5), eR=(-.5, -.5, -.6), cL=(.25, 4.3, 1.45), eL=(.8, -.6, .1), blade=(-.95, .15, -.3), edge=(0, -1, 0)),
    6: dict(hips=(-.6, .15), body=(204, -16, -14), chest=(52, -10, 0), head=(52, 0, 10), legR=(95, 65, 8, 35), legL=(70, 50, 10, 40),
            cR=(-2.25, 3.3, .7), eR=(-.5, -.5, -.6), cL=(0, 3.6, 1.45), eL=(.8, -.6, .2), blade=(-1, .15, .05), edge=(0, -1, 0)),
    8: dict(hips=(-1.2, 0), body=(278, -8, -4), chest=(50, -6, 0), head=(38, 0, 0), legR=(128, 115, 8, 15), legL=(118, 125, 10, 25),
            cR=(-2.2, 3.0, .75), eR=(-.5, -.6, -.5), cL=(0, 3.3, 1.35), eL=(.9, -.5, .2), blade=(-.9, .2, .4), edge=(0, -1, 0)),
    10: dict(hips=(-.85, .05), body=(356, -4, 0), chest=(38, 2, 0), head=(4, 0, 0), legR=(95, 105, 8, 0), legL=(50, 135, 8, 40),
             cR=(-2.15, 2.9, .6), eR=(-.6, -.6, -.5), cL=(1.0, 2.8, 1.35), eL=(.8, -.5, -.3), blade=(-.7, .05, .7), edge=(0, -1, 0)),
    12: dict(hips=(-.7, .05), body=(376, 0, 0), chest=(22, 6, 0), head=(-10, -4, 0), legR=(45, 70, 5, 0), legL=(22, 105, 6, 35),
             cR=(-2.1, 2.5, .5), eR=(-.6, -.3, -.8), cL=(1.75, 2.5, .2), eL=(.6, -.2, -.8), blade=(-.45, -.2, .87), edge=(0, -1, 0)),
    15: dict(hips=(-.25, 0), body=(372, 0, 0), chest=(14, 6, 0), head=(-4, -4, 0), legR=(-8, 22, 4, 20), legL=(66, 96, 5, 15),
             cR=(-2.1, 2.2, .15), eR=(-.6, -.2, -.8), cL=(1.8, 2.3, -.3), eL=(.6, -.2, -.8), blade=(-.35, -.3, .89), edge=(0, -1, -.3)),
}
ON_BODY = range(3, 9)                                               # the body lies on the floor: its lowest part sets the height


def travel(f):
    t = f / END; return DISTANCE * (START_SPEED * t + (1 - START_SPEED) * t * t)


# feet held on the ground the root covers: {frame: (side, x, z, heel)}
def held(k, x, first, z, heels): return {first + i: (k, x, z - travel(first + i) + travel(first), h) for i, h in enumerate(heels)}
PLANTED = [held("L", .5, 0, -.35, (40,)), held("R", -.5, 10, 1.35, (0, 0, 8, 25, 45, 62))]


def at(f):
    """The pose on any frame, by smooth curves that do not overshoot."""
    fs = sorted(K)
    if f in K: return K[f]
    i = max(j for j in range(len(fs) - 1) if fs[j] <= f); h = fs[i + 1] - fs[i]; t = (f - fs[i]) / h; out = {}
    for n in K[fs[0]]:
        col = [K[g][n] for g in fs]; vals = []
        for a in range(len(col[0])):
            def slope(j):
                if j in (0, len(fs) - 1): return 0.
                l = (col[j][a] - col[j - 1][a]) / (fs[j] - fs[j - 1]); r = (col[j + 1][a] - col[j][a]) / (fs[j + 1] - fs[j])
                return 0. if l * r <= 0 else 2 * l * r / (l + r)
            vals.append((2*t**3 - 3*t*t + 1) * col[i][a] + (t**3 - 2*t*t + t) * h * slope(i) + (3*t*t - 2*t**3) * col[i + 1][a] + (t**3 - t*t) * h * slope(i + 1))
        out[n] = tuple(vals)
    return out


def leg(hips, k, P):
    """Knee direction, ankle and the foot's turn in the world, from the angles of a free leg."""
    s = -1 if k == "R" else 1; thigh, bend, out, toes = P["leg" + k]; side = rot(0, 0, s * out)
    a, b = hips @ side @ rot(-thigh), hips @ side @ rot(bend - thigh)
    hip = hips @ V((s * .481, .035, 0)); knee = hip + a.to_3x3() @ V((0, -.845, 0)); ankle = knee + b.to_3x3() @ V((0, -.953, 0))
    return (knee - (hip + ankle) / 2), ankle, (b @ rot(toes)).to_3x3()


def key(arm, f, name=None, y=None):
    """Key one frame. y moves the body up or down; returns how far the lowest part of the body is over the floor."""
    P = at(f); pb = arm.pose.bones; g = f if name is None else name; hy, hz = P["hips"]; hy += y or 0; p, w, r = P["body"]
    c.key(arm, g, hips=(0, hy, hz, p, w, r), chest=P["chest"], head=P["head"])
    c.key(arm, g, cR=P["cR"], eR=P["eR"], cL=P["cL"], eL=P["eL"], sword=(P["blade"], P["edge"]))
    hips = Matrix.Translation((0, hy, hz)) @ rot(p, w, r); down = {k: (x, z, heel) for t in PLANTED for h, (k, x, z, heel) in t.items() if h == f}
    for k in "RL":
        bone, pole = pb["CTRL_Foot" + k], pb["POLE_Knee" + k]
        if k in down:
            x, z, heel = down[k]; turn = rot(heel).to_3x3(); ankle = V((x, c.FLOOR, z)) + V((0, 0, .5)) + turn @ V((0, .2405, -.5)); bend = V((0, 0, 1))
        else: bend, ankle, turn = leg(hips, k, P)
        e = turn.to_euler(c.ORDER, bone.rotation_euler) if f else turn.to_euler(c.ORDER)
        for b, loc in ((bone, ankle), (pole, (hips @ V((-.481 if k == "R" else .481, .035, 0)) + ankle) / 2 + bend.normalized() * 3)):
            b.location = loc - b.bone.head_local; b.keyframe_insert("location", frame=g, group=b.name)
        bone.rotation_euler = e; bone.keyframe_insert("rotation_euler", frame=g, group=bone.name)
    bpy.context.view_layer.update(); return lowest(arm)


def lowest(arm, parts=[n for n in checks.PARTS if not n.startswith("Right") or "L" in n[5:] or "Foot" in n]):
    """The lowest part over the floor. An arm that is rolled over may press in further than the rest."""
    inv = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))); base = bpy.data.objects["Armature"].matrix_world.inverted(); low = {}
    for n in parts:
        o = bpy.data.objects[n + "_Geo"]; b = arm.pose.bones[n]; m = b.matrix @ b.bone.matrix_local.inverted() @ base @ o.matrix_world
        low[n] = min((m @ v.co).y for v in o.data.vertices) - c.FLOOR + (.12 if "Arm" in n or "Hand" in n else 0)
    n = min(low, key=low.get); return low[n], n


def go(folder=None, frames=None, held_poses=False, cams=("REV_side", "REV_front", "REV_game"), size=(300, 260)):
    """Key the clip, or only its key poses a frame each, measure it and take pictures."""
    arm, sc = bpy.data.objects["Armature"], bpy.context.scene; name = "KEY_roll" if held_poses else "roll"
    swap.in_hand(); c.clip(arm, name, []); rows = sorted(K) if held_poses else range(END + 1); low = {}
    for i, f in enumerate(rows):
        under = key(arm, f, i); n = f in ON_BODY
        if n: under = key(arm, f, i, -under[0] - SINK)
        low[f] = (round(under[0], 2), under[1], round(arm.pose.bones["LowerTorso"].location.y, 2))
    c.smooth(arm); last = len(rows) - 1; sc.frame_start, sc.frame_end = 0, last
    sv.cameras(lambda f: 0, middle=(0, 0, .2))
    for n, at_, scale in (("front", (-9, -30, 7), 8.5), ("side", (-40, 0, 3), 8.5)):
        o = bpy.data.objects["REV_" + n]; o.data.ortho_scale = scale; o.location = at_; o.rotation_euler = (V((0, 0, -.2)) - o.location).to_track_quat("-Z", "Y").to_euler()
    found = checks.run(arm, 0, last)
    if held_poses: found = {k: v for k, v in found.items() if not k.startswith(("turn", "slide"))}
    if folder: sv.shoot(range(last + 1) if frames is None else frames, folder, cams, size)
    return dict(low=low, slip=slip(arm) if not held_poses else None, reach=c.reach(arm, 0, last), checks=found)


def slip(arm):
    """Studs each planted foot moves over the ground from one frame to the next, with the root's travel added."""
    out, was = {}, {}
    for f in range(END + 1):
        bpy.context.scene.frame_set(f)
        for t in PLANTED:
            if f not in t: continue
            s = c.SIDES[t[f][0]]; b = arm.pose.bones[s + "Foot"]; p = b.matrix @ b.bone.matrix_local.inverted() @ (b.bone.head_local + V((0, -.24, .5)))
            z = p.z + travel(f)
            if s in was: out[f"{s} {f}"] = round(z - was[s], 2)
            was[s] = z
    return out
