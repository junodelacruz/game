"""Combo attack 4, the last: overhead, straight down. From the user's videos combo4 and fullcombo: both hands carry the
sword from the upper left to right above the head, the body stretches, the right foot steps, and everything drops.
Starts where attack 3 holds. The root has gone 3 by frame 12 (Config/Attack). The cut stays on one upright plane."""
from setup import IDLE
from moves import shift, both
import attack3
HIT, RECOVER, END = 11, 21, 32
STEP = ((5, 0), (12, 3))
MARKERS = [(8, "SlashStart"), (11, "FootDown"), (13, "SlashEnd")]
START = shift(attack3.HELD, -2)
uR, uL, dR, dL = (-.95, .05, .3), (.95, .05, .3), (-.85, -.45, -.25), (.85, -.45, -.25)
X = -.12                                                            # the plane of the cut

LOW = dict(hips=(-.06, -.9, 2.55, 16, 0, 0), chest=(24, 0, 0), head=(-18, 0, 0),
           fR=(-.85, 3.4, 0, 0, -8), fL=(.85, .95, 0, 48, 14),
           **both((X, 1.85, 5.0), (0, -.25, .97), (0, -.97, -.25), dR, dL))
rows = [(0, START),
    # feet: a long step with the right, landing with the blade
    (2, dict(fR=(-.85, -1.4, 0, 42, -20))), (6, dict(fR=(-.85, .9, .5, 12, -12))), (9, dict(fR=(-.85, 2.9, .3, -10, -8))), (11, dict(fR=(-.85, 3.4, 0, 0, -8))),
    (5, dict(fL=(.85, .25, 0, 0, 8))), (9, dict(fL=(.85, .45, 0, 34, 10))), (13, dict(fL=(.85, .95, 0, 48, 14))),
    # stretch up and back, then drop
    (4, dict(hips=(.04, -.14, .1, -3, 2, 0), chest=(-8, 2, 0), head=(6, -2, 0))),
    (7, dict(hips=(0, -.06, .95, -5, 0, 0), chest=(-13, 0, 0), head=(10, 0, 0))),
    (9, dict(hips=(-.04, -.3, 1.85, 3, 0, 0), chest=(-4, 0, 0), head=(2, 0, 0))),
    (11, dict(hips=(-.06, -.78, 2.45, 14, 0, 0), chest=(20, 0, 0), head=(-14, 0, 0))),
    (13, dict(hips=(-.06, -.98, 2.62, 18, 0, 0), chest=(28, 0, 0), head=(-20, 0, 0))),
    # the sword: round to the middle, over the head, and straight down
    (3, both((.15, 5.0, .95), (.2, .9, -.35), (-.3, .3, .5), (-.9, -.35, .2), (.9, -.35, .2))),
    (5, both((X, 5.35, .55), (.03, .6, -.8), (0, .8, .6), (-.92, -.15, .25), (.92, -.15, .25))),
    (7, both((X, 5.4, .7), (0, .35, -.94), (0, .94, .35), uR, uL)),
    (8, both((X, 5.5, 1.5), (0, .8, -.6), (0, .6, .8), uR, uL)),
    (9, both((X, 5.0, 2.9), (0, .96, .28), (0, -.28, .96), (-.95, -.15, .2), (.95, -.15, .2))),
    (10, both((X, 4.1, 4.15), (0, .5, .87), (0, -.87, .5), (-.9, -.35, 0), (.9, -.35, 0))),
    (11, both((X, 2.95, 4.95), (0, -.05, 1), (0, -1, -.05), dR, dL)),
    (12, both((X, 2.2, 5.1), (0, -.28, .96), (0, -.96, -.28), dR, dL)),
    (13, both((X, 1.75, 5.1), (0, -.3, .95), (0, -.95, -.3), dR, dL)),
    (16, LOW), (RECOVER, LOW | dict(hips=(-.06, -.83, 2.6, 15, 0, 0), chest=(21, 0, 0), head=(-16, 0, 0),
                                  **both((X, 1.95, 5.02), (0, -.22, .97), (0, -.97, -.22), dR, dL))),
    # and back to the idle, pushing up off the front leg
    (23, dict(fL=(.85, .95, .02, 50, 14))), (26, dict(fL=(.84, 1.9, .2, 34, 10))), (29, dict(fL=(.8, 2.51, 0, 20, 6))),
    (28, dict(fR=(-.85, 3.4, 0, 0, -8))),
    (24, dict(L=(.5, 2.0, 4.5), eL=dL)),
    (26, dict(hips=(-.08, -.4, 2.8, 6, 0, 1), chest=(16, 0, 2), head=(-2, 0, -3), R=(-1.2, 2.0, 4.35), eR=(-.9, -.3, -.3),
              L=(1.5, 2.15, 3.5), eL=(.8, -.2, -.6), sword=((-.12, -.3, .95), (0, -.95, -.3)))),
    (END, shift(IDLE, 3))]
