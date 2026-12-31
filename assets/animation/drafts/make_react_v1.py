"""Draft guard, parry, block and hit reactions (issues #86 and #115). Not approved, not published.
blender -b --factory-startup rig_working.blend --python make_react_v1.py -- <skill scripts> <out.blend> <clip>
Every clip is full body and starts from the sword idle or the guard. make_enemy_swing_v1.py takes the legs out of one,
to play it over the run. 30 fps."""
import bpy, math, os, sys
ARGS = sys.argv[sys.argv.index("--") + 1:]; sys.dont_write_bytecode = True
sys.path[:0] = [ARGS[0], os.path.dirname(os.path.abspath(__file__))]
import make_combo_v1 as mc, combo_pose as c, make_sword_attack1_v3 as base
from mathutils import Vector as V
FPS = 30

# ============================== TUNING VALUES ==============================
# The guard: left foot forward, knees bent, the hilt in front of the belly, the blade slanting up and to the left.
# Both hands are on the handle. These arm positions were searched for: most others push a box arm through the sword.
GUARD = dict(hips=((base.HIP_X, -.42, -.05), (4, -12, base.HIP_ROLL)), chest=(8, -4, 0), head=(14, 0, 0),
             footL=(.7, .65, 0, 0, 8), footR=(-.7, -.6, 0, 0, -32), fist=(-.17, 2.69, 1.51), blade=(.46, .84, .29),
             edge=(-.45, .51, -.74), elbowR=(-1.98, .02, .14), elbowL=(2.68, .7, -.7), both=True)
# The other two-handed poses, as changes to the guard: hips yaw, chest pitch and yaw, and the arms
def held(yaw, pitch, cyaw, fist, blade, edge, elbowR, elbowL):
    return {**GUARD, "hips": ((base.HIP_X, -.42, -.05), (4, yaw, base.HIP_ROLL)), "chest": (pitch, cyaw, 0), "fist": fist,
            "blade": blade, "edge": edge, "elbowR": elbowR, "elbowL": elbowL}
LOAD = held(-16, 8, -18, (-.49, 2.75, 1.42), (.44, .88, .17), (-.08, -.15, .99), (-1.15, .24, -.03), (.63, -1.59, .99))
BEAT = held(2, -4, 7, (-.13, 3.2, 1.63), (.04, .91, .41), (-.78, -.23, .58), (-1.58, .33, -.92), (.82, -1.04, 2.54))
THROUGH = held(8, -5, 14, (-.32, 3.49, 1.58), (-.34, .85, .42), (.94, .29, .17), (-.34, -.37, .27), (-.32, -.1, 1.66))
JOLT = held(-17, -2, -16, (-.41, 2.8, 1.26), (.49, .87, -.03), (-.31, .15, -.94), (-.78, .47, 1.41), (1.01, -1.24, .81))

def clips(idle, guard):
    """{name: (keys, ...)}. A key is (frame, pose, how it is reached): "slow" eases both ends, "snap" arrives fast and
    stops softly, "drift" keeps a constant speed."""
    def on(P, hips=(0, 0, 0), turn=(0, 0, 0), chest=(0, 0, 0), head=(0, 0, 0), **rest):
        """P, moved by these amounts. Anything else given replaces P's."""
        (x, y, z), t = P["hips"]; add = lambda a, b: tuple(i + j for i, j in zip(a, b))
        return {**P, "hips": ((x, y + hips[1], z + hips[2]), add(t, turn)), "chest": add(P["chest"], chest),
                "head": add(P["head"], head), **rest}
    def sword(P, way, share, blade, edge, **rest):
        return {**P, "arm": (way, share), "blade": blade, "edge": edge, **rest}
    g, i = guard, idle
    fl, fr = i["footL"], i["footR"]
    back = lambda f, d, x=0: (f[0] + x, f[1] - d, *f[2:])          # a step back
    # ---- guard (#86)
    breathe = on(g, hips=(0, -.035, 0), chest=(1.5, 0, 0))
    out = {
        "guard_hold": [(0, g, "slow"), (24, breathe, "slow"), (48, g, "slow")],
        "guard_raise": [(0, i, "slow"),
                        (3, sword(on(i, hips=(0, -.25, 0), chest=(-4, -4, 0)), (-.2, -.35, .92), .9, (.05, .3, .95), (0, -.95, .3),
                                  armL=(mc.swing(i["armL"][0], g["armL"][0], .5), .95), hold=(0, c.POMMEL)), "snap"),
                        (7, g, "slow")],
    }
    # ---- parry: a short load, the blade beats up and across by frame 3 and stays there to frame 6 (0.2 s)
    load, beat, through = terms(LOAD), terms(BEAT), terms(THROUGH)
    out["parry"] = [(0, g, "slow"), (1, load, "snap"), (3, beat, "snap"), (6, through, "drift"), (9, through, "slow"),
                    (16, g, "slow")]
    # ---- a blocked blow: the guard is driven back and recovers
    jolt = on(terms(JOLT), hips=(0, -.12, -.25))
    out["block_hit"] = [(0, g, "slow"), (2, jolt, "snap"), (4, on(jolt, hips=(0, -.02, 0)), "drift"), (9, g, "slow")]
    # ---- hit reactions, from the sword idle. The enemy's flinch is 0.3 s, so the light ones are 9 frames
    free = lambda way, share: {"armL": (way, share), "hold": (0, c.POMMEL)}
    front = sword(on(i, hips=(0, -.22, -.5), turn=(0, -8, 0), chest=(-24, -10, 0), head=(-4, 0, 0), footR=back(fr, .5),
                     footL=back(fl, .1)), (-.9, -.35, .15), .9, (-.5, -.45, .74), (0, -.85, -.52), **free((.85, -.15, .4), .85))
    out["flinch_front"] = [(0, i, "slow"), (2, front, "snap"), (4, on(front, hips=(0, -.04, -.05)), "drift"), (9, i, "slow")]
    for name, s in (("flinch_left", 1), ("flinch_right", -1)):     # struck from the character's left or right
        side = sword(on(i, hips=(0, -.2, -.22), turn=(0, -24 * s, 0), chest=(-10, -28 * s, 9 * s), head=(-2, -14 * s, 0),
                        **{("footR" if s > 0 else "footL"): back(fr if s > 0 else fl, .15, -.4 * s)}),
                     (-.85, -.4, .3), .9, (-.55, -.4, .73), (0, -.85, -.52), **free((.9, -.2, .2), .85))
        out[name] = [(0, i, "slow"), (2, side, "snap"), (4, on(side, chest=(0, -3 * s, 0)), "drift"), (9, i, "slow")]
    reel = sword(on(front, hips=(0, -.2, -.28), turn=(0, -12, 0), chest=(-8, -10, 0), footR=back(fr, .95),
                    footL=back(fl, .2)), (-.95, -.2, -.2), .95, (-.7, -.5, .5), (0, -.7, -.7), **free((.95, .1, -.1), .9))
    low = sword(on(i, hips=(0, -.55, -.55), chest=(16, -8, 0), head=(0, 0, 0), footR=back(fr, .95), footL=back(fl, .2)),
                (-.55, -.7, .45), .9, (-.3, -.35, .89), (0, -.93, -.37), **free((.5, -.75, .45), .85))
    out["stagger"] = [(0, i, "slow"), (3, reel, "snap"), (7, on(reel, hips=(0, -.08, -.05)), "drift"), (12, low, "slow"),
                      (18, i, "slow")]
    # ---- parried: the attacker's blade is thrown up and back, leaving them open
    open_ = sword(on(i, hips=(0, -.15, -.35), turn=(0, -28, 0), chest=(-18, -22, 0), head=(-3, 0, 0), footR=back(fr, .6)),
                  (-.75, .65, -.1), .88, (-.45, .7, -.55), (-.3, .55, .78), **free((.9, .05, .35), .9))
    out["parried"] = [(0, i, "slow"), (3, open_, "snap"), (10, on(open_, hips=(0, -.1, -.05), chest=(-3, -4, 0)), "drift"),
                      (18, i, "slow")]
    return out
# ===========================================================================

def ease(how, x): return mc.smooth(x) if how == "slow" else 1 - (1 - x) ** 2 if how == "snap" else x

def blend(a, b, w, f_lift):
    """One pose part of the way from a to b."""
    P = {k: mc.mix(a[k], b[k], w) for k in ("hips", "chest", "head")}
    for s in "LR":
        fa, fb = a["foot" + s], b["foot" + s]; q = list(mc.mix(fa, fb, w))
        if math.dist(fa[:2], fb[:2]) > .15: q[2] += .18 * math.sin(math.pi * f_lift)        # a step leaves the ground
        P["foot" + s] = tuple(q)
    for k in ("arm", "armL"): P[k] = (mc.swing(a[k][0], b[k][0], w), min(1.0, mc.mix(a[k][1], b[k][1], w)))
    for k in ("elbowR", "elbowL"): P[k] = mc.swing(a[k], b[k], w)
    P["hold"] = (max(0, min(1, mc.mix(a["hold"][0], b["hold"][0], w))), mc.mix(a["hold"][1], b["hold"][1], w))
    P["blade"], P["edge"] = mc.aim((a["blade"], a["edge"]), (b["blade"], b["edge"]), w)
    return P

def terms(P):
    """Both arms as directions from their shoulders, so a changed pose keeps them attached to the body."""
    c.solve(P); Q = {k: v for k, v in P.items() if k not in ("fist", "left", "both", "arm")}; Q.update(c.solve.last); return Q

def main(out, clip):
    base.clean(); idle = mc.terms(mc.idle()); base.clean(); guard = terms(GUARD)
    keys = clips(idle, guard)[clip]; end = keys[-1][0]
    sc = bpy.context.scene; sc.render.fps, sc.render.fps_base = FPS, 1.0; sc.frame_start, sc.frame_end = 0, end
    blade = c.Sword(); near, frames, turns = {}, [], []
    for f in range(end + 1):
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
    sc["sword"] = True; sc["sword_turn"] = turns; sc["two_hands"] = clip.startswith(("guard", "parry", "block"))
    if clip == "guard_hold": sc["run_cycle"] = end                     # exported as a looping clip
    sc.frame_set(0); bpy.ops.wm.save_as_mainfile(filepath=out)

main(os.path.abspath(ARGS[1]), ARGS[2])
