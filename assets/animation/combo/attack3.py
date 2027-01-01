"""Combo attack 3: a two-handed rising cut, lower right to upper left. From the user's videos combo3 and fullcombo: the
sword falls to the right hip, the left hand joins it there, the left foot steps through, and the legs drive the cut up.
Starts where attack 2 holds. The root has gone 2 by frame 8 (Config/Attack)."""
from setup import IDLE
from moves import shift, both
import attack2
HIT, CHAIN, END = 10, 17, 27
STEP = ((1, 0), (8, 2))
MARKERS = [(7, "SlashStart"), (7, "FootDown"), (12, "SlashEnd")]
START = shift(attack2.HELD, -.5)
eR, eL, eH, eJ = (-.8, -.2, -.45), (.6, -.8, .1), (-.75, -.65, .1), (.75, -.65, .1)

# What attack 4 starts from
HELD = dict(hips=(.04, -.34, 1.66, 0, 11, 0), chest=(-2, 12, 0), head=(2, -20, 0),
            fR=(-.85, .6, 0, 40, -22), fL=(.85, 2.25, 0, 0, 8),
            **both((.3, 4.05, 2.62), (.42, .85, -.3), (.2, .25, -.95), eH, eJ, .42))
rows = [(0, START),
    # feet: the left one comes through and lands as the cut starts
    (1, dict(fL=(.88, -1.25, .05, 48, 16))), (4, dict(fL=(.85, .6, .36, 22, 10))), (7, dict(fL=(.85, 2.25, 0, 0, 8))),
    (3, dict(fR=(-.85, .2, 0, 0, -14))), (8, dict(fR=(-.85, .25, 0, 28, -20))), (12, dict(fR=(-.85, .6, 0, 40, -22))),
    # sink over the right leg, fall onto the left one, push up
    (3, dict(hips=(-.2, -.54, .2, 7, -26, 0), chest=(9, -32, 0), head=(-4, 52, 0))),
    (5, dict(hips=(-.18, -.6, .7, 8, -28, 0), chest=(10, -35, 0), head=(-6, 56, 0))),
    (7, dict(hips=(-.08, -.62, 1.3, 8, -18, 0), chest=(10, -32, 0), head=(-6, 44, 0))),
    (9, dict(hips=(0, -.54, 1.62, 6, 2, 0), chest=(8, -8, 0), head=(-4, 8, 0))),
    (11, dict(hips=(.05, -.34, 1.72, -1, 12, 0), chest=(-4, 13, 0), head=(4, -22, 0))),
    (13, dict(hips=(.05, -.28, 1.7, -2, 14, 0), chest=(-5, 16, 0), head=(4, -26, 0))),
    # the sword falls behind the hip, and the left hand finds it
    (2, dict(R=(-2.35, 2.35, .05), eR=(-.5, -.4, -.7), sword=((-.8, -.5, -.3), (.2, -.75, .1)), L=(1.25, 2.15, 1.45), eL=(.5, -.3, -.8))),
    (4, dict(R=(-1.6, 2.05, 1.0), eR=eR, sword=((-.6, -.35, -.7), (-.1, -.9, .4)), L=(.0, 2.35, 2.1), eL=(.6, -.7, -.3))),
    (6, both((-1.35, 2.1, 1.85), (-.5, -.38, -.78), (-.1, -.85, .5), eR, eL)),
    (7, both((-1.25, 2.05, 2.5), (-.72, -.42, -.25), (-.1, -.6, .75), eR, eL)),
    (8, both((-.95, 2.3, 3.1), (-.62, -.42, .62), (.2, .1, .9), eR, eL)),
    (9, both((-.5, 2.75, 3.4), (-.2, -.15, .97), (.45, .85, .2), (-.8, -.5, -.3), (.75, -.6, .25))),
    (10, both((-.05, 3.3, 3.35), (.25, .35, .9), (.45, .75, -.45), eH, eJ)),
    (11, both((.18, 3.85, 2.95), (.5, .75, .45), (.35, .35, -.85), eH, eJ)),
    (13, both((.35, 4.15, 2.65), (.42, .85, -.35), (.2, .25, -.95), eH, eJ, .42)),
    (CHAIN, HELD),
    # and back to the idle, the left hand letting go first
    (19, dict(fR=(-.85, .6, .02, 42, -22))), (21, dict(fR=(-.84, 1.6, .2, 24, -12))), (24, dict(fR=(-.8, 2.38, 0, 0, -6))),
    (24, dict(fL=(.84, 2.25, 0, 0, 8))), (26, dict(fL=(.8, 1.7, .05, 14, 6))),
    (20, dict(L=(1.15, 3.1, 2.9), eL=(.8, -.5, -.2))),
    (22, dict(hips=(-.04, -.24, 1.85, 0, 4, 1), chest=(7, 4, 2), head=(4, -8, -3), R=(-1.3, 2.9, 3.35), eR=(-.9, -.4, -.3),
              L=(1.65, 2.35, 2.2), eL=(.6, -.2, -.8), sword=((.05, .35, .95), (-.1, -.95, .3)))),
    (END, shift(IDLE, 2))]
