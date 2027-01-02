"""The hit reactions' poses, built from the guard's approved motions: knocked back and folded, or thrown open. All from the
idle. cR and cL are places on the chest, so the clips without legs look the same."""
from setup import IDLE
from poses import but, nudge, only
OUT, SW = (.75, -.3, -.55), (-.75, -.3, -.5)
FEET = dict(fR=IDLE["fR"], fL=IDLE["fL"])

# From the front: the hips jolt back, the chest folds round the blow, sword arm flung wide, free arm pulled in
FRONT = dict(hips=(0, -.42, -.5, 10, -8, 0), chest=(26, -24, 0), head=(14, 20, 0), fR=(-.8, .38, 0, 0, -6), fL=(.8, -.49, 0, 30, 6),
             cR=(-2.5, 2.9, .3), eR=SW, cL=(1.75, 3.0, 1.15), eL=OUT, sword=((-.75, -.15, .6), (-.1, -.95, -.3)))
# From the left: spun and bent to the right, the head late, the left shoulder driven forward
LEFT = dict(hips=(-.3, -.34, -.1, 3, -24, 4), chest=(12, -34, 16), head=(6, 32, 10), fR=(-.8, .38, 0, 0, -6), fL=(.8, -.49, 0, 34, -6),
            cR=(-2.45, 2.65, -.3), eR=SW, cL=(1.9, 3.3, 1.0), eL=OUT, sword=((-.8, -.3, -.2), (0, -.9, .3)))
# From the right: the other way, the sword arm driven across the front
RIGHT = dict(hips=(.3, -.34, -.1, 3, 24, -2), chest=(12, 34, -14), head=(6, -32, -10), fR=(-.8, .38, 0, 12, 6), fL=(.8, -.49, 0, 14, 18),
             cR=(-1.75, 2.8, 1.25), eR=SW, cL=(2.45, 3.0, -.2), eL=OUT, sword=((-.25, -.1, .95), (-.2, -.95, -.15)))
# Stagger, seen without its legs: thrown open, then hanging over them
REELED = dict(hips=(-.1, -.2, -.2, -4, -14, 0), chest=(-26, -34, 0), head=(-18, 24, 0), **FEET,
              cR=(-2.65, 3.9, -.3), eR=(-.5, -.7, -.5), cL=(2.5, 4.0, .6), eL=(.5, -.7, -.5), sword=((-.8, .4, -.4), (.1, -.9, -.3)))
DAZED = dict(hips=(-.1, -.4, -.1, 6, -6, 0), chest=(32, -14, 5), head=(22, 10, 4), **FEET,
             cR=(-2.1, 2.45, .75), eR=(-.7, -.2, -.6), cL=(1.95, 2.5, .8), eL=OUT, sword=((-.45, -.27, .8), (0, -.9, -.4)))
# Parried: the blade thrown up and back over the shoulder, the body pulled open after it, and a step to catch it
THROWN = dict(hips=(-.1, -.3, -.5, -8, -26, 0), chest=(-14, -36, 0), head=(-4, 38, 0), fR=(-.8, .3, .2, -18, -14), fL=(.8, -.49, 0, 22, 2),
              cR=(-2.35, 4.35, -.3), eR=(-.55, -.7, -.4), cL=(2.2, 3.0, .95), eL=OUT, sword=((-.45, .5, -.74), (.1, -.8, -.6)))
OPENED = dict(hips=(-.1, -.56, -.75, 8, -34, 0), chest=(14, -26, 0), head=(4, 48, 0), fR=(-1.1, -1.35, 0, 10, -36), fL=(.8, -.49, 0, 8, 2),
              cR=(-2.6, 2.8, -.2), eR=SW, cL=(2.0, 2.9, .9), eL=OUT, sword=((-.6, -.25, -.76), (.1, -.95, .2)))
REST = dict(cR=(-2.02, 2.25, .05), eR=(-.6, -.2, -.8), cL=(1.72, 2.42, .05), eL=(.6, -.2, -.8))      # the idle's hands, on the chest
KEYS = [FRONT, LEFT, RIGHT, REELED, DAZED, THROWN, OPENED]


def flinch(P):
    """In on frame 2, the head a frame late, a moment's weight, and back in the idle on frame 9."""
    mid = lambda k, w: tuple(a + (b - a) * w for a, b in zip(IDLE[k], P[k]))
    return [(0, IDLE), (0, REST), (1, dict(head=mid("head", .25))),
            (2, only(P, "hips", "chest", "fR", "fL", "cR", "eR", "cL", "eL", "sword")), (3, only(P, "head")),
            (4, dict(hips=mid("hips", .9), chest=mid("chest", .92), **only(P, "cR", "eR", "cL", "eL", "sword"))),
            (7, dict(hips=mid("hips", .15))), (8, dict(chest=mid("chest", .06))), (9, IDLE), (9, REST)]
