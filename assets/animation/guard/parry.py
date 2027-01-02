"""Parry: coils under the blow, the back leg drives, and the sword arm shoves the blade open to the right."""
from poses import *
END, LOOP = 16, False
rows = [(0, GUARD), (2, COIL),
    (4, dict(hips=(-.04, -.68, .22, 8, 6, 0), chest=(14, 8, 0), head=(0, -14, 0), fL=(.85, -.85, 0, 32, 28))),
    (4, dict(R=(-1.35, 3.25, 2.35), eR=(-.7, -.7, 0), sword=((.25, .88, .42), (-.75, .1, .6)), cL=(1.95, 3.6, 1.0), eL=OUT)),
    (5, only(OPEN, "hips", "chest", "head", "fL")),
    (6, only(OPEN, "R", "eR", "cL", "eL", "sword")),
    (8, only(nudge(OPEN, hips=(0, -.03, .05, 1, -3, 0), chest=(2, -5, 0), head=(0, 8, 0), R=(-.05, -.05, -.25)), "hips", "chest", "head", "R", "eR")),
    (10, nudge(OPEN, hips=(0, 0, .02, 0, 0, 0))),
    (13, dict(R=(-1.75, 3.35, 1.95), eR=(-.7, -.7, 0), sword=((.1, .96, .25), (-.7, .1, .6)), cL=(1.9, 3.8, .95), eL=OUT)),
    (END, GUARD)]
