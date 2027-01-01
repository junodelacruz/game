"""Combo attack 1: a diagonal cut, upper right to lower left. From the user's videos combo1 and fullcombo: the blade
goes up and back over the head, the right foot lands first, then hips, chest, arm and blade unfold over it.
The root has gone 2 by frame 10 (Config/Attack); z is how far forward in the scene."""
from setup import IDLE
from moves import shift
HIT, CHAIN, END = 9, 16, 26
STEP = ((4, 0), (10, 2))
MARKERS = [(6, "SlashStart"), (8, "FootDown"), (11, "SlashEnd")]
BODY_FIRST = False                                                  # approved as keyed this way; see controls.clip
UPPER, OUT = (-.85, -.35, -.35), (.55, .05, -.85)           # where the elbows point

# What attack 2 starts from
HELD = dict(hips=(-.12, -.62, 1.72, 12, 24, 0), chest=(16, 30, 0), head=(-6, -42, 0),
            fR=(-.85, 2.4, 0, 0, -8), fL=(.85, .05, 0, 46, 20),
            R=(.95, 1.9, 2.75), eR=(-.9, -.3, .2), L=(2.05, 2.0, .3), eL=OUT,
            sword=((.93, -.3, .02), (-.05, -.2, -.95)))
rows = [(0, IDLE),
    # feet: the right one reaches out and lands before the cut
    (2, dict(fR=(-.8, .38, 0, 12, -6))), (5, dict(fR=(-.84, 1.3, .36, 0, -8))), (8, dict(fR=(-.85, 2.4, 0, 0, -8))),
    (5, dict(fL=(.8, -.49, 0, 22, 8))), (8, dict(fL=(.82, -.3, 0, 42, 14))), (11, dict(fL=(.85, .05, 0, 46, 20))),
    # the weight sinks back on the left leg, falls forward, and lands
    (3, dict(hips=(.02, -.34, -.1, 2, -18, 1), chest=(4, -16, 2), head=(4, 28, -2))),
    (5, dict(hips=(0, -.36, .3, 3, -24, 0), chest=(2, -24, 0), head=(4, 42, 0))),
    (7, dict(hips=(-.08, -.52, 1.12, 8, -8, 0), chest=(6, -22, 0), head=(2, 26, 0))),
    (9, dict(hips=(-.12, -.66, 1.66, 12, 16, 0), chest=(16, 14, 0), head=(-4, -22, 0))),
    (11, dict(hips=(-.12, -.72, 1.78, 13, 27, 0), chest=(20, 34, 0), head=(-8, -48, 0))),
    # the sword arm
    (2, dict(R=(-2.55, 2.9, .1), eR=(-.7, -.4, -.5), sword=((-.3, .5, .8), (-.2, .5, -.5)))),
    (4, dict(R=(-2.35, 4.35, -.15), eR=UPPER, sword=((.1, .85, -.45), (-.2, -.3, -.8)))),
    (6, dict(R=(-2.15, 4.55, .35), eR=UPPER, sword=((.3, .62, -.72), (-.3, .5, .4)))),
    (7, dict(R=(-2.1, 4.35, 1.3), eR=UPPER, sword=((-.3, .92, -.1), (-.1, .1, .95)))),
    (8, dict(R=(-1.7, 3.55, 2.65), eR=(-.9, -.4, -.1), sword=((-.55, .6, .6), (.3, -.5, .8)))),
    (9, dict(R=(-.95, 2.65, 3.35), eR=(-.9, -.35, .1), sword=((-.12, -.05, 1), (.55, -.85, 0)))),
    (10, dict(R=(-.15, 2.0, 3.3), eR=(-.9, -.3, .1), sword=((.5, -.45, .72), (.5, -.55, -.6)))),
    (12, dict(R=(.85, 1.75, 2.85), eR=(-.9, -.3, .2), sword=((.92, -.38, .1), (.05, -.2, -.95)))),
    # the free arm: forward against the wind-up, thrown back by the cut
    (4, dict(L=(1.7, 2.3, .6), eL=OUT)), (6, dict(L=(1.85, 2.2, 1.5), eL=OUT)), (8, dict(L=(1.95, 1.95, 1.6), eL=OUT)),
    (9, dict(L=(2.05, 1.9, 1.25), eL=OUT)), (10, dict(L=(2.1, 1.9, .8), eL=OUT)), (12, dict(L=(2.1, 2.05, .2), eL=OUT)),
    (CHAIN, HELD),
    # and back to the idle
    (17, dict(fL=(.85, .05, .02, 50, 20))), (20, dict(fL=(.84, .85, .22, 38, 12))), (23, dict(fL=(.8, 1.51, 0, 20, 6))),
    (22, dict(fR=(-.85, 2.4, 0, 0, -8))), (24, dict(fR=(-.82, 2.42, .08, 0, -7))),
    (19, dict(R=(.1, 1.95, 3.45), eR=(-.9, -.3, .1))),
    (21, dict(hips=(-.1, -.3, 1.9, 5, 9, 1), chest=(14, 11, 2), head=(2, -18, -2), R=(-1.3, 1.95, 2.95), eR=(-.9, -.3, -.3), L=(1.8, 2.15, 1.4), sword=((.15, -.45, .9), (.1, -.9, -.4)))),
    (END, shift(IDLE, 2.0))]
