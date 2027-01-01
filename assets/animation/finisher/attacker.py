"""The attacker: walk up, sink into the wind-up, run through, hold, rip it straight out, wipe, settle.
z is how far forward in the scene; the root has gone WALK (3) by frame 28. Videos were acted in slow motion: the
order and the weight are theirs, the speed is the game's."""
from setup import IDLE
HIT, PULL, END = 46, 89, 170
FLAT = (0, -1, 0)
BACK, DEEP, ON = (-1.6, 2.35, .8), (-.95, 3.05, 6.25), (.65, .7, 5.45)   # the stab's line, from the hip up into the chest, and the blade along it


def on(z):
    """The fist on the stab's line, so that it goes in and comes out dead straight."""
    w = (z - BACK[2]) / (DEEP[2] - BACK[2]); return tuple(p + (q - p) * w for p, q in zip(BACK, DEEP))


LOW, LOWE = (-.3, -.35, .89), (0, -.93, -.35)


def shift(P, z):
    Q = dict(P)
    for k in ("hips", "R", "L"): v = list(Q[k]); v[2] += z; Q[k] = tuple(v)
    for k in ("fR", "fL"): v = list(Q[k]); v[1] += z; Q[k] = tuple(v)
    return Q


W = lambda f, x, y, z, **k: (f, dict(R=(x, y, z), **k))
S = lambda f, z, e, **k: (f, dict(R=on(z), eR=e, sword=(ON, FLAT), **k))
COCK, DRIVE = (-.8, 0, -.6), (-.9, -.4, -.1)
rows = [(0, IDLE),
    # ---- feet: three heavy steps, the lunge, back out of it, and round into the idle
    (2, dict(fL=(.8, -.49, 0, 24, 6))), (5, dict(fL=(.78, .1, .32, 30, 5))), (8, dict(fL=(.72, 1.05, .3, -4, 4))), (11, dict(fL=(.7, 1.5, 0, -8, 4))), (13, dict(fL=(.7, 1.5, 0, 0, 4))),
    (9, dict(fR=(-.8, .38, 0, 8, -6))), (12, dict(fR=(-.78, .5, .1, 30, -6))), (15, dict(fR=(-.75, 1.3, .34, 20, -10))), (18, dict(fR=(-.8, 1.75, .14, -6, -18))), (20, dict(fR=(-.85, 1.85, 0, 0, -24))),
    (19, dict(fL=(.7, 1.5, 0, 14, 4))), (22, dict(fL=(.7, 1.85, .2, 28, 4))), (26, dict(fL=(.72, 3.1, .3, 0, 5))), (30, dict(fL=(.75, 3.55, 0, 0, 5))),
    (39, dict(fL=(.75, 3.55, 0, 0, 5))), (42, dict(fL=(.74, 3.85, .3, 4, 3))), (45, dict(fL=(.72, 4.6, .1, -8, 0))), (46, dict(fL=(.72, 4.7, 0, 0, 0))),
    (41, dict(fR=(-.85, 1.85, 0, 0, -24))), (46, dict(fR=(-.85, 1.87, 0, 30, -20))), (50, dict(fR=(-.85, 1.95, 0, 40, -18))),
    (88, dict(fR=(-.85, 1.95, 0, 42, -18))), (92, dict(fR=(-.9, 1.9, 0, 0, -28))),
    (89, dict(fL=(.72, 4.7, 0, 0, 0))), (93, dict(fL=(.74, 4.25, .16, -10, 3))), (97, dict(fL=(.78, 3.75, 0, 0, 8))),
    # ---- hips and chest: the weight goes first
    (5, dict(hips=(-.06, -.1, .42, 5, -4, 1), chest=(10, 6, 2), head=(3, -2, -2))),
    (11, dict(hips=(0, -.3, 1.05, 6, 6, 0), chest=(12, -8, 0), head=(0, 2, 0))),
    (16, dict(hips=(-.06, -.1, 1.72, 5, 2, 0), chest=(10, -4, 0), head=(2, 2, 0))),
    (21, dict(hips=(-.14, -.34, 2.25, 5, -10, 0), chest=(12, 2, 0), head=(0, 8, 0))),
    (26, dict(hips=(-.12, -.28, 2.58, 2, -20, 0), chest=(8, -12, 0), head=(4, 28, 0))),
    (34, dict(hips=(-.22, -.6, 2.52, 0, -34, 0), chest=(6, -24, 0), head=(6, 50, 0))),
    (40, dict(hips=(-.26, -.72, 2.36, -2, -38, 0), chest=(4, -30, 0), head=(6, 58, 0))),
    (43, dict(hips=(-.2, -.66, 2.75, 6, -14, 0), chest=(8, -30, 0), head=(4, 42, 0))),
    (46, dict(hips=(-.1, -.7, 3.3, 10, 6, 0), chest=(10, 6, 0), head=(-2, -6, 0))),
    (49, dict(hips=(-.06, -.86, 3.6, 11, 12, 0), chest=(14, 20, 0), head=(-8, -24, 0))),
    (55, dict(hips=(-.06, -.78, 3.5, 10, 10, 0), chest=(12, 17, 0), head=(-6, -20, 0))),
    (68, dict(hips=(-.06, -.74, 3.45, 9, 9, 0), chest=(12, 15, 0), head=(-4, -18, 0))),
    (74, dict(hips=(-.04, -.86, 3.62, 11, 12, 0), chest=(16, 19, 0), head=(-10, -24, 0))),      # leans on it once more
    (82, dict(hips=(-.05, -.82, 3.57, 10, 11, 0), chest=(14, 18, 0), head=(-8, -22, 0))),
    (88, dict(hips=(-.08, -.95, 3.6, 12, 8, 0), chest=(18, 14, 0), head=(-10, -18, 0))),        # gathers
    (91, dict(hips=(-.16, -.74, 3.0, 0, -16, 0), chest=(6, -8, 0), head=(4, 18, 0))),
    (94, dict(hips=(-.22, -.58, 2.6, -8, -32, 0), chest=(-4, -24, 0), head=(12, 44, 0))),
    (99, dict(hips=(-.24, -.66, 2.5, -4, -34, 0), chest=(4, -26, 0), head=(8, 48, 0))),
    (110, dict(hips=(-.16, -.3, 2.72, 0, -18, 0), chest=(8, -12, 0), head=(4, 20, 0))),
    (120, dict(hips=(-.12, -.26, 2.8, 2, -8, 0), chest=(10, -8, 0), head=(12, 24, 0))),
    (142, dict(hips=(-.16, -.32, 2.72, 1, -20, 0), chest=(9, -16, 0), head=(12, 18, 0))),
    (150, dict(hips=(-.16, -.3, 2.8, 2, -12, 0), chest=(8, -14, 0), head=(6, 12, 0))),
    (160, dict(hips=(-.1, -.2, 2.95, 1, -2, 1), chest=(11, -2, 3), head=(8, 2, -3))),
    # ---- the sword hand. From the wind-up to the end of the pull it runs on one line
    W(5, -2.0, 1.95, .35, sword=(LOW, LOWE)), W(11, -1.95, 1.95, .75), W(16, -1.95, 2.0, 1.55), W(21, -1.9, 2.1, 1.85, sword=((-.22, -.25, .94), (0, -.96, -.25))),
    W(28, -1.8, 2.35, 1.95, eR=COCK, sword=((.02, -.02, 1), FLAT)), S(35, 1.05, COCK), S(41, .8, COCK), S(43, 1.9, COCK), S(46, 5.0, DRIVE),
    S(49, 6.25, DRIVE), S(55, 6.15, DRIVE), S(68, 6.1, DRIVE), S(74, 6.27, DRIVE), S(82, 6.22, DRIVE), S(88, 6.27, DRIVE),
    S(93, 1.55, COCK), S(99, 1.3, COCK),
    # the blade comes up before the eyes, is laid in the crook of the left arm, and drawn out along itself
    W(109, -1.35, 2.95, 3.75, eR=(-.9, -.5, 0), sword=((.1, .9, .42), (0, -.42, .9))),
    W(117, -1.1, 3.27, 4.55, eR=(-.9, -.5, 0), sword=((1, 0, .02), (0, .2, 1))),
    W(122, -1.2, 3.25, 4.52, eR=(-.9, -.5, 0), sword=((1, 0, .03), (0, .2, 1))),
    W(142, -2.45, 3.08, 4.05, eR=(-.9, -.5, -.2), sword=((3.1, .25, .6), (0, .2, 1))),
    W(149, -2.35, 2.1, 3.2, eR=(-.8, -.2, -.5), sword=((-.45, -.55, .7), (0, -.8, -.6))),
    # ---- the free hand: counterweight, aim, thrown back by the stab, then the rag
    (5, dict(L=(1.75, 2.1, .1))), (11, dict(L=(1.72, 2.1, 1.45))), (16, dict(L=(1.72, 2.1, 2.0))), (21, dict(L=(1.7, 2.3, 2.6))),
    (28, dict(L=(1.35, 2.85, 3.7), eL=(.9, -.4, 0))), (35, dict(L=(.95, 3.15, 4.0), eL=(.9, -.4, 0))), (41, dict(L=(.9, 3.2, 3.95), eL=(.9, -.4, 0))),
    (43, dict(L=(1.45, 2.65, 4.1), eL=(.9, -.3, -.1))), (45, dict(L=(2.0, 2.2, 3.75), eL=(.85, -.2, -.35))), (48, dict(L=(2.3, 2.25, 2.75), eL=(.7, -.1, -.7))), (54, dict(L=(2.1, 2.2, 3.0), eL=(.7, -.1, -.7))), (74, dict(L=(2.1, 2.15, 3.1), eL=(.7, -.1, -.7))),
    (88, dict(L=(2.05, 2.15, 3.15), eL=(.7, -.1, -.7))), (95, dict(L=(1.9, 2.6, 3.8), eL=(.85, -.3, -.3))), (100, dict(L=(1.6, 2.5, 3.6), eL=(.9, -.4, 0))),
    (109, dict(L=(1.0, 2.4, 4.2), eL=(.9, -.5, -.1))), (117, dict(L=(.4, 2.35, 4.6), eL=(.5, -1, .1))), (142, dict(L=(.45, 2.37, 4.55), eL=(.5, -1, .1))), (150, dict(L=(1.4, 2.5, 3.6), eL=(.9, -.3, -.3))),
    # ---- feet round into the idle
    (146, dict(fR=(-.9, 1.9, 0, 0, -28))), (149, dict(fR=(-.9, 2.3, .16, 16, -22))), (154, dict(fR=(-.82, 3.38, 0, 0, -6))),
    (155, dict(fL=(.78, 3.75, 0, 0, 8))), (159, dict(fL=(.84, 3.1, .16, 6, 6))), (163, dict(fL=(.8, 2.51, 0, 20, 6))),
    (END, shift(IDLE, 3.0))]
