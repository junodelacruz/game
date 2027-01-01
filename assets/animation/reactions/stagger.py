"""Stagger, as long as the stun: thrown open in 3 frames, then hanging dazed over the legs, one sway, and up. Exported
without the legs, so the chest, head and arms carry all of it."""
from hits import *
END, LOOP = 60, False
SWAY = but(DAZED, hips=(-.1, -.36, -.05, 5, 4, 0), chest=(27, 10, -5), head=(24, -8, -6),
           cR=(-2.15, 2.5, .6), cL=(2.0, 2.45, .65), sword=((-.3, -.27, .88), (0, -.9, -.4)))
rows = [(0, IDLE), (0, REST), (2, dict(head=(-2, 8, 0))),
    (3, only(REELED, "hips", "chest", "fR", "fL", "cR", "eR", "cL", "eL", "sword")), (4, only(REELED, "head")),
    (7, only(nudge(REELED, chest=(-3, -4, 0), cR=(0, -.1, -.1), cL=(0, -.1, 0)), "chest", "cR", "eR", "cL", "eL")),
    (16, only(nudge(DAZED, chest=(3, 0, 0), hips=(0, -.04, 0, 1, 0, 0)), "hips", "chest")), (18, only(DAZED, "head", "cR", "eR", "cL", "eL", "sword")),
    (22, only(DAZED, "chest", "hips")),
    (34, only(SWAY, "hips", "chest")), (37, only(SWAY, "head", "cR", "eR", "cL", "eL", "sword")),
    (44, dict(hips=(-.1, -.28, 0, 3, 2, 1), chest=(24, 6, 0))), (48, dict(head=(16, -4, -3))),
    (54, dict(hips=IDLE["hips"], chest=(13, 1, 4))), (END, IDLE), (END, REST)]
