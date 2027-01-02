"""The locomotion key poses (#216 batch 4). Weight and footwork follow three Meshy clips the user chose: Run Fast, Run
Sharp Turn Right (for the stop) and BackLeft Run (for the backpedal).
Body angles here are the world's, so a lean reads as written; `body` turns them into the rig's own. Runs stay in
place: a planted foot goes back under the body at STEP studs a frame, which is the ground's speed in the clip."""
import math
from mathutils import Matrix, Vector
import controls as c

V, rot = Vector, c.rot
STEP = 12.8 / 30                                                    # studs a frame: 16 / 1.25 studs a second
SIGN = {"R": -1, "L": 1}


def local(parent, child):
    """A world turn (pitch, yaw, roll) as the turn on its parent, both given in the world."""
    e = (rot(*parent).inverted() @ rot(*child)).to_euler(c.ORDER)
    return tuple(math.degrees(a) for a in e)


def body(hips, chest, head=(6, 0, 0)):
    """hips (x, y, z, pitch, yaw, roll); chest and head (pitch, yaw, roll) in the world."""
    cp, ht = local(hips[3:], chest), local(chest, head)
    return dict(hips=hips, chest=(cp[0], cp[1], cp[2]), head=ht, lean=chest[0])


def arm(k, swing, bend, out=10, lean=0, across=0):
    """An arm by its swing in the world (+ forward of hanging, - behind), elbow bend and angle out from the side.
    across turns it toward the middle. Rides the chest, whose lean has to be given."""
    s = SIGN[k]; turn = rot(0, -s * across, s * out)
    joint = V((s, 3.954, 0)); upper = turn @ rot(-(swing + lean)) @ V((s * .515, -.92, 0))
    fore = turn @ rot(-(swing + lean + bend)) @ V((0, -1.035, 0))
    elbow, fist = joint + upper, joint + upper + fore
    away = elbow - (joint + fist) / 2 + turn @ rot(-(swing + lean + bend / 2)) @ V((s * .1, 0, -.25))
    return {"c" + k: tuple(fist), "e" + k: tuple(away.normalized()), "_" + k: (swing, bend, out, lean, across)}


def ankle(x, z, y, heel, yaw=0):
    """A foot in the air by its ankle (from the floor), as controls wants it: by its toes."""
    toe = V((x, y, z)) - rot(heel, yaw) @ V((0, .2405, -.5)); flat = toe - rot(0, yaw) @ V((0, 0, .5))
    return (flat.x, flat.z, flat.y, heel, yaw)


def sole(x, z, heel=0, yaw=0):
    """A foot on the floor by its middle when flat. Heel + rolls up over the toes, - lifts the toes off the heel."""
    if heel >= 0: return (x, z, 0, heel, yaw)
    a = math.radians(-heel); back = rot(0, yaw) @ V((0, 0, math.cos(a) - 1))
    return (x + back.x, z + back.z, math.sin(a), heel, yaw)


def roll(f, heels):
    """The heel's angle between whole frames."""
    i = min(int(f), len(heels) - 2); return heels[i] + (heels[i + 1] - heels[i]) * (f - i)


def pose(b, left, right, *limbs, **more):
    out = dict(b); out.pop("lean", None); out.update(fL=left, fR=right)
    for limb in limbs: out.update(limb)
    out.update(more); return out


def mirror(P):
    flip = lambda v: (-v[0],) + tuple(v[1:]); turn = lambda v: (v[0], -v[1], -v[2]); out = {}
    for n, v in P.items():
        if n == "hips": out[n] = flip(v[:3]) + turn(v[3:])
        elif n in ("chest", "head"): out[n] = turn(v)
        elif n == "sword": out[n] = v
        else:
            o = n[:-1] + ("L" if n[-1] == "R" else "R")
            out[o] = v if n[0] == "_" else (-v[0], v[1], v[2], v[3], -v[4]) if n[0] == "f" else flip(v)
    return out


def but(P, **parts): return {**P, **parts}
def only(P, *parts): return {k: P[k] for k in parts if k in P}


# ------------------------------------------------ the two runs: left foot lands on 0, right foot half a cycle later
RUN_N, RUN_C = 24, 6                                                # frames a cycle, frames a foot is down
def run_foot(f, x=.5, land=.95):
    return sole(x, land - STEP * f, roll(f, (-16, -3, 0, 6, 20, 42, 64)))

# The free arms by frame: (swing, bend). One even speed from end to end, turning round just before a foot lands
SWING_L = {0: (-68, 24), 3: (-41, 32), 6: (-4, 50), 9: (41, 71), 12: (46, 74), 15: (18, 60), 18: (-20, 41), 21: (-62, 26)}

def stride(drop, lean_hips, lean_chest, sword=None, far=0.0):
    """Land, sink, push, fly: half a stride. The other half is its mirror image."""
    H = lambda y, p, yaw, z=0: (0, y - drop, z, p + lean_hips, yaw, 0)
    L = lean_chest; rows = {}
    B = body(H(-.40, 0, -8), (L - 2, 20, 0), (10, 4, 0))
    rows[0] = pose(B, run_foot(0), ankle(-.5, -1.3 - far, 1.3, 100), arm("R", *SWING_L[12], 12, L - 2), arm("L", *SWING_L[0], 12, L - 2))
    B = body(H(-.60, 3, -1), (L + 6, 8, 0), (13, 2, 0))
    rows[3] = pose(B, run_foot(3), ankle(-.5, -.66, 1.12 - drop, 76), arm("R", *SWING_L[15], 12, L + 6), arm("L", *SWING_L[3], 12, L + 6))
    B = body(H(-.34, 1, 7, .05), (L + 2, -14, 0), (10, -3, 0))
    rows[6] = pose(B, run_foot(6), ankle(-.5, .52, .9 - drop, 22), arm("R", *SWING_L[18], 12, L + 2), arm("L", *SWING_L[6], 12, L + 2))
    B = body(H(-.14, -1, 9), (L - 3, -23, 0), (8, -5, 0))
    rows[9] = pose(B, ankle(.5, -1.62 - far, .98, 84), ankle(-.5, 1.22 + far / 2, .74, -12), arm("R", *SWING_L[21], 12, L - 3), arm("L", *SWING_L[9], 12, L - 3))
    return rows

RUN = stride(0, 17, 38)
RUN.update({f + 12: mirror(P) for f, P in list(RUN.items())})

def drawn(rows):
    """The sword run: the same legs, deeper, with the sword shoulder held back and the blade trailing out to the side."""
    out = {}
    for f, P in rows.items():
        y, twist = P["hips"][1], {0: 8, 3: 3, 6: -6, 9: -10, 12: -8, 15: -3, 18: 6, 21: 10}[f]
        L = {0: 50, 3: 58, 6: 52, 9: 48}[f % 12]; B = body(P["hips"], (L, twist - 15, 0), (20, 0, 0))
        out[f] = pose(B, P["fL"], P["fR"], only(P, "cL", "eL"), arm("R", -60 + {0: 0, 3: 4, 6: 1, 9: -3}[f % 12], 14, 24, L),
                      sword=((-.58, -.16, -.8), (-.1, -.98, .1)))
        swing, bend = SWING_L[f]
        out[f].update(arm("L", swing, bend, 15, L))
    return out

_s = stride(.08, 23, 52, far=.04); _s.update({f + 12: mirror(P) for f, P in list(_s.items())})
SWORD_RUN = drawn(_s)

# ------------------------------------------------ backpedal: upright and light, toes first, sword kept between you and them
BACK_N, BACK_C = 22, 5
READY = ((-.3, .5, .81), (.1, -.8, .55))
def back_foot(f, x=.56, land=-1.0):
    return sole(x, land + STEP * f, roll(f, (34, 18, 5, 0, -6, -16)))

def back_half():
    def up(y, p, yaw, chest, r_arm, l_arm):
        B = body((0, y, 0, p, yaw, 0), chest, (4, 0, 0)); return B, arm("R", *r_arm, 18, chest[0]), arm("L", *l_arm, 16, chest[0], 20)
    B = up(-.44, -3, 6, (-5, -12, 0), (6, 66), (26, 92)); a = {0: pose(B[0], back_foot(0), ankle(-.56, .78, 1.02, 10), *B[1:])}
    B = up(-.60, -1, 0, (-1, -10, 0), (2, 60), (20, 88)); a[3] = pose(B[0], back_foot(3), ankle(-.56, .2, 1.16, 30), *B[1:])
    B = up(-.38, -4, -5, (-7, -6, 0), (4, 64), (16, 96)); a[5] = pose(B[0], back_foot(5), ankle(-.56, -.5, 1.0, 46), *B[1:])
    B = up(-.24, -5, -7, (-8, -5, 0), (8, 70), (14, 98)); a[8] = pose(B[0], ankle(.56, 1.16, .66, 0), ankle(-.56, -1.22, .74, 50), *B[1:])
    return a

BACK = back_half()
for f, P in list(BACK.items()):
    M = mirror(P); B = body(M["hips"], ({0: -5, 3: -1, 5: -7, 8: -8}[f], {0: -5, 3: -8, 5: -11, 8: -13}[f], 0), (4, 0, 0))
    lean = B["lean"]; l = {0: (14, 98), 3: (20, 90), 5: (26, 92), 8: (28, 92)}[f]
    BACK[f + 11] = pose(B, M["fL"], M["fR"], arm("R", {0: 8, 3: 2, 5: 4, 8: 8}[f], {0: 70, 3: 60, 5: 62, 8: 66}[f], 18, lean), arm("L", *l, 16, lean, 20))
for P in BACK.values(): P["sword"] = READY

# ------------------------------------------------ strafes: the far foot crosses in front, the whole body falls into the travel
SIDE_N, SIDE_C = 24, 5
YAW = 42                                                            # how far the feet turn toward the travel
def _side(f, land, z, base): return sole(base + land - STEP * f, z, roll(f, (-10, 0, 0, 8, 26, 46)), YAW)
def near_foot(f): return _side(f, .78, -.32, .48)
def far_foot(f): return _side(f, 1.12, .42, -.48)

def strafe(way):
    """way 1 = to the left. Frames as if the near foot lands on 0; the right strafe starts half a cycle on."""
    yaw = YAW
    N = {0: near_foot(0), 3: near_foot(3), 5: near_foot(5), 9: ankle(-1.2, -.5, .98, 62, yaw),
         12: ankle(-1.05, -.5, 1.06, 52, yaw), 15: ankle(-.35, -.46, 1.02, 30, yaw), 17: ankle(.45, -.42, .88, 8, yaw), 21: ankle(1.42, -.4, .6, -10, yaw)}
    F = {12: far_foot(0), 15: far_foot(3), 17: far_foot(5), 21: ankle(-1.72, .2, .96, 62, yaw),
         0: ankle(-1.5, .22, 1.06, 54, yaw), 3: ankle(-.85, .42, 1.06, 34, yaw), 5: ankle(-.2, .52, .94, 12, yaw), 9: ankle(.82, .5, .6, -10, yaw)}
    BODY = {0: (-.44, 0), 3: (-.62, 4), 5: (-.38, 1), 9: (-.22, -2)}; out = {}
    for f in N:
        y, nod = BODY[f if f < 12 else f - 12]; cross = math.cos(2 * math.pi * (f - 2) / SIDE_N)
        B = body((0, y, 0, 6 + nod / 2, 40 - 6 * cross, -7), (9 + nod, 4 + 5 * cross, -15), (6, 0, -5))
        out[f] = pose(B, N[f], F[f], lean=9 + nod, twist=cross)
    if way < 0:
        out = {(f + 12) % SIDE_N: {**mirror({k: v for k, v in P.items() if k not in ("lean", "twist")}), "lean": P["lean"], "twist": -P["twist"]} for f, P in out.items()}
    for P in out.values():
        lean, t = P.pop("lean"), P.pop("twist")
        P.update(arm("R", 2 + 4 * t, 60, 20, lean)); P.update(arm("L", 16 - 9 * t, 74, 26, lean, 10)); P["sword"] = READY
    return out

LEFT, RIGHT = strafe(1), strafe(-1)

# ------------------------------------------------ idles: the stances the other clips already start from, a little more settled
def breath(full):
    L = 5 - 4 * full; B = body((0, -.13 + .04 * full, 0, 1, 0, 0), (L, 0, 0), (2 + full, 0, 0))
    return pose(B, (.56, .12, 0, 0, 6), (-.56, -.12, 0, 0, -6), arm("R", 2 - 3 * full, 20, 9 + 3 * full, L), arm("L", 4 - 3 * full, 22, 9 + 3 * full, L))
IDLE_OUT, IDLE_IN = breath(0), breath(1)

def sword_breath(full):
    L = 15 - 6 * full; B = body((-.1, -.20 + .05 * full, 0, 2, 0, 2), (L, -4, 5 - full), (7 - full, 0, 1))
    return pose(B, (.8, -.49, 0, 20, 6), (-.8, .38, 0, 0, -6), arm("R", -6 - 5 * full, 20, 20 + 2 * full, L), arm("L", -4 - 6 * full, 24, 12 + 3 * full, L),
                sword=((-.35, -.3 + .05 * full, .89), (0, -.95, -.3)))
SWORD_OUT, SWORD_IN = sword_breath(0), sword_breath(1)

# ------------------------------------------------ start and stop: steps that hold the ground while the game changes speed
# How far the root has gone by a frame, as Config/Movement moves it: the speed rises from START_SHARE to all of it over
# START_END frames, and falls evenly to nothing over STOP_END. A planted foot stays on one spot of that ground.
SPEED, START_SHARE, START_END, STOP_END = 20 / 30, .2, 18, 18
def start_root(f): t = min(f, START_END); return SPEED * (START_SHARE * t + (1 - START_SHARE) * t * t / (2 * START_END) + max(0, f - START_END))
def stop_root(f): t = min(f, STOP_END); return SPEED * (t - t * t / (2 * STOP_END))

def ease(keys, f):
    """Tuples on frames, joined by a smooth curve that never overshoots."""
    fs = [k[0] for k in keys]; i = max(0, min(len(fs) - 2, next((j for j, g in enumerate(fs) if g > f), len(fs)) - 1)); out = []
    h = fs[i + 1] - fs[i]; t = min(1, max(0, (f - fs[i]) / h))
    for v in zip(*(k[1] for k in keys)):
        d = [(v[j + 1] - v[j]) / (fs[j + 1] - fs[j]) for j in range(len(v) - 1)]
        m = lambda j: 0 if j in (0, len(v) - 1) or d[j - 1] * d[j] <= 0 else 2 * d[j - 1] * d[j] / (d[j - 1] + d[j])
        out.append((2*t**3 - 3*t**2 + 1) * v[i] + (t**3 - 2*t**2 + t) * h * m(i) + (3*t**2 - 2*t**3) * v[i + 1] + (t**3 - t**2) * h * m(i + 1))
    return tuple(out)


def stand(root, k, x, spot, first, last, heels, yaw=0):
    """A foot down on one spot of the ground, rolling through heels (share of the step, degrees)."""
    return {f: {"f" + k: sole(x, spot - root(f), ease(heels, (f - first) / max(1, last - first))[0], yaw)} for f in range(first, last + 1)}

def merge(*parts):
    out = {}
    for part in parts:
        for f, P in part.items(): out[f] = {**out.get(f, {}), **P}
    return out

def upper(hips, chest, head, right, left, **more):
    B = body(hips, chest, head); B.pop("lean"); return {**B, **arm("R", *right, chest[0]), **arm("L", *left, chest[0]), **more}


PUSH = [(0, (-6,)), (.3, (0,)), (.55, (8,)), (1, (62,))]
def start(idle, run, drawn):
    """Sink, then three steps, each longer than the last: low and thrown forward at first, rising into the run."""
    def up(hips, chest, right, left):
        p, yaw = chest; more = dict(sword=run[0]["sword"]) if drawn else {}
        return upper(hips, (p + (8 if drawn else 0), yaw * .4 - 12 if drawn else yaw, 0), (14, yaw * .2, 0), (-58, 15, 24) if drawn else (*right, 12), (*left, 12), **more)
    r, l = idle["fR"], idle["fL"]
    bodies = {0: {n: v for n, v in idle.items() if n not in ("fR", "fL")},
              3: up((0, -.58, .04, 14, 4, 0), (34, 6), (20, 56), (-30, 34)),
              6: up((0, -.42, .16, 25, -6, 0), (52, 16), (46, 72), (-66, 25)),
              9: up((0, -.66, .06, 25, 0, 0), (54, 4), (6, 54), (-20, 42)),
              12: up((0, -.46, .08, 23, 7, 0), (49, -16), (-60, 26), (44, 73)),
              15: up((0, -.60, .03, 21, 0, 0), (46, -3), (-22, 42), (10, 56)),
              18: {n: v for n, v in run[0].items() if n not in ("fR", "fL")},
              20: {n: v for n, v in run[3].items() if n not in ("fR", "fL")}, 22: {n: v for n, v in run[6].items() if n not in ("fR", "fL")}}
    back = 7 if drawn else 6; x = start_root; push = x(back) - 1.42 if not drawn else r[1]
    feet = [stand(x, "R", r[0] * .5 - .26, r[1], 1, back, [(0, (0,)), (.45, (12,)), (1, (58,))], -4), {0: {"fR": r, "fL": l}},
            {2: {"fL": but(dict(v=sole(l[0], l[1] - x(2), max(l[3], 26), l[4])))["v"]}, 4: {"fL": ankle(.52, -.1, .74, 34)}, 6: {"fL": ankle(.5, .62, .52, 2)}},
            stand(x, "L", .5, x(7) + .42, 7, 12, PUSH), {back + 2: {"fR": ankle(-.5, -.95, .86, 72)}, 10: {"fR": ankle(-.5, .1, .78, 30)}, 11: {"fR": ankle(-.5, .85, .52, -2)}},
            stand(x, "R", -.5, x(12) + .78, 12, 16, PUSH), {14: {"fL": ankle(.5, -.82, 1.0, 76)}, 16: {"fL": ankle(.5, .62, .86, 16)}, 17: {"fL": ankle(.5, 1.1, .62, -12)}},
            {18: {"fR": run[0]["fR"]}, 20: {"fR": run[3]["fR"]}, 22: {"fR": run[6]["fR"]}},
            {f: {"fL": run_foot((f - 18) * 1.5625)} for f in range(18, 22)}]
    return merge(bodies, *feet)


BRAKE = [(0, (-20,)), (.3, (-2,)), (.5, (0,)), (1, (48,))]
def stop(idle, run, drawn):
    """Two braking steps and a skid: every step shorter, the body sitting back against it, until the chest folds over the
    last one. Written for the left leg braking first and last; drawn, the legs change sides, so the sword idle's own
    front foot ends in front. The sword arm trails either way."""
    way = -1 if drawn else 1
    def up(hips, chest, head, right, left, blade):
        x, y, z, p, yaw = hips; more = dict(sword=(blade, (-.1, -.98, .1))) if drawn else {}
        if drawn: right, left = (min(-24, right[0] * .5 - 30), 22, 24), (right if right[0] > 0 else left)
        return upper((x, y, z, p, way * yaw, 0), (chest[0], chest[1] * (1 if way > 0 else -.3), 0), head, right, left, **more)
    bodies = {0: {n: v for n, v in run[3 if drawn else 15].items() if n not in ("fR", "fL")},
              3: up((0, -.40, -.16, -4, -8), (20, 14), (6, 2, 0), (30, 62, 14), (-44, 32, 14), (-.6, .0, -.8)),
              5: up((0, -.66, -.10, 6, -4), (28, 6), (10, 0, 0), (12, 52, 14), (-26, 38, 14), (-.6, -.1, -.8)),
              8: up((0, -.46, -.20, -6, 8), (14, -12), (4, 0, 0), (-34, 38, 16), (26, 62, 14), (-.62, .0, -.78)),
              10: up((0, -.72, -.12, 4, 2), (24, -8), (9, 0, 0), (-24, 40, 18), (14, 54, 14), (-.65, -.08, -.75)),
              12: up((0, -.54, -.18, -8, -16), (10, -20), (4, -4, 0), (-42, 36, 20), (12, 50, 16), (-.66, .05, -.75)),
              16: up((0, -1.0, -.12, 16, -26), (44, -32), (14, -6, 0), (-72, 22, 30), (34, 76, 14, 20), (-.75, .3, -.58)),
              19: up((0, -.92, -.06, 13, -24), (38, -29), (11, -5, 0), (-62, 27, 28), (28, 68, 16, 17), (-.75, .18, -.63)),
              23: up((idle["hips"][0] / 2, -.48, .08, 7, -12), (20, -14), (7, -2, 0), (-26, 27, 19), (12, 42, 14), (-.88, -.2, .3)),
              27: up((idle["hips"][0], -.17, .03, 1, -2), (6, -3), (3, 0, 0), (-4, 21, 12), (2, 26, 11), (-.5, -.3, .8)),
              31: {n: v for n, v in idle.items() if n not in ("fR", "fL")}}
    x = stop_root; second = x(8) + 1.0; skid = {12: 1.3, 13: 1.42, 14: 1.46, 15: 1.45, 16: 1.42, 17: 1.38, 18: 1.35, 19: 1.34, 20: 1.34}
    front, rear = (idle["fR"], idle["fL"]) if drawn else (idle["fL"], idle["fR"]); side = lambda foot, s: (s * abs(foot[0]), foot[1], foot[2], foot[3], s * abs(foot[4]))
    a, b = run[15]["fR"], run[15]["fL"]
    legs = [{0: {"fR": a, "fL": b}, 1: {"fR": sole(-.5, a[1] - x(1), 26), "fL": ankle(.5, .1, .92, 30)}, 2: {"fR": sole(-.5, a[1] - x(2), 52), "fL": ankle(.5, .88, .6, -8)}},
            stand(x, "L", .5, x(3) + 1.12, 3, 8, BRAKE), {5: {"fR": ankle(-.5, -.72, .9, 60)}, 7: {"fR": ankle(-.52, .7, .56, -4)}},
            stand(x, "R", -.55, second, 8, 20, [(0, (-18,)), (.16, (0,)), (.35, (14,)), (.65, (46,)), (1, (40,))], -18),
            {9: {"fL": ankle(.5, -.62, .66, 44)}, 11: {"fL": ankle(.5, .95, .5, -6, -6)}},
            {f: {"fL": sole(.5, z, {12: -20, 13: -8}.get(f, 0), -12)} for f, z in skid.items()},
            {22: {"fL": ankle(.56, .86, .46, 10, -4)}, 24: {"fL": side(front, 1)}, 31: {"fL": side(front, 1)}},
            {24: {"fR": sole(-.58, second - x(24), 30, -14)}, 26: {"fR": ankle(-.6, (second - x(24) + rear[1]) / 2 - .1, .66, 24, -8)}, 28: {"fR": side(rear, -1)}, 31: {"fR": side(rear, -1)}}]
    feet = merge(*legs)
    if drawn: feet = {f: mirror(P) for f, P in feet.items()}
    return merge(bodies, feet)

START, START_DRAWN = start(IDLE_OUT, RUN, False), start(SWORD_OUT, SWORD_RUN, True)
STOP, STOP_DRAWN = stop(IDLE_OUT, RUN, False), stop(SWORD_OUT, SWORD_RUN, True)

# ------------------------------------------------ turn steps: hips and legs over the sword idle; the hips lead, each step lands heavy
TURN_N, TURN_RATE, TURN_AIR = 16, 150.0, .4
def turn(way, f):
    half = TURN_RATE * (TURN_N / 30) * (1 - TURN_AIR) / 2; feet = {}
    for k, late in (("L", 0 if way > 0 else .5), ("R", .5 if way > 0 else 0)):
        p = (f / TURN_N + late) % 1; lift = heel = 0
        if p >= TURN_AIR: a = half * (1 - 2 * (p - TURN_AIR) / (1 - TURN_AIR))
        else:
            u = p / TURN_AIR; slope = -2 * half * TURN_AIR / (1 - TURN_AIR); arc = math.sin(math.pi * u)
            a = (2*u**3 - 3*u**2 + 1) * -half + (u**3 - 2*u**2 + u) * slope + (3*u**2 - 2*u**3) * half + (u**3 - u**2) * slope
            lift, heel = .34 * arc ** 1.3, 20 * arc * (1 - u)
        base = SWORD_OUT["f" + k]; toe = V((base[0], 0, base[1])) + rot(0, base[4]) @ V((0, 0, .5)); toe = rot(0, way * a) @ toe
        yaw = base[4] + way * a; flat = toe - rot(0, yaw) @ V((0, 0, .5)); feet["f" + k] = (flat.x, flat.z, lift, base[3] + heel, yaw)
    beat = math.cos(4 * math.pi * (f / TURN_N - TURN_AIR - .06)); lead = math.cos(4 * math.pi * (f / TURN_N - TURN_AIR / 2))
    x, y, z, p, _, r = SWORD_OUT["hips"]
    return dict(hips=(x, y - .09 - .07 * beat, z, p + 1.5 * beat, way * (3 + 3 * lead), r), **feet)

TURN_LEFT = {f: {**SWORD_OUT, **turn(1, f)} for f in range(0, TURN_N, 2)}
TURN_RIGHT = {f: {**SWORD_OUT, **turn(-1, f)} for f in range(0, TURN_N, 2)}

ALL = dict(run=RUN, sword_run=SWORD_RUN, backpedal=BACK, strafe_left=LEFT, strafe_right=RIGHT, idle={0: IDLE_OUT, 1: IDLE_IN},
           sword_idle={0: SWORD_OUT, 1: SWORD_IN}, run_start=START, run_stop=STOP, run_start_sword=START_DRAWN, run_stop_sword=STOP_DRAWN,
           turn_left=TURN_LEFT, turn_right=TURN_RIGHT)
