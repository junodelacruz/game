"""Parried, as long as an enemy's recovery: the swing is stopped dead, the blade thrown up and back over the shoulder, the
body pulled open after it, one step back to catch it, held open, and a step home."""
from hits import *
END, LOOP = 33, False
CAUGHT = but(IDLE, hips=(-.1, -.3, .1, 5, 10, 0), chest=(10, 10, 0), head=(0, -16, 0))
rows = [(0, CAUGHT), (0, dict(cR=(-1.45, 3.25, 1.6), eR=(-.75, -.55, -.1), cL=(1.9, 2.7, .6), eL=OUT, sword=((.1, .4, .91), (-.2, -.9, .4)))),
    (2, dict(cR=(-1.95, 4.0, 1.0), eR=(-.65, -.65, -.25), sword=((-.2, .96, .15), (-.1, -.15, .95)))),
    (3, only(THROWN, "hips", "chest", "head", "fR", "fL")), (4, only(THROWN, "cR", "eR", "cL", "eL", "sword")),
    (6, dict(fR=(-.95, -.55, .36, -4, -26))), (8, only(OPENED, "fR", "fL")),
    (10, only(OPENED, "hips")), (11, only(OPENED, "chest", "head")), (13, only(OPENED, "cR", "eR", "cL", "eL", "sword")),
    (17, only(nudge(OPENED, hips=(0, .05, .04, -1, 2, 0)), "hips", "fR", "fL")), (19, only(nudge(OPENED, chest=(2, 3, 0), head=(2, -4, 0), cR=(.05, -.06, .05)), "chest", "head", "cR", "eR", "sword")),
    # the weight first, then the foot
    (22, dict(hips=(-.06, -.44, -.45, 8, -20, 0), fR=(-1.1, -1.35, 0, 24, -36))),
    (25, dict(chest=(14, -10, 2), head=(6, 18, -2), fR=(-.98, -.45, .34, 10, -18), fL=(.8, -.49, 0, 14, 4))),
    (26, dict(cR=(-2.3, 2.6, .05), eR=SW, sword=((-.65, -.4, .1), (.05, -.95, -.1)))),
    (28, dict(hips=(-.1, -.22, -.02, 2, -3, 1), fR=IDLE["fR"], fL=IDLE["fL"])),
    (END, IDLE), (END, REST)]
