"""Guard raise: the legs sink and spread while the sword snaps up across the face, then the arms settle."""
from setup import IDLE
from poses import *
END, LOOP = 6, False
rows = [(0, IDLE),
    (1, dict(hips=(-.06, -.3, 0, 2, 6, 1))),
    (2, dict(fR=(-.76, .75, .14, -6, -5), fL=(.83, -.7, .04, 22, 22), R=(-1.9, 2.75, 1.45), eR=(-.8, -.4, -.4), L=(1.95, 3.1, .1), eL=OUT,
             sword=((.05, .35, .94), (-.1, .5, -.1)))),
    (3, dict(fR=(-.72, 1.0, 0, 0, -4), fL=GUARD["fL"])),
    (4, nudge(only(GUARD, "hips", "chest", "head", "R", "L", "eR", "eL", "sword"), hips=(0, -.1, .04, 2, 3, 0), chest=(2, 3, 0), R=(0, .12, .1), L=(0, .12, -.08))),
    (END, GUARD)]
