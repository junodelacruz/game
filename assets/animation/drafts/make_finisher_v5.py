"""Draft finisher, fifth version (issue #209), and the death clip (issue #194): v4 without one-frame pops; the enemy
stays up after the pull, staggers around and collapses. Not approved, not published: walk up, wind up, stab straight into the chest, hold, pull straight
back out along the blade, wipe the blade on the left sleeve. Not approved, not published.
blender -b --factory-startup rig_working.blend --python make_finisher_v2.py -- <skill scripts> <out.blend> <execute|executed|death>
30 fps. Hands are placed by where the fists are (x left, y up, z forward), so the stab and the pull are straight lines.
The roots do not move in the clips: the game walks the attacker WALK studs over the first WALK_END frames, eased as
AttackLogic.stepDistance does, and the walking feet follow that. The two stand DISTANCE studs apart after it (Config/Finisher distance), the attacker aside to their left (aside)."""
import bpy, math, os, sys
ARGS = sys.argv[sys.argv.index("--") + 1:]; sys.dont_write_bytecode = True
sys.path[:0] = [ARGS[0], os.path.dirname(os.path.abspath(__file__))]
import make_combo_v1 as mc, combo_pose as c, make_sword_attack1_v3 as base
FPS = 30

# ============================== TUNING VALUES ==============================
END = 158
ENEMY_END, DEATH_END = 216, 126  # the enemy's clip outlasts the attacker's; a death outside a finisher
MOST_TURN = 18  # degrees a bone may turn in one frame before the frames round it are evened out
WALK, WALK_END = 3.0, 28        # studs, frames (Config/Finisher walk)
HIT, PULL = 49, 88              # the blade arrives; it starts out (Config/Finisher hitTime, pullTime)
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
IN = (-1.0, 3.07, 2.6)         # the fist with the blade through the chest
OUT = (-1.0, 3.07, .5)         # straight back from IN, the blade out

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
    stance_l, stance_r = foot(.75, .85, 0, 0, 5), foot(-.8, -.9, 0, 0, -30)
    lunge_l = foot(.75, 1.4, 0, 0, 0)
    back_r = foot(-.8, -.8, 0, 0, -35)
    # Arms and elbows follow the approved fourth attack (combo_keys_v1 "4 wind-up" and "4 hit"): elbows out and down
    wind = pose((-.6, -.35, -32), (8, -22), (-2.05, 2.85, .2), STRAIGHT, FLAT, (1.7, 2.4, 1.58), stance_l, stance_r,
                elbowR=(-1.4, -.5, -.2), elbowL=(1.1, -.29, -.35))
    deeper = pose((-.7, -.45, -36), (10, -35), (-2.4, 2.85, .0), STRAIGHT, FLAT, (1.7, 2.4, 1.58), stance_l, stance_r,
                  elbowR=(-1.4, -.5, -.2), elbowL=(1.1, -.29, -.35))
    def run_through(down, forward, yaw, pitch, turn):
        return pose((down, forward, yaw), (pitch, turn), IN, STRAIGHT, FLAT, (1.7, 2.5, .6), lunge_l, back_r,
                    elbowR=(-1.07, -.8, -.1), elbowL=(.6, -.2, -1))
    stab = run_through(-.8, .45, 10, 12, 2)
    over = run_through(-.85, .5, 12, 14, 3)
    held = run_through(-.8, .45, 10, 13, 2)
    # Ripped out, back and a little up, so that the blade shows past the body from the combat camera
    out = pose((-.65, .1, -38), (3.8, -27), (OUT[0] - .16, OUT[1] + .46, OUT[2]), STRAIGHT, FLAT, (1.71, 2.23, 1.11), lunge_l, back_r,
               elbowR=(-1.32, -.8, -.2), elbowL=(.76, .02, -1.51))
    rock = pose((-.45, -.15, -32), (-7, -32), (-1.55, 3.0, .45), (.05, .02, 1), FLAT, (1.6, 2.5, 1.0), lunge_l, back_r,
                elbowR=(-1, -.1, -.8), elbowL=(.6, -.2, -1))
    up_l, up_r = foot(.75, .55, 0, 0, 5), foot(-.8, -.45, 0, 0, -18)
    rest = pose((-.25, 0, -8), (6, -8), (-1.8, 2.4, 1.0), (-.1, .05, 1), FLAT, (1.4, 2.2, .6), up_l, up_r)
    # The wipe: the left forearm comes up level, the blade is laid over it by the guard and drawn out along itself
    lay = pose((-.3, 0, -6), (10, -16), (-1.15, 3.05, 1.6), (.93, 0, .37), (0, -.25, 1), (.1, 2.2, 1.4), up_l, up_r,
               elbowR=(-1, -.7, 0), elbowL=(1, -.15, .1), head=(-8, 0))
    drawn = pose((-.35, -.05, -14), (10, -18), (-2.2, 3.05, 1.15), (.93, 0, .37), (0, -.25, 1), (.1, 2.2, 1.4), up_l,
                 up_r, elbowR=(-1, -.7, -.2), elbowL=(1, -.15, .1), head=(-14, 0))
    shake = pose((-.25, 0, -10), (7, -14), (-2.0, 2.2, .8), (-.5, -.6, .62), FLAT, (1.7, 2.4, 1.1), up_l, up_r)
    mid = pose((-.4, -.15, -18), (9, -14), (-2.0, 2.4, .35), (-.2, -.1, .97), FLAT, (1.4, 2.5, .8), foot(.75, .6, 0, 0, 5),
               foot(-.8, -.6, 0, 0, -20))
    ahead = (rest, lay, drawn, shake)
    rest, shake = turned(rest, WIPE_TURN / 2), turned(shake, WIPE_TURN / 2)
    lay, drawn = turned(lay, WIPE_TURN), turned(drawn, WIPE_TURN)
    def halfway(A, B): return unflat([(a + b) / 2 for a, b in zip(flat(A), flat(B))])
    thrust = {**halfway(deeper, stab), "elbowR": (-1.24, -.3, .3), "fist": (-2.1, 2.9, 1.55)}
    t = thrust["chest"]; thrust["chest"] = (t[0], t[1] - 13, 0)
    keys += [(47, thrust)]
    if WIPE_TURN:  # halfway through the turn onto the wipe the left hand stays out in front of the chest
        for at, A, B in ((110, ahead[0], ahead[1]), (146, ahead[2], ahead[3])):
            turning = halfway(A, B)
            x, y, z = turning["left"]
            keys += [(at, turned({**turning, "left": (x + LIFT[0], y, z + LIFT[1])}, WIPE_TURN * .75))]
    keys += [(34, mid), (40, wind), (45, deeper), (HIT, stab), (52, over), (60, held), (PULL, held), (PULL + 4, out), (PULL + 8, rock),
             (105, rest), (115, lay), (143, drawn), (150, shake), (END, {**idle, "head": (HEAD, *idle["head"][1:])})]
    keys = sorted(keys, key=lambda k: k[0])
    # Nothing is added into the stab, the hold or the pull
    plan = [(31, .45, {}), (37, .5, {"fist": (-.15, -.1, 0)}), (43, .65, {}),
            (100, .45, {"fist": (-.1, .15, .1)}), (108, .25, {"fist": (0, .1, .1), "left": (.1, -.1, .2)}),
            (112, .7, {"fist": (0, .15, .1), "left": (.1, 0, .2)}),
            (119, .08, {}), (129, .5, {}), (139, .92, {}),
            (146, .45, {"fist": (-.2, .1, 0), "left": (.15, 0, .2)}), (154, .55, {"fist": (-.15, -.1, 0)})]
    return keys, flow(keys, plan)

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

def stagger_and_fall(t, xl, zl, xr, zr):
    """The shared death, from frame t: stays up a while, staggers about, drops to the knees and falls flat. Backs away,
    so that it ends clear of whoever struck. Returns the keys and the frame it lies still at."""
    L, R = lambda dx, dz: (xl + dx, zl + dz), lambda dx, dz: (xr + dx, zr + dz)
    def clutch(z): return (.45, 2.75, z + 1.35)                       # the left hand at the wound, z the hips'
    low = (-.85, -.38, -.1)                                           # the sword sagging out to its right
    keys = [
        # upright, looks down at the wound; the sword arm drops
        (t, limp((-.3, -.3, 0), (12, -4), (-2.2, 2.0, .3), clutch(-.3), L(0, 0), R(0, -.55), low, head=(0, 4))),
        # reels back with the right foot, the left arm flung out for balance
        (t + 10, limp((-.1, -.95, -24), (-17, -18), (-2.7, 2.3, -.5), (2.8, 3.0, .3), L(0, 0), R(-.35, -1.6), low, head=(14, 10))),
        # catches itself, folding over the right leg
        (t + 20, limp((-1.0, -1.15, -14), (25, 18), (-2.3, 1.6, .2), clutch(-1.15), L(.35, -.6), R(-.45, -1.6), low, head=(-14, -14))),
        # lurches far to its left
        (t + 31, limp((0, -.85, 24), (0, 24), (-1.7, 2.2, .7), (3.0, 2.6, .1), L(1.2, -.45), R(-.45, -1.6), low, head=(-18, 16))),
        (t + 42, limp((-.95, -1.15, 12), (30, -12), (-2.2, 1.5, .5), clutch(-1.15), L(1.2, -.45), R(-.1, -1.95), low, head=(10, -16))),
        # one more try to stand tall
        (t + 53, limp((-.1, -1.25, -16), (-14, -14), (-2.6, 2.1, -.6), (2.6, 2.8, -.3), L(.5, -1.05), R(.05, -2.0), low, head=(10, 8))),
        # the legs give
        (t + 64, limp((-1.0, -1.2, -4), (12, -4), (-2.3, 1.7, .3), (1.8, 1.7, .2), L(.35, -1.0), R(.0, -2.1), head=(0, 10), heel=(0, 40))),
    ]
    at = -1.2                                                                                   # the knees come down here
    kneel = [(xl + .2, zl - 1.1), (xr, zr - 2.2)]
    knees = limp((-1.38, at, -4), (18, -4), (-2.3, 1.5, at + .7), (1.7, 1.25, at + .55), kneel[0], kneel[1], (-.65, .15, .75), (0, 9), (0, 55))
    slump = limp((-1.5, at, -4), (28, -4), (-2.3, 1.4, at + .9), (1.75, 1.25, at + .7), kneel[0], kneel[1], (-.65, .2, .73), (0, 13), (0, 55))
    feet = [(xl + .1, -1.1), (xr - .1, -1.25)]
    tip = flat_out(at, -1.65, .25, 40, 22, [(feet[0][0], -1.0), (feet[1][0], -1.15)], (-2.95, .95, at + 1.45), (1.9, .7, at + 1.4), 16)
    down = flat_out(at, -2.0, .45, 84, 6, feet, (-3.0, .6, at + 1.3), (2.1, .35, at + 1.7), 30)
    bounce = {**down, "hips": ((down["hips"][0][0], down["hips"][0][1] + .1, down["hips"][0][2]), down["hips"][1])}
    keys += [(t + 72, knees), (t + 79, slump), (t + 85, between(slump, tip, .4, fist=(-.2, .1, 0))), (t + 89, tip),
             (t + 92, between(tip, down, .35, fist=(-.25, .15, 0))), (t + 96, down), (t + 100, bounce), (t + 104, down)]
    return keys, t + 104

def death(idle):
    (xl, zl), (xr, zr) = idle["footL"][:2], idle["footR"][:2]
    start = {**idle, "head": (HEAD, *idle["head"][1:])}
    struck = limp((-.25, -.3, 0), (-14, 0), (-2.4, 2.8, .0), (2.3, 2.8, -.1), (xl, zl), (xr, zr - .3), (-.65, .15, .75), (14, 0))
    rest, _ = stagger_and_fall(12, xl, zl, xr, zr)
    keys = [(0, start), (5, struck)] + rest
    keys += [(DEATH_END, keys[-1][1])]
    return keys, keys

def executed(idle):
    (xl, zl), (xr, zr) = idle["footL"][:2], idle["footR"][:2]
    def held(hips, chest, fist=(-2.1, 2.1, .45), left=(1.65, 2.0, .35), footL=foot(xl, zl, 0, 0, 6),
             footR=foot(xr, zr, 0, 0, -6), blade=(-.6, -.05, .8), head=(0, 0)):
        return pose(hips, chest, fist, blade, (0, -1, -.15), left, footL, footR, elbowR=(-1, -.2, -.5),
                    elbowL=(1, -.2, -.5), head=head)
    back = foot(xr, zr - .55, 0, 0, -10)
    reel = held((-.35, -.1, 5), (17, 6), head=(0, 7))
    sway = held((-.42, -.16, -6), (12, -7), head=(0, -7))
    struck = held((-.25, -.45, 0), (-13, 0), (-2.4, 2.9, .0), (2.3, 2.9, -.1), footR=back, blade=(-.65, .15, .75))
    hang = held((-.4, -.4, 0), (-6, 3), (-2.3, 2.5, .2), (2.1, 2.5, 0), footR=back, head=(6, 6))
    sag = held((-.5, -.35, -4), (2, -4), (-2.25, 2.2, .35), (1.9, 2.1, .1), footR=back, head=(-6, -6))
    yanked = held((-.5, 0, 8), (24, 8), (-2.2, 2.2, .0), (1.8, 2.1, -.4), footR=back, head=(8, 5))
    rest, _ = stagger_and_fall(PULL + 14, xl, zl, xr, zr)
    keys = [(0, reel), (12, sway), (24, reel), (36, sway), (HIT - 2, reel), (HIT + 2, struck), (58, hang), (PULL, sag),
            (PULL + 6, yanked)] + rest
    keys += [(ENEMY_END, keys[-1][1])]
    plan = [(6, .5, {}), (18, .5, {}), (30, .5, {}), (54, .55, {}), (91, .5, {}), (98, .5, {"left": (.2, .1, .9)})]
    return keys, flow(keys, plan)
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
            fast = {f for f in range(count - 1) if not (PULL <= f <= PULL + 4) and math.degrees(seq[f].rotation_difference(seq[f + 1]).angle % (2 * math.pi)) > MOST_TURN}
            if not fast: break
            near = {g for f in fast for g in range(f - 1, f + 3) if 0 < g < count - 1 and not (PULL <= g <= PULL + 4)}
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
    if clip == "execute": sc["intent"] = f"{HIT}:sword seen;{PULL + 4}:sword seen"
    if clip == "execute": sc["advance"] = [advance(f) for f in range(END + 1)]
    sc.frame_set(0); bpy.ops.wm.save_as_mainfile(filepath=out)

main(os.path.abspath(ARGS[1]), ARGS[2])
