"""The sword's draw and sheathe (#216 batch 5). The order and weight of the sheathe follow a reference video the user gave: the arm
swings high, the blade tips over behind the back, lines up, pushes home, and the hand lets go and comes down by the side.
The draw is the same path the other way, faster. Only the right arm is exported, so the body keeps standing or running;
every place and direction here is on the chest, as if it stood at rest (x left, y up from the floor, z forward)."""
import bpy, math, os, sys
from mathutils import Matrix, Vector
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
    REACH = dict(cR=(-2.15, 3.7, .95), eR=(-.8, -.5, -.3))
    OVER = dict(cR=(-1.5, 4.95, .15), eR=(-.85, -.1, .5))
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
