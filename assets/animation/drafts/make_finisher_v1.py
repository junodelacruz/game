"""Draft finisher (issue #167): the player's execution and what the enemy does under it. Not approved, not published.
blender -b --factory-startup rig_working.blend --python make_finisher_v1.py -- <skill scripts> <out.blend> <execute|executed>
Both are full body, 30 fps, 45 frames, and start from the sword idle. The blade arrives on frame 16 (Config/Finisher
hitTime). The two stand face to face, DISTANCE studs apart, and neither root moves."""
import bpy, math, os, sys
ARGS = sys.argv[sys.argv.index("--") + 1:]; sys.dont_write_bytecode = True
sys.path[:0] = [ARGS[0], os.path.dirname(os.path.abspath(__file__))]
import make_combo_v1 as mc, combo_pose as c, make_sword_attack1_v3 as base
FPS = 30

# ============================== TUNING VALUES ==============================
END = 45
HIT = 16          # the blade arrives
def add(a, b): return tuple(i + j for i, j in zip(a, b))

def terms(P):
    """Both arms as directions from their shoulders, so a changed pose keeps them attached to the body."""
    c.solve(P); Q = {k: v for k, v in P.items() if k not in ("fist", "left", "both", "arm")}; Q.update(c.solve.last); return Q

def clips(i):
    """{name: keys}. A key is (frame, pose, how it is reached): "slow" eases both ends, "snap" arrives fast and stops
    softly, "drift" keeps a constant speed."""
    fl, fr = i["footL"], i["footR"]
    step = lambda f, z, x=0: (f[0] + x, f[1] + z, *f[2:])
    def on(P, hips=(0, 0, 0), turn=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), **rest):
        (x, y, z), t = P["hips"]
        return {**P, "hips": ((x, y + hips[1], z + hips[2]), add(t, turn)), "chest": add(P["chest"], chest),
                "head": add(P["head"], head), **rest}
    def two(hips, turn, chest, cyaw, fist, blade, edge, elbowR, elbowL, footL, footR, head=12):
        """A two-handed pose."""
        return terms(dict(hips=((base.HIP_X, *hips), (4, turn, base.HIP_ROLL)), chest=(chest, cyaw, 0), head=(head, 0, 0),
                          footL=footL, footR=footR, fist=fist, blade=blade, edge=edge, elbowR=elbowR, elbowL=elbowL,
                          both=True))
    back_l, back_r = step(fl, .35), step(fr, -.55)
    # Arms and blade found by a search for the same poses with the sword out of the body
    def found(arm, share, blade, edge, elbowR, elbowL):
        return dict(arm=(arm, share), blade=blade, edge=edge, elbowR=elbowR, elbowL=elbowL)
    # ---- the player: raise the sword to the shoulder, drive it through the chest, hold, rip it out, flick it off
    high = two((-.25, -.4), -34, -6, -30, (-1.05, 3.75, .25), (.2, -.16, .97), (0, -1, -.15), (-1, .1, -.5), (.6, -.6, .8),
               back_l, back_r)
    high = {**high, **found((-.38, -.21, .8), .87, (-.04, -.02, 1.0), (.47, -1.01, -.52), (-.63, .37, -.45),
                           (.77, -.57, .28))}
    thrust = two((-.72, .62), 10, 22, 8, (-.2, 2.9, 2.35), (.06, -.07, 1), (0, -1, -.05), (-1, -.6, -.2), (1, -.7, -.1),
                 step(fl, 1.35), step(fr, -.6), head=8)
    thrust = {**thrust, **found((.63, -.12, 1.03), .51, (-.01, -.08, .93), (-.07, -1.21, .3), (-.73, -.74, .34),
                               (.96, -1.44, -.71))}
    deeper = on(thrust, hips=(0, -.07, .12), chest=(4, 3, 0))
    twist = on(deeper, turn=(0, 7, 0), chest=(0, 8, 0), blade=(.05, -.08, 1), edge=(-1, -.2, .05))
    rip = two((-.4, -.05), -30, 4, -34, (-1.25, 2.85, 1.05), (-.35, .05, .93), (-.9, -.2, -.35), (-1, -.4, -.5), (.5, -.9, .8),
              step(fl, .7), step(fr, -.6))
    def one(P, way, share, blade, edge, free):
        return {**P, "arm": (way, share), "blade": blade, "edge": edge, "armL": (free, .85), "hold": (0, c.POMMEL)}
    flick = one(on(i, hips=(0, -.3, -.1), turn=(0, -8, 0), chest=(8, -14, 0), footL=step(fl, .35)),
                (-.85, -.5, .25), .95, (-.75, -.6, .3), (0, -.45, -.9), (.85, -.35, .3))
    execute = [(0, i, "slow"), (9, high, "slow"), (13, on(high, hips=(0, -.03, -.08), chest=(-3, -4, 0)),
               "drift"), (HIT, thrust, "snap"), (19, deeper, "drift"), (26, deeper, "drift"), (29, twist, "slow"),
               (33, rip, "snap"), (37, flick, "snap"), (39, flick, "slow"), (END, i, "slow")]
    # ---- the enemy: reeling, run through, hung on the blade, then down on its knees as it comes out
    def limp(P, right=(-.5, -.85, .15), left=(.5, -.85, .15), blade=(-.5, -.05, .85)):
        return {**P, "arm": (right, .93), "armL": (left, .93), "blade": blade, "edge": (0, -1, -.06),
                "hold": (0, c.POMMEL)}
    reel = limp(on(i, hips=(0, -.35, -.1), turn=(0, 6, 0), chest=(20, 8, 4), head=(16, 0, 6)))
    sway = limp(on(i, hips=(0, -.4, -.15), turn=(0, -6, 0), chest=(14, -8, -4), head=(8, 0, -6)))
    struck = limp(on(i, hips=(0, -.3, -.35), chest=(-22, 0, 0), head=(-30, 0, 0), footR=step(fr, -.45)),
                  (-.9, -.3, .3), (.9, -.3, .3), (-.4, -.3, .87))
    hang = on(struck, hips=(0, -.1, -.06), chest=(5, 0, 0), head=(9, 0, 0))
    hook = on(hang, turn=(0, -6, 0), chest=(6, -6, 0), head=(6, 0, 0))
    kneel = lambda f, z: (f[0], f[1] + z, 0, 55, f[4])
    drawn = limp(on(i, hips=(0, -.65, .15), chest=(24, -6, 0), head=(20, 0, 0), footR=step(fr, -.8)))
    knees = limp(on(i, hips=(0, -1.35, .05), chest=(22, -4, 5), head=(28, 0, 8), footL=step(fl, -.15), footR=kneel(fr, -1.15)),
                 (-.55, -.8, .25), (.55, -.8, .25), (-.7, .45, .55))
    slump = on(knees, hips=(0, -.12, 0), chest=(16, 0, 6), head=(14, 0, 8), blade=(-.8, .55, .25))
    executed = [(0, reel, "slow"), (7, sway, "slow"), (14, reel, "slow"), (HIT - 1, reel, "drift"), (HIT + 2, struck, "snap"),
                (26, hang, "drift"), (29, hook, "slow"), (33, drawn, "snap"), (40, knees, "slow"), (END, slump, "slow")]
    return {"execute": execute, "executed": executed}
# ===========================================================================

def ease(how, x): return mc.smooth(x) if how == "slow" else 1 - (1 - x) ** 2 if how == "snap" else x

def blend(a, b, w, lift):
    """One pose part of the way from a to b."""
    P = {k: mc.mix(a[k], b[k], w) for k in ("hips", "chest", "head")}
    for s in "LR":
        fa, fb = a["foot" + s], b["foot" + s]; q = list(mc.mix(fa, fb, w))
        if math.dist(fa[:2], fb[:2]) > .15: q[2] += .18 * math.sin(math.pi * lift)      # a step leaves the ground
        P["foot" + s] = tuple(q)
    for k in ("arm", "armL"): P[k] = (mc.swing(a[k][0], b[k][0], w), min(1.0, mc.mix(a[k][1], b[k][1], w)))
    for k in ("elbowR", "elbowL"): P[k] = mc.swing(a[k], b[k], w)
    P["hold"] = (max(0, min(1, mc.mix(a["hold"][0], b["hold"][0], w))), mc.mix(a["hold"][1], b["hold"][1], w))
    P["round"] = True                           # a hand reaching for the handle goes around the front of the body
    P["blade"], P["edge"] = mc.aim((a["blade"], a["edge"]), (b["blade"], b["edge"]), w)
    return P

def main(out, clip):
    base.clean(); idle = mc.terms(mc.idle())
    keys = clips(idle)[clip]
    sc = bpy.context.scene; sc.render.fps, sc.render.fps_base = FPS, 1.0; sc.frame_start, sc.frame_end = 0, END
    blade = c.Sword(); near, frames, turns = {}, [], []
    for f in range(END + 1):
        k = next(i for i in range(1, len(keys)) if f <= keys[i][0]); (fa, a, _), (fb, b, how) = keys[k - 1], keys[k]
        x = (f - fa) / (fb - fa); P = blend(a, b, ease(how, x), x)
        notes = [n for n in c.apply(P, blade, near) if "turned" not in n]
        if notes: print("NOTE", clip, f, notes, flush=True)
        frames.append({p.name: (p.location.copy(), p.rotation_quaternion.copy()) for p in c.arm.pose.bones if p.name in mc.BONES})
        turns += list(blade.turn)
    bpy.data.objects.remove(blade.o)
    c.arm.animation_data_create().action = bpy.data.actions.new(os.path.splitext(os.path.basename(out))[0]); last = {}
    for f, bones in enumerate(frames):
        for name, (loc, q) in bones.items():
            pb = c.arm.pose.bones[name]
            if name in last: q.make_compatible(last[name])
            last[name] = q; pb.rotation_quaternion = q; pb.keyframe_insert("rotation_quaternion", frame=f, group=name)
            if name in base.MOVING: pb.location = loc; pb.keyframe_insert("location", frame=f, group=name)
    for fc in mc.fcurves(c.arm.animation_data.action):
        for p in fc.keyframe_points: p.interpolation = "LINEAR"
    sc["sword"] = True; sc["sword_turn"] = turns; sc["two_hands"] = clip == "execute"
    sc.frame_set(0); bpy.ops.wm.save_as_mainfile(filepath=out)

main(os.path.abspath(ARGS[1]), ARGS[2])
