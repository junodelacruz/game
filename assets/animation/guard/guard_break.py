"""Guard break, as long as the stun: smashed up and round in 3 frames, caught on one heavy step back, slumped, then up again."""
from setup import IDLE
from poses import *
END, LOOP = 60, False
rows = [(0, GUARD),
    (2, dict(R=(-1.9, 4.1, .9), eR=(-.5, -.8, -.2), sword=((-.3, .85, -.3), (-.4, .1, .8)))),
    (3, SMASHED),
    (5, only(nudge(SMASHED, hips=(0, .02, -.2, -3, -6, 0), chest=(-4, -4, 0), head=(-4, 2, 0), R=(0, -.15, -.25), L=(0, .1, -.15)), "hips", "chest", "head", "R", "eR", "L", "eL")),
    # the step back that catches it
    (5, dict(fR=(-.85, -.05, .5, -20, -20))), (7, dict(fR=(-1.0, -1.0, .45, 2, -30))), (10, only(REEL, "fR")), (10, dict(fL=(.85, -.85, 0, 0, 14))),
    (8, dict(hips=(-.02, -.5, -1.05, -2, -32, 0), chest=(-6, -34, 0), head=(-4, 36, 0))),
    (9, dict(R=(-2.5, 3.0, -2.3), eR=(-.6, -.4, -.6), L=(2.25, 3.3, -.5), eL=OUT, sword=((-.5, .1, -.85), (.1, -.95, -.1)))),
    (12, only(REEL, "hips")), (14, only(REEL, "chest", "head", "R", "eR", "L", "eL", "sword")),
    # slumped, heaving once
    (19, dict(hips=(-.03, -.72, -1.2, 12, -30, 0))), (21, dict(chest=(19, -18, 0), head=(18, 26, 0), R=(-2.3, 2.05, -1.8), eR=(-.7, -.2, -.6), L=(1.95, 2.1, -.3), eL=OUT)),
    (30, dict(hips=(-.05, -.84, -1.22, 15, -30, 0))), (32, dict(chest=(25, -16, 0), head=(20, 22, 0), R=(-2.3, 1.9, -1.75), eR=(-.7, -.2, -.6), L=(1.95, 1.95, -.3), eL=OUT, sword=((-.4, -.28, -.87), (.1, -.95, .2)))),
    # the weight goes forward first, then the foot follows
    (39, dict(hips=(.1, -.66, -.95, 15, -22, 0), chest=(22, -10, 0), head=(8, 14, 0), fR=(-1.15, -1.85, 0, 30, -38))),
    (40, dict(fL=(.85, -.85, 0, 0, 12))),
    (44, dict(hips=(.06, -.42, -.45, 9, -10, 0), fR=(-1.0, -.75, .42, 14, -20), cR=(-2.3, 2.7, .1), eR=(-.7, -.2, -.65), L=(1.9, 2.1, .0), eL=OUT, sword=((-.5, -.3, -.3), (.1, -.95, .3)))),
    (49, dict(fR=IDLE["fR"], hips=(-.1, -.3, .06, 3, 0, 1), chest=(16, 0, 3), head=(6, 0, -3), fL=(.85, -.85, 0, 26, 8))),
    (51, dict(cR=(-2.12, 2.4, .05), eR=(-.65, -.2, -.75), sword=((-.55, -.35, .6), (0, -.95, -.3)))),
    (52, dict(fL=(.82, -.66, .1, 24, 7))), (54, dict(fL=IDLE["fL"])),
    (END, IDLE)]
