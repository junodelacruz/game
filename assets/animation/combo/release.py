"""Charged release: attack 1's cut on a long stride, drawn back to the hip, then a leaping thrust on one straight line
(the finisher's). Starts where the charge holds. The root goes 3.5 by frame 6 and 11 by frame 15 (Config/Attack)."""
from setup import IDLE
from moves import shift, mix
import charge
HIT, RECOVER, END = 4, 21, 30
STEP = ((0, 0), (6, 3.5), (10, 3.5), (15, 11))
MARKERS = [(1, "SlashStart"), (5, "FootDown"), (6, "SlashEnd"), (11, "SlashStart2"), (15, "FootDown"), (16, "SlashEnd2")]
UP, OUT = (-.85, -.35, -.35), (.55, .05, -.85)
COCK, DRIVE, AIM = (-.8, 0, -.6), (-.9, -.4, -.1), (.6, -.75, -.25)
ON, FLAT = (.7, .7, 5.45), (0, -1, 0)


def stab(z, hips, e):
    """The sword fist on the thrust's line, z in front of the hips."""
    return dict(R=mix((-1.9, 2.35, hips - 1.56), (-.98, 3.05, hips + 2.65), (z + 1.56) / 4.21), eR=e, sword=(ON, FLAT))


LUNGE = dict(hips=(-.06, -.8, 10.85, 11, 12, 0), chest=(13, 19, 0), head=(-7, -24, 0), fL=(.72, 11.95, 0, 0, 0), fR=(-.85, 9.15, 0, 42, -18),
             cL=(1.8, 2.3, -.1), eL=OUT, **stab(2.5, 10.85, DRIVE))
rows = [(0, charge.HELD),
    # feet: one stride onto the right, then off it in a leap that lands on the left
    (3, dict(fR=(-.85, 3.1, .3, -6, -8))), (5, dict(fR=(-.85, 4.0, 0, 0, -8))), (10, dict(fR=(-.85, 4.0, 0, 6, -10))), (12, dict(fR=(-.85, 4.9, .25, 50, -14))),
    (13, dict(fR=(-.85, 6.5, .4, 55, -16))), (15, dict(fR=(-.85, 9.0, 0, 46, -18))), (17, dict(fR=(-.85, 9.15, 0, 42, -18))),
    (1, dict(fL=(.82, -.4, 0, 34, 12))), (3, dict(fL=(.83, .5, .12, 50, 14))), (6, dict(fL=(.85, 1.65, 0, 46, 20))), (9, dict(fL=(.85, 1.9, 0, 46, 14))),
    (11, dict(fL=(.8, 4.2, .4, 30, 6))), (13, dict(fL=(.75, 9.0, .5, 0, 2))), (15, dict(fL=(.72, 11.95, 0, 0, 0))),
    # the cut: hips, chest, arm, blade
    (1, dict(hips=(.02, -.6, .35, 7, -24, 0), chest=(6, -30, 0), head=(0, 50, 0))),
    (2, dict(hips=(-.04, -.52, 1.0, 9, -10, 0), chest=(7, -22, 0), head=(0, 30, 0))),
    (4, dict(hips=(-.12, -.64, 2.45, 12, 16, 0), chest=(16, 14, 0), head=(-4, -22, 0))),
    (6, dict(hips=(-.12, -.72, 3.2, 13, 27, 0), chest=(19, 33, 0), head=(-8, -48, 0))),
    # drawn back over the front leg
    (8, dict(hips=(-.16, -.66, 3.35, 6, 2, 0), chest=(10, 2, 0), head=(-2, -2, 0))),
    (10, dict(hips=(-.2, -.74, 3.4, 3, -32, 0), chest=(5, -28, 0), head=(4, 54, 0))),
    # and the leap
    (12, dict(hips=(-.18, -.55, 5.4, 9, -24, 0), chest=(8, -30, 0), head=(2, 50, 0))),
    (13, dict(hips=(-.14, -.52, 7.7, 11, -8, 0), chest=(9, -16, 0), head=(0, 22, 0))),
    (14, dict(hips=(-.1, -.66, 9.7, 11, 7, 0), chest=(11, 7, 0), head=(-3, -8, 0))),
    (16, dict(hips=(-.06, -.88, 10.8, 12, 13, 0), chest=(15, 21, 0), head=(-9, -26, 0))),
    (2, dict(R=(-2.1, 4.3, 1.15), eR=UP, sword=((-.3, .92, -.1), (-.1, .1, .95)))),
    (3, dict(R=(-1.75, 3.45, 2.95), eR=(-.9, -.45, -.3), sword=((-.55, .6, .6), (.3, -.5, .8)))),
    (4, dict(R=(-.95, 2.65, 4.1), eR=(-.9, -.45, -.1), sword=((-.12, -.05, 1), (.55, -.85, 0)))),
    (5, dict(R=(-.1, 2.0, 4.5), eR=(-.9, -.3, .1), sword=((.5, -.45, .72), (.5, -.55, -.6)))),
    (6, dict(R=(.75, 1.75, 4.4), eR=(-.9, -.3, .2), sword=((.9, -.38, .2), (.1, -.2, -.95)))),
    (7, dict(R=(.5, 1.95, 4.7), eR=(-.9, -.3, .1), sword=((.7, -.25, .65), (.1, -.85, -.4)))),
    (8, dict(R=(-.55, 2.35, 4.75), eR=(-.9, -.3, -.2), sword=((.3, -.05, .95), (0, -1, 0)))),
    (9, dict(R=(-1.5, 2.4, 3.2), eR=(-.9, -.1, -.45), sword=(ON, FLAT))),
    *((f, stab(z, h, e)) for f, z, h, e in ((10, -1.2, 3.4, COCK), (11, -1.3, 4.1, COCK), (12, -1.1, 5.4, COCK), (13, .5, 7.7, COCK), (14, 1.9, 9.7, DRIVE), (16, 2.65, 10.8, DRIVE))),
    (2, dict(L=(1.75, 2.1, 2.1), eL=OUT)), (4, dict(L=(2.0, 1.9, 2.0), eL=OUT)), (6, dict(L=(2.0, 1.95, 2.0), eL=OUT)),
    (8, dict(cL=(1.6, 2.35, .9), eL=(.6, -.5, -.6))), (9, dict(cL=(1.35, 2.7, 1.4), eL=AIM)), (10, dict(cL=(1.15, 3.0, 1.65), eL=AIM)), (12, dict(cL=(1.15, 3.05, 1.65), eL=AIM)),
    (13, dict(cL=(1.45, 2.6, 1.3), eL=(.6, -.6, -.5))), (14, dict(cL=(1.75, 2.25, .65), eL=(.6, -.3, -.7))), (15, dict(cL=(1.8, 2.25, .15), eL=OUT)), (16, dict(cL=(1.8, 2.3, -.12), eL=OUT)),
    (18, LUNGE), (RECOVER, LUNGE | dict(hips=(-.06, -.74, 10.8, 10, 11, 0), chest=(12, 17, 0), head=(-5, -21, 0))),
    # and back to the idle
    (22, dict(fR=(-.85, 9.15, .03, 44, -18))), (24, dict(fR=(-.84, 10.5, .22, 24, -10))), (26, dict(fR=(-.8, 11.38, 0, 0, -6))),
    (25, dict(fL=(.72, 11.95, 0, 0, 0))), (27, dict(fL=(.76, 11.2, .14, 8, 4))), (29, dict(fL=(.8, 10.51, 0, 20, 6))),
    (25, dict(hips=(-.1, -.36, 11.0, 4, 2, 1), chest=(12, 4, 2), head=(3, -5, -3), R=(-1.6, 2.35, 12.0), eR=(-.8, -.3, -.5),
              L=(1.85, 2.2, 11.0), eL=(.6, -.2, -.8), sword=((-.1, -.15, .97), (0, -.98, -.15)))),
    (END, shift(IDLE, 11))]
