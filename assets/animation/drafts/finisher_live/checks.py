"""Measures every frame of a live clip: floor, sword in the own body, arms and legs in the torso, elbows, sudden turns,
sliding feet. Worst value and frame per fault. Limits follow .claude/skills/blender-animation/scripts/style.py."""
import bpy, math
from mathutils import Vector, Matrix
import controls as c

PARTS = ["LowerTorso", "UpperTorso", "Head"] + [s + p for s in ("Left", "Right") for p in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot")]


def run(arm, first, last, planted=()):
    sc = bpy.context.scene; coll = arm.users_collection[0] if arm.name != "Armature" else None
    inv = c.Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))           # the rig file's rest, world to character
    box, pts = {}, {}
    for n in PARTS:
        o = bpy.data.objects[n + "_Geo"]; v = [inv @ (Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1))) @ (bpy.data.objects["Armature"].matrix_world.inverted() @ o.matrix_world @ x.co)) for x in o.data.vertices]
        lo, hi = (Vector(pick(p[i] for p in v) for i in range(3)) for pick in (min, max)); pts[n] = v
        box[n] = ((lo + hi) / 2, (hi - lo) / 2)
    grid = [Vector((x, y, z)) for x in (-.75, -.25, .25, .75) for y in (-.75, -.25, .25, .75) for z in (-.75, -.25, .25, .75)]
    sword = next(o for o in bpy.data.objects if o.type == "MESH" and "Sword_Preview" in o.name and o.constraints and o.constraints[0].target == arm)
    worst, was, foot = {}, {}, {}
    def note(what, value, f, limit):
        if value > limit:
            w = worst.get(what, (0, 0, [])); worst[what] = (max(w[0], value), f if value > w[0] else w[1], w[2] + [f])
    for f in range(first, last + 1):
        sc.frame_set(f); pb = arm.pose.bones; at = {n: pb[n].matrix @ pb[n].bone.matrix_local.inverted() for n in PARTS}
        back = {n: m.inverted() for n, m in at.items()}
        inside = lambda n, p, skin: all(abs((back[n] @ p - box[n][0])[i]) < box[n][1][i] - skin for i in range(3))
        for n in PARTS: note("floor " + n, c.FLOOR - min((at[n] @ p).y for p in pts[n]), f, .3 if "Lower" in n or "Upper" in n else .12)
        dep = sword.evaluated_get(bpy.context.evaluated_depsgraph_get()).matrix_world; W = arm.matrix_world.inverted() @ dep
        blade = [W @ sword.data.vertices[i].co for i in sword["blade"]]
        note("floor sword", c.FLOOR - min(p.y for p in blade), f, .05)
        for n in PARTS:
            if n not in ("RightHand", "RightLowerArm"): note("sword in " + n, sum(inside(n, p, .04) for p in blade) / len(blade), f, .0)
        for s in ("Left", "Right"):
            for p in ("UpperArm", "LowerArm", "Hand"):
                cloud = [at[s + p] @ (box[s + p][0] + Vector(a * b for a, b in zip(g, box[s + p][1]))) for g in grid]
                note("arm in body " + s + p, sum(any(inside(t, q, 0) for t in ("UpperTorso", "LowerTorso", "Head")) for q in cloud) / 64, f, .2)
            d = (at[s + "UpperArm"].inverted() @ at[s + "LowerArm"]).to_3x3() @ Vector((0, -1, 0)); bend = -math.atan2(d.z, -d.y)
            note("elbow backward " + s, math.degrees(bend), f, 1)
            knee = (at[s + "UpperLeg"].inverted() @ at[s + "LowerLeg"]).to_euler("XZY").x
            note("knee backward " + s, -math.degrees(knee), f, 1)
        for n in PARTS:
            q = pb[n].matrix.to_quaternion() if n in ("LowerTorso",) else (pb[n].parent.matrix.inverted() @ pb[n].matrix).to_quaternion()
            if n in was: a = math.degrees(was[n].rotation_difference(q).angle); note("turn " + n, min(a, 360 - a), f, 30)
            was[n] = q
        for k, s in c.SIDES.items():
            p = at[s + "Foot"] @ (pb[s + "Foot"].bone.head_local + Vector((0, -.24, .5)))
            if k in foot and p.y < c.FLOOR + .04 and foot[k].y < c.FLOOR + .04: note("slide " + s, math.hypot(p.x - foot[k].x, p.z - foot[k].z), f, .03)
            foot[k] = p
    def spans(fs):
        out = []
        for f in fs:
            if out and f - out[-1][1] <= 1: out[-1][1] = f
            else: out.append([f, f])
        return " ".join(f"{a}-{b}" for a, b in out)
    return {k: f"{v[0]:.2f} at {v[1]} ({spans(v[2])})" for k, v in worst.items()}
