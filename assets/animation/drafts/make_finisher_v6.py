"""Draft finisher, sixth version (issue #209), and death clip (issue #194): rebuilt from the developers' own reference
videos, following their poses and timing. Not approved, not published. The finisher: walk up, probing cut, flourish,
draw back, thrust, hold, pull straight back, flick to the shoulder, settle. The death: doubles over, stumbles, knees,
slumps, over onto its front.
blender -b --factory-startup rig_working.blend --python make_finisher_v6.py -- <skill scripts> <out.blend> <execute|executed|death>
30 fps. Hands are placed by where the fists are (x left, y up, z forward), so the stab and the pull are straight lines.
The roots do not move in the clips: the game walks the attacker WALK studs over the first WALK_END frames, eased as
AttackLogic.stepDistance does, and the walking feet follow that."""
import bpy, math, os, sys
ARGS = sys.argv[sys.argv.index("--") + 1:]; sys.dont_write_bytecode = True
sys.path[:0] = [ARGS[0], os.path.dirname(os.path.abspath(__file__))]
import make_combo_v1 as mc, combo_pose as c, make_sword_attack1_v3 as base
FPS = 30

# ============================== TUNING VALUES ==============================
END = 285
ENEMY_END, DEATH_END = 330, 105  # the enemy's clip outlasts the attacker's; a death outside a finisher
MOST_TURN = 18  # degrees a bone may turn in one frame before the frames round it are evened out
WALK, WALK_END = 3.0, 28        # studs, frames (Config/Finisher walk)
HIT, PULL = 129, 166             # the blade arrives; it starts out (Config/Finisher hitTime, pullTime)
WIPE_TURN = float(ARGS[3]) if len(ARGS) > 3 else 0  # degrees turned to the left for the wipe; 0, facing on, was chosen
LIFT = tuple(float(v) for v in ARGS[4:6]) if len(ARGS) > 5 else (.5, .6)
HEAD = 18                       # head pitch, the same all through: no nodding

def advance(f):
    t = max(0.0, min(1.0, f / WALK_END)); return WALK * t * t * (3 - 2 * t)

def pose(hips, chest, fist, blade, edge, left, footL, footR, elbowR=(-1, -.3, -.5), elbowL=(1, -.4, -.4), head=(0, 0)):
    """hips: up, forward, yaw. chest: pitch, yaw. head: yaw, roll. A foot: x, z, lift, heel, yaw."""
    return dict(hips=((base.HIP_X, hips[0], hips[1]), (4, hips[2], base.HIP_ROLL)), chest=(chest[0], chest[1], 0),
                head=(HEAD, *head), fist=fist, blade=blade, edge=edge, left=left, footL=footL, footR=footR,
                elbowR=elbowR, elbowL=elbowL)

def turned(P, angle):
    """The whole pose turned to the character's left by angle degrees, feet and all."""
    co, si = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    def spin(v): return (v[0] * co + v[2] * si, v[1], -v[0] * si + v[2] * co)
    def step(f): return (f[0] * co + f[1] * si, -f[0] * si + f[1] * co, f[2], f[3], f[4] + angle)
    at, (pitch, yaw, roll) = P["hips"]
    return {**P, "hips": (at, (pitch, yaw + angle, roll)), **{k: spin(P[k]) for k in ("fist", "blade", "edge", "left", "elbowR", "elbowL")},
            "footL": step(P["footL"]), "footR": step(P["footR"])}

# How far along each part is at an in-between: the hips lead, the chest follows, then the arms, the head last
OVERLAP = {"hips": 1.3, "chest": 1.1, "fist": .8, "blade": .8, "edge": .8, "elbowR": .9, "left": .7, "elbowL": .75,
           "head": .6, "footL": 1, "footR": 1}

def between(A, B, u, **arc):
    """An in-between at share u of the way from A to B. arc adds to a hand's place, so that it swings round, not straight."""
    def mix(a, b, share): return tuple(x + (y - x) * min(1.0, share) for x, y in zip(a, b))
    P = {k: mix(A[k], B[k], u * n) for k, n in OVERLAP.items() if k != "hips"}
    P["hips"] = tuple(mix(a, b, u * OVERLAP["hips"]) for a, b in zip(A["hips"], B["hips"]))
    for k, d in arc.items(): P[k] = tuple(x + y for x, y in zip(P[k], d))
    return P

def flow(keys, plan):
    """keys with an in-between added for each (frame, share, arcs), between the keys on either side of the frame."""
    at = dict(keys)
    for f, u, arc in plan:
        a = max(g for g in at if g < f and g in dict(keys)); b = min(g for g, _ in keys if g > f)
        at[f] = between(dict(keys)[a], dict(keys)[b], u, **arc)
    return sorted(at.items())

def foot(x, z, lift=0, heel=0, yaw=0): return (x, z, lift, heel, yaw)

# The attacker's fist and blade: idle, carried, drawn back, run through
LOW_BLADE, LOW_EDGE = (-.35, -.3, .89), (0, -.95, -.3)
STRAIGHT, FLAT = (0, 0, 1), (0, -1, 0)
IN = (-1.9, 3.15, 2.55)         # the fist with the blade through the chest
OUT = (-1.9, 3.15, .65)         # straight back from IN, the blade out

def walk(idle):
    """A slow, deliberate walk of three steps, one key a frame: planted feet stay where they are on the ground."""
    (xl, zl), (xr, zr) = idle["footL"][:2], idle["footR"][:2]
    steps = {"L": [(1, 11, zl, 1.55), (20, 28, 1.55, WALK + .55)], "R": [(10, 20, zr, 2.55), (24, 28, 2.55, WALK - .35)]}
    start = {"L": zl, "R": zr}
    keys = []
    for f in range(WALK_END + 1):
        feet = {}
        for s, x in (("L", xl), ("R", xr)):
            world, lift = start[s], 0
            for a, b, z0, z1 in steps[s]:
                if f >= b: world = z1
                elif f > a:
                    w = mc.smooth((f - a) / (b - a)); world = z0 + (z1 - z0) * w; lift = .28 * math.sin(math.pi * w)
            feet[s] = foot(x * .75, world - advance(f), lift, 0, 6 if s == "L" else -6)
        bob = math.sin(2 * math.pi * f / 19)
        sway = math.sin(math.pi * f / 9.5)
        keys.append((f, pose((-.3 + .05 * bob, 0, 5 * sway), (10, -5 * sway), (-1.6, 2.0, .25 - .12 * sway),
                             LOW_BLADE, LOW_EDGE, (1.5, 2.15, .1 + .3 * sway), feet["L"], feet["R"])))
    return keys

def execute(idle):
    keys = walk(idle)
    keys[0] = (0, {**idle, "head": (HEAD, *idle["head"][1:])})
    back = (-.25, .1, -.96)                # the blade carried behind, to its left
    def carry(f, fist, blade, left):       # the walk's legs with the arms of the video
        g, P = keys[f]
        keys[f] = (g, {**P, "fist": fist, "blade": blade, "edge": FLAT, "left": left,
                       "elbowR": (-1.3, -.7, -.5), "elbowL": (1.2, -.6, -.3)})
    for f in range(6, WALK_END + 1):
        u = mc.smooth(min(1, (f - 6) / 6)); w = mc.smooth(max(0, (f - 17) / 11))
        a = keys[f][1]
        mix = lambda p, q, s: tuple(x + (y - x) * s for x, y in zip(p, q))
        fist = mix(mix(a["fist"], (-2.05, 2.35, .85), u), (-1.0, 2.55, 2.0), w)
        blade = mix(mix(a["blade"], back, u), (.1, -.12, 1), w)
        left = mix(mix(a["left"], (1.0, 2.3, 1.2), u), (-.1, 2.35, 1.9), w)
        carry(f, fist, blade, left)
    stance_l, stance_r = foot(.75, .65, 0, 0, 5), foot(-.8, -.65, 0, 0, -25)
    lunge_l, lunge_r = foot(.75, 1.2, 0, 0, 0), foot(-.8, -.7, 0, 0, -30)
    def P(hips, chest, fist, blade, left, feet=(stance_l, stance_r), edge=FLAT, **kw):
        kw.setdefault("elbowR", (-1.3, -.6, -.3)); kw.setdefault("elbowL", (1.1, -.4, -.4))
        return pose((hips[0] * .45, *hips[1:]), chest, fist, blade, edge, left, feet[0], feet[1], **kw)  # upright, as in the video
    probe = P((-.5, .25, -8), (12, -2), (-.98, 2.56, 2.37), (.07, -.14, .98), (-.19, 2.35, 2.3),
              elbowR=(-1.59, -.84, -.09), elbowL=(1.02, -.58, -.61))
    drawn = P((-.4, -.05, -18), (8, -17), (-1.55, 2.69, 1.28), (.09, .12, 1), (-.45, 2.47, 1.35),
              elbowR=(-1.29, -.77, .03), elbowL=(1.28, .13, -.1))
    up = P((-.3, -.1, -16), (2, -2), (-.95, 2.95, 1.41), (.19, .95, .1), (-.2, 2.61, 1.66), edge=(-.27, .05, .77),
           elbowR=(-1.58, -.58, -.43), elbowL=(1.26, -.37, .07))
    tipped = P((-.3, -.1, -18), (2, -7), (-1.57, 2.95, 1.07), (.26, .85, -.41), (-.34, 2.71, 1.56), edge=(.37, 1, .7),
               elbowR=(-.65, -1.39, .29), elbowL=(1.22, -.13, .14))
    aim = P((-.45, 0, -20), (10, -14), (-1.3, 2.35, 1.7), (.06, -.18, 1), (-.4, 2.2, 1.6))
    wind = P((-.65, -.4, -30), (10, -24), (-1.85, 2.4, .2), STRAIGHT, (1.4, 2.4, 1.4), elbowR=(-1.4, -.5, -.6))
    deeper = P((-.75, -.5, -34), (12, -30), (-2.1, 2.4, .0), STRAIGHT, (1.5, 2.4, 1.4), elbowR=(-1.4, -.5, -.6))
    def run_through(down, forward, yaw, pitch, turn):
        return P((down, forward, yaw), (pitch, turn), IN, STRAIGHT, (1.7, 2.04, .49), (lunge_l, lunge_r),
                 elbowR=(-.85, -.92, .49), elbowL=(.2, -.39, -.65))
    stab = run_through(-.85, .5, 10, 14, -4)
    over = run_through(-.9, .55, 12, 16, -3)
    held = run_through(-.85, .5, 10, 14, -4)
    # Straight back along its own line, as in the video: only the fist's distance changes
    out = P((-.65, 0, -30), (15, -9), OUT, STRAIGHT, (1.6, 1.96, .89), (lunge_l, lunge_r),
            elbowR=(-.44, -.19, -1.36), elbowL=(1.27, .08, -.03))
    low = P((-.4, -.05, -22), (7, -8), (-2.04, 1.9, .19), (.55, .17, .74), (1.63, 2.11, 1.06), edge=(-.05, -1, -.26),
            elbowR=(-.63, -.72, -.02), elbowL=(1.38, -.71, -.34))
    flick = P((-.25, -.05, 4), (2, 10), (.15, 3.15, 1.25), (.05, 1, -.05), (1.9, 2.25, .5), edge=(0, 0, 1),
              elbowR=(-.8, -1, .3), elbowL=(1.3, -.5, -.5), head=(-10, 0))
    sweep = P((-.35, -.05, -20), (6, -20), (-2.35, 2.0, .35), (.3, .35, .9), (1.8, 2.15, .6), head=(-6, 0))
    rest = P((-.2, 0, -10), (5, -8), (-2.05, 1.9, .25), (-.35, -.3, -.85), (1.55, 2.0, .8), head=(-4, 0),
             edge=(0, -1, .35))
    up_l, up_r = foot(.75, .4, 0, 0, 5), foot(-.8, -.35, 0, 0, -15)
    for Q in (flick, sweep, rest): Q["footL"], Q["footR"] = up_l, up_r
    keys += [(39, probe), (43, probe), (52, drawn), (61, up), (70, tipped), (81, aim), (92, aim), (108, wind),
             (121, deeper), (HIT, stab), (HIT + 3, over), (HIT + 12, held), (PULL, held), (PULL + 6, out),
             (PULL + 14, low), (196, flick), (224, flick), (238, sweep), (250, sweep), (268, rest), (END, rest)]
    keys = sorted(keys, key=lambda k: k[0])
    return keys, keys

def limp(hips, chest, fist=(-2.1, 2.1, .45), left=(1.65, 2.0, .35), footL=(.5, .1), footR=(-.5, -.1),
         blade=(-.6, -.05, .8), head=(0, 0), heel=(0, 0)):
    """A slack pose. Feet are (x, z) on the floor."""
    return pose(hips, chest, fist, blade, (0, -1, -.15), left, foot(footL[0], footL[1], 0, heel[0], 6),
                foot(footR[0], footR[1], 0, heel[1], -6), elbowR=(-1, -.2, -.5), elbowL=(1, -.2, -.5), head=head)

def flat_out(at, up, forward, pitch, chest, feet, fist, left, roll):
    """Over forward onto the chest, round a place at z = at."""
    at += .2                                               # the knees are that far behind the place the fall is measured from
    P = limp((up, at + forward, -6), (chest, -4), fist, left, footL=(feet[0][0], at + feet[0][1]),
             footR=(feet[1][0], at + feet[1][1]), blade=(-.92, .12, .37), head=(0, roll), heel=(80, 80))
    P = {**P, "elbowR": (-1, .4, 0), "elbowL": (1, .4, 0)}
    return {**P, "hips": (P["hips"][0], (pitch, -6, P["hips"][1][2])), "head": (min(80, HEAD + pitch * .6), 0, roll)}

def collapse(times, at, xl, zl, xr, zr):
    """Knees, slump, over onto the front, lie: the end of both videos. times: knees, upright on them, slump, hands,
    down, still. at: where the knees come down."""
    knees_at, kneel_up, slumped, hands, downed, still = times
    kneel = [(xl + .2, zl + at + .1), (xr, zr + at - 1.0)]
    def on_knees(up, pitch, chest, fist_y, left_y, z, **kw):
        return limp((up, at, -4), (pitch, chest), (-2.3, fist_y, at + z), (1.5, left_y, at + z), kneel[0], kneel[1],
                    (-.65, .18, .74), **kw)
    knees = on_knees(-1.38, 16, -4, 1.5, 1.5, .7, head=(0, 6), heel=(9, 55))
    upright = on_knees(-1.3, -4, -8, 1.7, 1.8, .5, head=(12, 14), heel=(9, 55))
    slump = on_knees(-1.5, 34, -4, 1.3, 1.0, 1.2, head=(0, 8), heel=(13, 55))
    feet = [(xl + .1, -1.1), (xr - .1, -1.25)]
    tip = flat_out(at, -1.65, .25, 40, 22, [(feet[0][0], -1.0), (feet[1][0], -1.15)], (-2.95, .95, at + 1.45),
                   (1.7, .6, at + 1.5), 16)
    down = flat_out(at, -2.0, .45, 84, 6, feet, (-3.0, .6, at + 1.3), (2.1, .35, at + 1.7), 30)
    bounce = {**down, "hips": ((down["hips"][0][0], down["hips"][0][1] + .1, down["hips"][0][2]), down["hips"][1])}
    return [(knees_at, knees), (kneel_up, upright), (slumped, slump), (hands, tip), (downed, down),
            (downed + 4, bounce), (still, down)]

def death(idle):
    (xl, zl), (xr, zr) = idle["footL"][:2], idle["footR"][:2]
    L, R = lambda dx, dz: (xl + dx, zl + dz), lambda dx, dz: (xr + dx, zr + dz)
    start = {**idle, "head": (HEAD, *idle["head"][1:])}
    low = (-.85, -.38, -.1)
    keys = [(0, start),
            # struck: curls forward over it
            (12, limp((-.35, -.15, -8), (24, -10), (-2.2, 1.9, .6), (1.3, 2.1, .7), L(0, 0), R(0, -.4), low, head=(8, 8))),
            # doubled over, stumbling back a step
            (25, limp((-.7, -.55, -12), (44, -6), (-2.1, 1.7, .7), (1.1, 1.7, 1.0), L(0, 0), R(-.2, -1.1), low, head=(-6, -8))),
            # comes up, swaying
            (36, limp((-.3, -.6, 10), (10, 10), (-2.5, 2.1, .1), (2.1, 2.1, .2), L(.2, -.35), R(-.2, -1.1), low, head=(-14, 14))),
            # the knees start to go
            (43, limp((-.9, -.75, 6), (6, 4), (-2.4, 1.9, .2), (2.0, 1.9, .2), L(.2, -.5), R(-.1, -1.4), low,
                      head=(8, 10), heel=(15, 45)))]
    keys += collapse((52, 58, 69, 79, 88, DEATH_END), -1.0, xl, zl, xr, zr)
    return keys, keys

def executed(idle):
    (xl, zl), (xr, zr) = idle["footL"][:2], idle["footR"][:2]
    def held(hips, chest, fist=(-2.1, 2.1, .45), left=(1.65, 2.0, .35), footL=foot(xl, zl, 0, 0, 6),
             footR=foot(xr, zr, 0, 0, -6), blade=(-.6, -.05, .8), head=(0, 0)):
        return pose(hips, chest, fist, blade, (0, -1, -.15), left, footL, footR, elbowR=(-1, -.2, -.5),
                    elbowL=(1, -.2, -.5), head=head)
    step = foot(xr, zr - .55, 0, 0, -10)
    wide = foot(xr, zr - .9, 0, 0, -25)
    low = (-.85, -.38, -.1)
    stand = held((-.3, -.05, 0), (9, 0))
    breathe = held((-.38, -.1, 3), (13, 3), head=(0, 4))
    # The first cut: reels half round to its right, both arms flung out
    flung = held((-.35, -.35, -38), (8, -30), (-2.9, 2.5, -.4), (2.2, 2.5, 1.0), footR=wide, blade=low, head=(-18, 8))
    reeling = held((-.55, -.4, -46), (24, -26), (-2.7, 2.0, -.3), (1.2, 1.9, 1.3), footR=wide, blade=low, head=(-6, -10))
    back = held((-.45, -.25, -4), (18, -4), (-2.3, 1.9, .5), (1.4, 2.1, .9), footR=step)
    brace = held((-.5, -.25, 6), (20, 8), (-2.45, 2.0, .45), (1.8, 2.0, .8), footR=step, head=(-8, -6))
    # The thrust: doubles over the blade, the left hand to the belly, and stays so
    belly = (.15, 2.15, 1.0)
    struck = held((-.55, -.55, 0), (38, 4), (-2.3, 2.0, .3), belly, footR=step, blade=low, head=(-4, 6))
    hung = held((-.65, -.5, -3), (44, 0), (-2.25, 1.85, .35), (.2, 2.0, 1.1), footR=step, blade=low, head=(0, -6))
    # The pull: comes upright, hand still on the wound
    upright = held((-.2, -.75, 6), (-6, 8), (-2.4, 2.2, .1), (.35, 2.5, .4), footR=step, blade=low, head=(10, 8))
    curl = held((-.4, -.8, 2), (18, 2), (-2.3, 1.95, .2), (.2, 2.35, .6), footR=step, blade=low, head=(0, -4))
    bent = held((-.65, -.85, -2), (38, -2), (-2.25, 1.75, .35), (.15, 2.05, .9), footR=step, blade=low, head=(0, 6))
    deep = held((-.7, -.95, 0), (40, 0), (-2.25, 1.6, .35), (.15, 1.9, .9), footR=step, blade=low, head=(4, -4))
    keys = [(0, stand), (18, breathe), (38, stand), (46, flung), (57, reeling), (75, back), (92, brace), (112, back),
            (HIT - 2, brace), (HIT + 4, struck), (148, hung), (PULL, hung), (PULL + 9, upright), (194, curl),
            (226, bent), (262, deep), (272, held((-.75, -1.0, 0), (38, 0), (-2.25, 1.6, .35), (.15, 1.9, .9), footR=foot(xr, zr - 1.7, 0, 30, -10), blade=low))]
    keys += collapse((282, 286, 292, 301, 310, ENEMY_END), -1.2, xl, zl, xr, zr)
    return keys, keys
# ===========================================================================

VECTORS = (("hips", 0), ("hips", 1))
SHAPE = (("chest", 3), ("head", 3), ("fist", 3), ("left", 3), ("blade", 3), ("edge", 3), ("elbowR", 3), ("elbowL", 3),
         ("footL", 5), ("footR", 5))

def flat(P): return [*P["hips"][0], *P["hips"][1], *(x for k, _ in SHAPE for x in P[k])]

def unflat(v):
    P, i = {"hips": (tuple(v[0:3]), tuple(v[3:6]))}, 6
    for k, n in SHAPE: P[k] = tuple(v[i:i + n]); i += n
    return P

def sample(keys, f, lifting=WALK_END):
    """Flows through the keys, still only where a value turns back or holds, so a straight line stays straight."""
    ks = [(g, flat(P)) for g, P in keys]
    i = max(j for j in range(len(ks) - 1) if ks[j][0] <= f or j == 0); (fa, a), (fb, b) = ks[i], ks[i + 1]
    def slope(j, k):
        if j in (0, len(ks) - 1): return 0.
        l = (ks[j][1][k] - ks[j - 1][1][k]) / (ks[j][0] - ks[j - 1][0])
        r = (ks[j + 1][1][k] - ks[j][1][k]) / (ks[j + 1][0] - ks[j][0])
        return 0. if l * r <= 1e-12 else 2 * l * r / (l + r)
    h = fb - fa; t = (f - fa) / h
    P = unflat([(2*t**3 - 3*t*t + 1) * a[k] + (t**3 - 2*t*t + t) * h * slope(i, k) + (3*t*t - 2*t**3) * b[k]
                + (t**3 - t*t) * h * slope(i + 1, k) for k in range(len(a))])
    for s in "LR":                                                      # a step after the walk leaves the ground
        k = "foot" + s; A, B = keys[i][1][k], keys[i + 1][1][k]
        if fa >= lifting and math.dist(A[:2], B[:2]) > .15:
            q = list(P[k]); q[2] += .2 * math.sin(math.pi * t); P[k] = tuple(q)
    return P

def even_out(frames, turns):
    """Where a bone turns more than MOST_TURN in one frame (the arm solver changing its mind), averages it with its
    neighbours until it does not."""
    from mathutils import Quaternion
    def run(get, put, count):
        seq = [get(f) for f in range(count)]
        for a, b in zip(seq, seq[1:]): b.make_compatible(a)
        for _ in range(60):
            fast = {f for f in range(count - 1) if not (PULL <= f <= PULL + 6) and math.degrees(seq[f].rotation_difference(seq[f + 1]).angle % (2 * math.pi)) > MOST_TURN}
            if not fast: break
            near = {g for f in fast for g in range(f - 1, f + 3) if 0 < g < count - 1 and not (PULL <= g <= PULL + 6)}
            new = {g: Quaternion([(seq[g - 1][k] + 2 * seq[g][k] + seq[g + 1][k]) / 4 for k in range(4)]).normalized() for g in near}
            for g, q in new.items(): seq[g] = q
        for f, q in enumerate(seq): put(f, q)
    for name in frames[0]:
        run(lambda f: frames[f][name][1].copy(), lambda f, q: frames[f].__setitem__(name, (frames[f][name][0], q)), len(frames))
    run(lambda f: Quaternion(turns[4 * f:4 * f + 4]), lambda f, q: turns.__setitem__(slice(4 * f, 4 * f + 4), list(q)), len(frames))

def main(out, clip):
    base.clean(); idle = mc.idle()
    stride, keys = {"execute": execute, "executed": executed, "death": death}[clip](idle)
    end = {"execute": END, "executed": ENEMY_END, "death": DEATH_END}[clip]
    lifting = 0 if clip == "death" else WALK_END  # from where a step lifts the foot
    stride = sorted(dict(stride).items())
    sc = bpy.context.scene; sc.render.fps, sc.render.fps_base = FPS, 1.0; sc.frame_start, sc.frame_end = 0, end
    blade = c.Sword(); near, frames, turns = {}, [], []
    for f in range(end + 1):
        P = sample(keys, f, lifting)
        if clip == "execute" and f < 10:                                     # out of the idle pose, not a jump
            u = mc.smooth(f / 10)
            P = unflat([a + (b - a) * u for a, b in zip(flat({**idle, "head": (HEAD, *idle["head"][1:])}), flat(P))])
        steps = sample(stride, f, lifting); P["footL"], P["footR"] = steps["footL"], steps["footR"]   # one lift for each step
        notes = [n for n in c.apply(P, blade, near) if "turned" not in n]
        if notes: print("NOTE", clip, f, notes, flush=True)
        frames.append({p.name: (p.location.copy(), p.rotation_quaternion.copy()) for p in c.arm.pose.bones if p.name in mc.BONES})
        turns += list(blade.turn)
    bpy.data.objects.remove(blade.o)
    even_out(frames, turns)
    c.arm.animation_data_create().action = bpy.data.actions.new(os.path.splitext(os.path.basename(out))[0]); last = {}
    for f, bones in enumerate(frames):
        for name, (loc, q) in bones.items():
            pb = c.arm.pose.bones[name]
            if name in last: q.make_compatible(last[name])
            last[name] = q; pb.rotation_quaternion = q; pb.keyframe_insert("rotation_quaternion", frame=f, group=name)
            if name in base.MOVING: pb.location = loc; pb.keyframe_insert("location", frame=f, group=name)
    for fc in mc.fcurves(c.arm.animation_data.action):
        for p in fc.keyframe_points: p.interpolation = "LINEAR"
    sc["sword"] = True; sc["sword_turn"] = turns
    if clip == "execute": sc["intent"] = f"{HIT}:sword seen;{PULL + 6}:sword seen"
    if clip == "execute": sc["advance"] = [advance(f) for f in range(END + 1)]
    sc.frame_set(0); bpy.ops.wm.save_as_mainfile(filepath=out)

main(os.path.abspath(ARGS[1]), ARGS[2])
