"""Guard hold, a loop: a slow breath low in the knees; chest, then arms, a little behind the hips."""
from poses import *
END, LOOP = 48, True
rows = [(0, GUARD), (END, GUARD),
    (24, only(nudge(GUARD, hips=(0, -.09, -.03, 1, 1, 0)), "hips")),
    (26, only(nudge(GUARD, chest=(3, 1.5, 0), head=(-2, -2, 0)), "chest", "head")),
    (28, only(nudge(GUARD, R=(.02, -.11, -.04), L=(.03, -.12, .03)), "R", "eR", "L", "eL")),
    (28, dict(sword=((.7, .67, .24), (-.5, .35, .75))))]
