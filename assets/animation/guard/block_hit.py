"""Block hit: the blow drives the hips back over the rear leg and folds the chest over the guard; the legs push it back up."""
from poses import *
END, LOOP = 9, False
rows = [(0, GUARD),
    (1, dict(hips=(.04, -.6, -.42, 7, 29, 0), R=(-.75, 2.95, 1.55), eR=SW, sword=((.72, .69, .02), (-.5, .45, .75)))),
    (2, only(SHOVED, "hips", "fL", "R", "eR", "sword")), (2, dict(chest=(24, 19, 0), head=(14, -37, 0))),
    (3, only(SHOVED, "chest", "head", "L", "eL")),
    (4, only(nudge(SHOVED, hips=(0, -.03, -.05, 1, 0, 0), R=(0, -.06, -.03)), "hips", "fL", "R", "eR", "sword")),
    (7, only(nudge(GUARD, hips=(0, -.06, .05, 1, 0, 0)), "hips")),
    (END, GUARD)]
