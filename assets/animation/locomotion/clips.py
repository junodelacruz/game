"""The locomotion clips, built from the key poses. Planted feet are keyed on every frame, so they hold the ground."""
from types import SimpleNamespace
from poses import *

LEGS = ["LowerTorso"] + [s + p for s in ("Left", "Right") for p in ("UpperLeg", "LowerLeg", "Foot")]
GAME_RATE = 1.5625                                                  # how much faster than authored a run plays at WalkSpeed 20


def loop(n, rows):
    """A cycle with some of itself before and after, so the curves run through the seam."""
    return [(f + n * k, P) for k in (-1, 0, 1) for f, P in rows if -n // 2 <= f + n * k <= n + n // 2]


def ease(keys, f):
    """Tuples on frames, joined by a smooth curve that never overshoots."""
    fs = [k[0] for k in keys]; i = max(0, min(len(fs) - 2, next((j for j, g in enumerate(fs) if g > f), len(fs)) - 1)); out = []
    h = fs[i + 1] - fs[i]; t = min(1, max(0, (f - fs[i]) / h))
    for v in zip(*(k[1] for k in keys)):
        d = [(v[j + 1] - v[j]) / (fs[j + 1] - fs[j]) for j in range(len(v) - 1)]
        m = lambda j: 0 if j in (0, len(v) - 1) or d[j - 1] * d[j] <= 0 else 2 * d[j - 1] * d[j] / (d[j - 1] + d[j])
        out.append((2*t**3 - 3*t**2 + 1) * v[i] + (t**3 - 2*t**2 + t) * h * m(i) + (3*t**2 - 2*t**3) * v[i + 1] + (t**3 - t**2) * h * m(i + 1))
    return tuple(out)


def swing_arms(rows):
    """The arms on every frame, by their swing and bend. Between key poses a fist would otherwise cut straight across,
    which stretches the elbow and flips the arm."""
    out = [(f, {n: v for n, v in P.items() if n not in ("cR", "cL", "eR", "eL")}) for f, P in rows]
    for k in "RL":
        keys = sorted({f: P["_" + k] for f, P in rows if "_" + k in P}.items())
        out += [(f, only(arm(k, *ease(keys, f)), "c" + k, "e" + k)) for f in range(keys[0][0], keys[-1][0] + 1)]
    return out


def clip(end, rows, **more):
    return SimpleNamespace(**{**dict(END=end, rows=rows, loop=False, parts=None, markers=[], priority="Movement", rate=1.0, sword=False, ground=None), **more})


def cycle(n, keys, feet, **more):
    """Key poses, plus the feet on the floor on every frame they are down."""
    return clip(n, swing_arms(loop(n, list(keys.items()) + [(f % n, P) for f, P in feet])), loop=True, **more)


def two(foot, contact, n):
    """Left down from 0, right half a cycle later, each on its own side."""
    return [(f, dict(fL=foot(f))) for f in range(contact + 1)] + [(f + n // 2, dict(fR=mirror(dict(fL=foot(f)))["fR"])) for f in range(contact + 1)]


def side(way):
    a = [(f, dict(fL=near_foot(f))) for f in range(SIDE_C + 1)] + [(f + 12, dict(fR=far_foot(f))) for f in range(SIDE_C + 1)]
    return a if way > 0 else [((f + 12) % SIDE_N, mirror(P)) for f, P in a]


def breathe(n, out, full, lean, look):
    """Two slow breaths, the second a little shallower: hips, then chest, then the arms follow."""
    def part(at, P, k):
        mix = lambda a, b: tuple(x + (y - x) * k for x, y in zip(a, b)); Q = {m: mix(out[m], P[m]) for m in P if not isinstance(P[m][0], tuple)}
        rows = [(at, only(Q, "hips")), (at + lean, only(Q, "chest")), (at + 2 * lean, only(Q, "cR", "cL", "eR", "eL"))]
        if "sword" in P: rows.append((at + 2 * lean, dict(sword=tuple(mix(a, b) for a, b in zip(out["sword"], P["sword"])))))
        return rows
    half = n // 2; rows = [(0, only(out, "fR", "fL"))]
    for at, k in ((0, 0), (round(half * .42), 1), (round(half * .54), .94), (half, 0), (half + round(half * .42), .8), (half + round(half * .54), .75)): rows += part(at, full, k)
    h = out["head"]; rows += [(round(n * t), dict(head=(h[0], h[1] + look * k, h[2]))) for t, k in ((.05, 0), (.25, 1), (.42, .8), (.62, -.6), (.85, -.5))]
    return clip(n, loop(n, rows), loop=True, priority="Idle")


def start(keys):
    """Hands over to the run at 6, which then goes on at the speed the game plays it."""
    rows = list(keys.items()); later = [(f, dict(fL=run_foot((f - 6) * GAME_RATE))) for f in range(6, 10)]
    return clip(9, swing_arms(rows + later))


CLIPS = dict(
    run=cycle(RUN_N, RUN, two(run_foot, RUN_C, RUN_N), rate=GAME_RATE, ground=(0, -STEP)),
    sword_run=cycle(RUN_N, SWORD_RUN, two(run_foot, RUN_C, RUN_N), rate=GAME_RATE, sword=True, ground=(0, -STEP)),
    backpedal=cycle(BACK_N, BACK, two(back_foot, BACK_C, BACK_N), rate=GAME_RATE * .7, sword=True, ground=(0, STEP)),
    strafe_left=cycle(SIDE_N, LEFT, side(1), rate=GAME_RATE * .85, sword=True, ground=(-STEP, 0)),
    strafe_right=cycle(SIDE_N, RIGHT, side(-1), rate=GAME_RATE * .85, sword=True, ground=(STEP, 0)),
    idle=breathe(120, IDLE_OUT, IDLE_IN, 3, 6),
    sword_idle=breathe(180, SWORD_OUT, SWORD_IN, 4, 4),
    run_start=start(START), run_stop=clip(15, swing_arms(list(STOP.items())), markers=[(3, "SkidStart"), (9, "SkidEnd")]),
    run_start_sword=start(START_DRAWN), run_stop_sword=clip(15, swing_arms(list(STOP_DRAWN.items())), markers=[(3, "SkidStart"), (9, "SkidEnd")]),
    turn_left=clip(TURN_N, loop(TURN_N, [(f, {**SWORD_OUT, **turn(1, f)}) for f in range(TURN_N)]), loop=True, parts=LEGS),
    turn_right=clip(TURN_N, loop(TURN_N, [(f, {**SWORD_OUT, **turn(-1, f)}) for f in range(TURN_N)]), loop=True, parts=LEGS))
CLIPS["sword_idle"].sword = CLIPS["run_start_sword"].sword = CLIPS["run_stop_sword"].sword = CLIPS["turn_left"].sword = CLIPS["turn_right"].sword = True
CLIPS["turn_left"].turn, CLIPS["turn_right"].turn = TURN_RATE / 30, -TURN_RATE / 30
