"""The Swordsman's seven attacks, keyed between the poses of poses.py.
The game freezes a clip 4 frames before its hit for as long as it holds the sword up, moves the root in a lunge from 10
to 2 frames before the hit, and stops it there (Config/Enemies/Swordsman). How far depends on the player, so the front
foot hangs in the air for all of the lunge and lands 1 frame before the hit; here the lunge is TRAVEL studs."""
import attack1, attack2, attack4
import poses as p
from moves import both, mix, sample, shift, travel
from setup import IDLE

TRAVEL = 1.2
BODY = ("hips", "chest", "head", "R", "eR", "L", "cL", "eL", "sword")


class Clip:
    """Rows are written as seen from the root and put where the root is on their frame. Feet are given on the floor."""
    def __init__(self, hit, end, wound, front=.45, back=p.LANDED["fL"], markers=(), rest=6, draw=None):
        self.HIT, self.END, self.rows, self.STEP = hit, end, [(0, IDLE)], ((hit - 10, 0), (hit - 2, TRAVEL))
        self.MARKERS = [(hit - 3, "SlashStart"), *((hit + f, n) for f, n in markers)]
        self.root = travel(self.STEP); self.feet(wound, front, back, hit + rest, draw)

    def put(self, f, P):
        self.rows.append((f, shift({k: v for k, v in P.items() if k in BODY}, self.root(f))))

    def borrow(self, clip, hit, first, last, hips, skip=()):
        """A strike of the combo, from first to last frames about the hit. hips: where ours are then, {frame: z}."""
        ours = sorted(hips.items())
        for f in range(first, last + 1):
            P = {}
            for g, row in clip.rows:
                if g == hit + f: P.update({k: v for k, v in row.items() if k in BODY and k not in skip})
            z = sample([(g, {"z": (v,)}) for g, v in ours], f, "z")[0]; Q = shift(P, z - sample(clip.rows, hit + f, "hips")[2])
            if Q: self.put(self.HIT + f, Q)

    def feet(self, wound, front, back, rest, draw):
        h, r = self.HIT, self.rows.append; lunge = h - 10; end = self.END
        b = (back[0], back[1] + TRAVEL, 0, back[3], back[4]); land = (-.85, front + TRAVEL, 0, 0, -8)
        # the back foot carries everything until the front one lands, then pushes up on its toes
        r((min(wound, lunge + 1), dict(fL=(.81, -.49, 0, 12, 10)))); r((h - 4, dict(fL=(.83, -.49, 0, 28, 13)))); r((h + 1, dict(fL=b))); r((rest, dict(fL=b)))
        if draw is not None:                                        # drawn in onto its toes, with no weight on it
            r((2, dict(fR=(-.8, .38, 0, 4, -6)))); r((wound // 2 + 1, dict(fR=(-.81, (draw + .38) / 2, .1, 14, -7)))); r((wound, dict(fR=(-.82, draw, 0, 14, -8)))); r((lunge, dict(fR=(-.82, draw, 0, 16, -8))))
        elif lunge > 2: r((lunge, dict(fR=(-.8, .38, 0, 0, -6))))
        r((h - 7, dict(fR=(-.82, .75, .28, 10, -7)))); r((h - 4, dict(fR=(-.84, front * .6 + 1.0, .32, -6, -8)))); r((h - 1, dict(fR=land)))
        # and back under the body: the back foot steps up, the front one settles
        r((rest + 2, dict(fL=(.84, b[1] + .1, .06, 48, 14)))); r((rest + 5, dict(fL=(.82, (b[1] + .71) / 2 + .1, .2, 32, 10)))); r((min(rest + 8, end - 1), dict(fL=(.8, .71, 0, 20, 6))))
        r((end - 5, dict(fR=land)))
        r((end - 3, dict(fR=(-.83, (land[1] + 1.58) / 2, .05 + .1 * (front > .6), 4, -7)))); r((end - 1, dict(fR=(-.8, 1.58, 0, 0, -6))))
        r((end, shift(IDLE, TRAVEL)))


def turn(hips, chest):
    """A head that keeps looking at the target while the body winds under it."""
    return -.95 * (hips + chest)


def deeper(P, **by):
    """The wind-up as it has crept on by the time the blow starts."""
    return {**P, **{k: tuple(a + b for a, b in zip(P[k], v)) for k, v in by.items()}}


RET = dict(hips=(-.1, -.3, -.05, 5, 7, 1), chest=(14, 9, 2), head=(2, -14, -3), R=(-1.3, 1.95, .95), eR=(-.9, -.3, -.3),
           cL=(1.75, 2.2, 0), eL=(.6, -.2, -.8), sword=((.15, -.45, .9), (.1, -.9, -.4)))
ONE = {k: v for k, v in RET.items() if k not in ("cL", "eL")}                  # the same, with a free arm that is still on its way

# ---- 1, quick slash
quick = Clip(15, 32, 7, markers=((0, "SlashEnd"),))
quick.put(3, dict(R=(-2.55, 2.9, .1), eR=(-.7, -.4, -.5), sword=((-.3, .6, .7), (-.1, -.75, .6)), hips=(-.02, -.3, -.18, 2, -14, 1), chest=(6, -12, 2), head=(6, 22, -2)))
quick.put(7, {**p.QUICK_UP, "sword": ((.12, .85, -.45), (-.25, .4, .8))})
quick.put(11, deeper(p.QUICK_UP, hips=(0, -.06, .05, 0, -3, 0), chest=(0, -3, 0), head=(0, 5, 0)))
quick.borrow(attack1, 9, -2, 3, {-2: -.22, 0: -.15, 3: -.13})
for f, R, e in ((14, (-1.75, 3.55, 1.4), (-.9, -.45, -.2)), (15, (-1.05, 2.6, 2.0), (-.9, -.4, 0)), (16, (-.1, 2.05, 1.75), (-.9, -.35, .1))):
    quick.put(f, dict(R=R, eR=e))                                  # reached further out than the combo's, so the elbow stays open
quick.put(21, p.QUICK_END)
quick.put(23, dict(R=(.1, 1.95, 1.45), eR=(-.9, -.3, .1)))
quick.put(26, RET)

# ---- 2, wide sweep
sweep = Clip(20, 37, 9, markers=((0, "SlashEnd"),))
sweep.put(3, dict(R=(-1.35, 2.25, 1.45), eR=(-.8, -.5, -.2), sword=((.1, -.1, .98), (.1, -.95, -.1)), hips=(-.08, -.3, -.12, 3, 10, 1), chest=(10, 12, 2), head=(3, -22, -2)))
sweep.put(6, dict(R=(.2, 2.85, 1.45), eR=p.ACROSS, sword=((.9, .1, .35), (.1, -.95, .15))))
sweep.put(9, {**p.SWEEP_UP, "R": (.95, 3.2, .8), "sword": ((.92, .08, -.25), (.2, -.75, .5))})
sweep.put(16, deeper(p.SWEEP_UP, hips=(0, -.05, .08, 0, 2, 0), chest=(0, 2, 0), head=(0, -4, 0)))
sweep.borrow(attack2, 9, -3, 3, {-3: -.3, 0: -.16, 3: -.13})
sweep.put(26, p.SWEEP_END)
sweep.put(31, dict(hips=(-.12, -.28, -.05, 2, -7, 1), chest=(10, -12, 2), head=(3, 16, -3), R=(-2.5, 2.35, -.05), eR=(-.5, -.4, -.7),
                   cL=(1.75, 2.2, 0), eL=(.6, -.2, -.8), sword=((-.6, -.3, .6), (-.1, -.9, -.4))))


def stab(P, Q, w):
    """The fist on the straight line between two poses."""
    return mix(P["R"], Q["R"], w)


# ---- 4, heavy thrust
H, D = p.HEAVY_UP, p.HEAVY_END
heavy = Clip(26, 47, 12, front=1.0, back=D["fL"], markers=((0, "SlashEnd"),), rest=9, draw=.3)
heavy.put(4, dict(hips=(-.08, -.35, -.25, 5, -14, 1), chest=(12, -8, 2), head=(2, 20, -2), R=(-1.7, 2.1, .95), eR=(-.8, -.2, -.5), sword=((.02, -.1, .98), (0, -.98, -.1)), cL=(1.25, 2.3, 1.2), eL=(.55, -.8, -.2)))
heavy.put(8, {k: v for k, v in both((-1.5, 2.4, .75), (.2, 0, 1), p.FLAT, (-.9, -.25, -.4), (.5, -.9, .1)).items()})
heavy.put(12, H)
heavy.put(17, deeper(H, hips=(0, -.05, -.04, 1, -2, 0), chest=(1, -2, 0), head=(0, 4, 0)))
heavy.put(22, deeper(H, hips=(.01, -.1, .02, 2, -4, 0), chest=(2, -3, 0), head=(-2, 7, 0)))
for f, w, hips, chest, e in ((-2, .22, (-.06, -.78, -.35, 10, -24, 0), (13, -20, 0), .2), (-1, .62, (-.06, -.8, -.12, 12, -8, 0), (15, -8, 0), .6), (0, 1, (-.06, -.84, .06, 14, 3, 0), (18, 3, 0), 1)):
    heavy.put(26 + f, dict(hips=hips, chest=chest, head=(-8 - 5 * w, turn(hips[4], chest[1]), 0), **both(stab(H, D, w), D["sword"][0], p.FLAT, mix((-.9, -.3, -.3), (-.9, -.5, 0), e), mix((.5, -.9, .1), (.9, -.5, 0), e))))
heavy.put(28, deeper(D, hips=(0, -.05, .06, 1, 2, 0), chest=(2, 2, 0)))
heavy.put(35, D)
for f, hand in ((37, (-.25, 3.75, 1.15)), (39, (.55, 2.95, 1.4)), (41, (1.3, 2.35, 1.05)), (43, (1.75, 2.2, 0))): heavy.put(f, dict(cL=hand, eL=(.8, -.5, -.3)))
heavy.put(42, {**ONE, "hips": (-.1, -.34, 0, 5, 1, 1), "chest": (14, 1, 2), "head": (0, -2, -3), "R": (-1.4, 2.0, 1.2), "sword": ((-.1, -.25, .95), (0, -.95, -.25))})

# ---- Fast cut
U, E = p.FAST_UP, p.FAST_END
fast = Clip(12, 27, 6, back=E["fL"], rest=5)
fast.put(3, dict(R=(-2.35, 2.75, .75), eR=(-.75, -.5, -.4), sword=((-.22, .55, .8), (-.05, -.8, .55))))
fast.put(6, U)
fast.put(8, deeper(U, hips=(0, -.06, .03, 0, -3, 0), chest=(0, -3, 0), head=(0, 5, 0), R=(-.05, .05, -.15)))
for f, hips, chest, R, sword, e in ((-2, (-.02, -.4, -.14, 5, -6, 0), (6, -14, 0), (-1.85, 3.5, 1.05), ((-.1, .86, .5), (.1, -.5, .86)), (-.85, -.5, 0)),
                                    (-1, (-.05, -.44, -.14, 7, 2, 0), (8, -4, 0), (-1.45, 3.1, 1.75), ((0, .35, .93), (.15, -.93, .35)), (-.9, -.45, 0)),
                                    (0, (-.07, -.5, -.14, 8, 9, 0), (10, 8, 0), (-.75, 2.5, 2.0), ((.25, -.1, .96), (.3, -.94, -.15)), (-.9, -.4, 0)),
                                    (1, (-.08, -.53, -.13, 9, 13, 0), (12, 16, 0), (-.1, 2.1, 1.75), ((.5, -.38, .78), (.25, -.85, -.5)), (-.9, -.3, .1))):
    fast.put(12 + f, dict(hips=hips, chest=chest, head=(-2, turn(hips[4], chest[1]), 0), R=R, sword=sword, eR=e))
fast.put(11, dict(cL=(1.8, 2.2, .6), eL=p.OUT))
fast.put(14, deeper(E, hips=(0, -.03, .01, 1, 2, 0), chest=(1, 3, 0), head=(0, -5, 0)))
fast.put(18, E)
fast.put(22, RET)

# ---- Delayed cut
L, E = p.LATE_UP, p.LATE_END
late = Clip(33, 51, 12, front=.65, back=E["fL"], rest=8, draw=0)
late.put(3, dict(cL=(1.3, 2.35, 1.2), eL=(.7, -.65, -.2)))
late.put(6, dict(hips=(-.06, -.32, -.15, 3, -4, 1), chest=(8, -4, 2), head=(2, 6, -2), **both((-1.05, 2.9, 1.55), (.02, .6, .8), (0, -.8, .6), (-.9, -.45, -.1), (.85, -.5, 0))))
late.put(9, both((-.4, 4.5, 1.35), (0, .97, .2), (0, -.2, .97), (-.95, -.25, .2), (.95, -.25, .2)))
late.put(13, {**L, **both((-.12, 5.3, .05), (0, .7, -.7), (0, .7, .7), (-.95, .05, .3), (.95, .05, .3))})
late.put(20, deeper(L, hips=(0, -.02, -.04, -1, 0, 0), chest=(-2, 0, 0), head=(1, 0, 0)))
late.put(29, deeper(L, hips=(0, -.04, .02, -2, 0, 0), chest=(-4, 0, 0), head=(2, 0, 0)))
late.borrow(attack4, 11, -3, 2, {-3: -.3, -2: -.2, 0: -.12, 2: -.06})
late.put(35, dict(head=(-20, 0, 0)))
late.put(41, E)
for f, hand in ((43, (.3, 3.3, 1.25)), (45, (.85, 2.65, 1.3)), (47, (1.4, 2.3, .85)), (49, (1.75, 2.2, 0))): late.put(f, dict(cL=hand, eL=(.8, -.5, -.3)))
late.put(47, {**ONE, "hips": (-.08, -.4, -.05, 6, 0, 1), "chest": (16, 0, 2), "head": (-2, 0, -3), "R": (-1.3, 2.0, 1.25), "sword": ((-.12, -.3, .95), (0, -.95, -.3))})

# ---- Red sweep
U, E = p.RED_UP, p.RED_END
red = Clip(27, 48, 10, front=.6, back=E["fL"], rest=10, draw=.25)
red.put(4, dict(hips=(0, -.4, -.2, 5, -16, 0), chest=(13, -14, 2), head=(0, 28, -2), R=(-2.5, 2.15, -.1), eR=(-.6, -.4, -.7), sword=((-.8, -.12, .58), (-.3, -.8, -.4)), cL=(1.5, 2.2, .9), eL=(.7, -.5, -.4)))
red.put(7, dict(R=(-2.4, 2.25, -.95), eR=(-.6, -.45, -.65), sword=((-1, 0, -.1), (-.15, -.55, .8))))
red.put(10, U)
red.put(17, deeper(U, hips=(0, -.05, 0, 1, -3, 0), chest=(1, -3, 0), head=(0, 6, 0)))
red.put(23, deeper(U, hips=(.02, -.08, .03, 1, -6, 0), chest=(1, -5, 0), head=(-1, 10, 0)))
for f, hips, chest, R, sword, e in ((-3, (.04, -.9, -.36, 11, -38, 0), (16, -42, 0), (-2.35, 2.38, -1.0), ((-.95, .02, -.3), (-.3, 0, .95)), (-.6, -.55, -.55)),
                                    (-2, (0, -.88, -.28, 11, -24, 0), (15, -34, 0), (-2.5, 2.45, .0), ((-.97, 0, .22), (.22, 0, .97)), (-.6, -.65, -.4)),
                                    (-1, (-.04, -.86, -.22, 11, -6, 0), (14, -18, 0), (-2.0, 2.52, 1.2), ((-.66, 0, .75), (.75, 0, .66)), (-.65, -.7, -.2)),
                                    (0, (-.07, -.85, -.18, 10, 12, 0), (13, 4, 0), (-.95, 2.6, 1.95), ((.0, 0, 1), (1, 0, 0)), (-.65, -.75, 0)),
                                    (1, (-.09, -.84, -.15, 10, 28, 0), (13, 24, 0), (.2, 2.66, 2.0), ((.7, .03, .7), (.7, 0, -.7)), (-.6, -.75, .15)),
                                    (2, (-.1, -.83, -.14, 9, 37, 0), (12, 38, 0), (1.0, 2.72, 1.55), ((.98, .08, .1), (.1, 0, -.98)), (-.6, -.75, .25))):
    red.put(27 + f, dict(hips=hips, chest=chest, head=(-4, turn(hips[4], chest[1]) * .95, 0), R=R, sword=sword, eR=e))
red.put(25, dict(cL=(1.4, 2.35, 1.25), eL=(.7, -.6, -.3))); red.put(27, dict(cL=(1.8, 2.25, .5), eL=p.OUT)); red.put(29, dict(cL=(1.9, 2.3, -.05), eL=p.BACK))
red.put(31, deeper(E, hips=(0, -.02, .02, 0, 4, 0), chest=(0, 5, 0), head=(0, -6, 0)))
red.put(37, E)
red.put(40, dict(R=(.45, 2.35, 1.65), eR=(-.8, -.5, .1), sword=((.75, -.2, .6), (.25, -.9, -.3))))
red.put(43, RET)

# ---- Blue thrust
U, E = p.BLUE_UP, p.BLUE_END
blue = Clip(20, 41, 7, front=1.15, back=E["fL"], rest=10, draw=.1)
blue.put(3, dict(hips=(-.1, -.3, -.25, 2, -18, 1), chest=(8, -12, 2), head=(4, 26, -2), R=(-2.0, 2.35, -.15), eR=(-.7, -.1, -.7), sword=((-.05, -.1, .98), (0, -.98, -.1)), cL=(1.55, 2.5, 1.15), eL=(.7, -.6, -.4)))
blue.put(7, U)
blue.put(16, deeper(U, hips=(0, -.07, .0, 0, -5, 0), chest=(0, -4, 0), head=(0, 8, 0), R=(-.04, 0, -.12)))
for f, w, hips, chest in ((-2, .2, (-.08, -.6, -.35, 6, -28, 0), (6, -24, 0)), (-1, .6, (-.07, -.7, -.05, 9, -8, 0), (9, -8, 0)), (0, .96, (-.06, -.8, .15, 11, 8, 0), (12, 12, 0))):
    blue.put(20 + f, dict(hips=hips, chest=chest, head=(-3 * w, turn(hips[4], chest[1]), 0), R=stab(U, E, w), eR=mix(p.COCK, p.DRIVE, w), sword=E["sword"]))
blue.put(18, dict(cL=(1.45, 2.65, 1.2), eL=(.6, -.6, -.5))); blue.put(20, dict(cL=(1.75, 2.3, .4), eL=p.OUT))
blue.put(22, deeper(E, hips=(0, -.05, .05, 1, 2, 0), chest=(2, 3, 0), head=(-1, -5, 0)))
blue.put(30, E)
blue.put(33, dict(R=(-1.35, 2.7, 1.9), eR=(-.85, -.35, -.3), sword=((.05, 0, 1), p.FLAT)))
blue.put(36, {**RET, "hips": (-.1, -.34, 0, 4, 2, 1), "chest": (12, 4, 2), "head": (3, -5, -3), "R": (-1.7, 2.2, 1.0), "eR": (-.8, -.3, -.5), "sword": ((-.1, -.15, .97), (0, -.98, -.15))})

CLIPS = dict(quick=quick, sweep=sweep, heavy=heavy, fast=fast, late=late, red=red, blue=blue)
