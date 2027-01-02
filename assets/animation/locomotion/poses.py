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

# ------------------------------------------------ start: sink, dig the back foot in, then be thrown forward off it
def start(idle, run, deep, drawn_arm):
    def arms(r, l, L): return [arm("R", *(drawn_arm or r), 24 if drawn_arm else 12, L), arm("L", *l, 12, L)]
    sword = dict(sword=run[0]["sword"]) if drawn_arm else {}
    B = body((0, -.52, .05, 14, 6, 0), (34 + deep, -10 if drawn_arm else 10, 0), (12, 0, 0))
    load = pose(B, ankle(.52, .3, .55, 24), sole(-.55, -.45, 24, -6), *arms((28, 62), (-40, 36), 34 + deep), **sword)
    B = body((0, -.36, .2, 24, -8, 0), (48 + deep, -8 if drawn_arm else 18, 0), (14, 0, 0))
    drive = pose(B, ankle(.5, 1.05, .95, 0), sole(-.52, -1.25, 58, -2), *arms((56, 74), (-74, 22), 48 + deep), **sword)
    return {0: idle, 2: load, 4: drive, 6: run[0], 8: run[3], 10: run[6]}

START, START_DRAWN = start(IDLE_OUT, RUN, 0, None), start(SWORD_OUT, SWORD_RUN, 6, (-52, 16))

# ------------------------------------------------ stop: one leg shot out as a brake, the chest folds over it, then it stands
def stop(idle, run, drawn):
    """Sheathed, the left leg brakes. Drawn, the right one does: the sword idle stands with that foot in front, so the
    clip ends without a change of feet. The sword arm stays flung back either way."""
    way = -1 if drawn else 1; sword = (lambda b: dict(sword=(b, (-.1, -.98, .1)))) if drawn else (lambda b: {})
    def legs(front, back): return dict(fL=front, fR=back) if way > 0 else only(mirror(dict(fL=front, fR=back)), "fL", "fR")
    def one(hips, chest, head, front, back, right, left, blade):
        x, y, z, p, yaw, r = hips; twist = chest[1] * (1 if way > 0 else -.3)
        B = body((x, y, z, p, way * yaw, r), (chest[0], twist, 0), head); F = legs(front, back)
        return pose(B, F["fL"], F["fR"], arm("R", *right, chest[0]), arm("L", *left[:3], chest[0], *left[3:]), **sword(blade))
    brake = one((0, -.48, -.16, -8, -16, 0), (8, -20), (4, -4, 0), sole(.5, 1.36, -22, -12), sole(-.55, -.55, 34, -34), (-40, 36, 20), (12, 50, 16), (-.6, .05, -.8))
    fold = one((0, -1.0, -.12, 16, -26, 0), (44, -32), (14, -6, 0), sole(.5, 1.33, 0, -14), sole(-.58, -.62, 46, -36), (-72, 22, 30), (34, 76, 14, 20), (-.75, .3, -.58))
    held = one((0, -.9, -.05, 12, -24, 0), (36, -28), (10, -4, 0), sole(.5, 1.3, 0, -14), sole(-.58, -.62, 42, -36), (-58, 28, 28), (26, 66, 16, 16), (-.75, .15, -.64))
    step = (.62, .9) if drawn else (.6, .62)
    rise = one((idle["hips"][0] / 2, -.36, .12, 6, -10, 0), (16, -12), (6, -2, 0), ankle(*step, .46, 14, -4), sole(-.66, -.52, 32, -16) if drawn else sole(-.6, -.35, 26, -20),
               (-18, 26, 18), (8, 36, 14), (-.88, -.25, .3))
    return {0: run[3 if drawn else 15], 3: brake, 6: fold, 9: held, 12: rise, 15: idle}

STOP, STOP_DRAWN = stop(IDLE_OUT, RUN, None), stop(SWORD_OUT, SWORD_RUN, True)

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
