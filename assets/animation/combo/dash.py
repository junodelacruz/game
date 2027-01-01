"""Dash swing: a two-handed cut rising from the lower left to the upper right on a long leap, and its momentum carries the
body round to the right into a full turn and attack 2's level cut. The root goes 8 by frame 9, 12 by frame 19."""
from setup import IDLE
from moves import shift, both, sample, turn
import attack2
HIT, RECOVER, END = 7, 24, 33
STEP = ((3, 0), (9, 8), (11, 8), (19, 12))
MARKERS = [(4, "SlashStart"), (7, "FootDown"), (9, "SlashEnd"), (15, "SlashStart2"), (19, "FootDown"), (20, "SlashEnd2")]
eR, eL, hR, hL, BACK = (-.7, -.7, .1), (.85, -.4, .2), (-.8, -.5, -.2), (.7, -.7, .1), (.55, .05, -.85)


def spun(f, at, angle, z):
    """Attack 2 at its frame at, turned by angle about a body that stands at z."""
    P = {n: sample(attack2.rows, at, n) for n in ("hips", "chest", "head", "R", "eR", "sword")}
    x, y, h, pitch, yaw, roll = P["hips"]
    return (f, dict(hips=(0, y, z, pitch, yaw + angle, roll), chest=P["chest"], head=P["head"], eR=P["eR"],
                    R=turn(shift(P, z - h)["R"], angle, z), sword=tuple(turn(v, angle) for v in P["sword"]), cL=(1.85, 2.2, 0), eL=BACK))


HELD = spun(20, 13, -360, 11.85)[1]
IDLED = shift(IDLE, 12)
for n in ("fR", "fL"): IDLED[n] = IDLED[n][:4] + (IDLED[n][4] - 360,)
IDLED["hips"] = IDLED["hips"][:4] + (-360, IDLED["hips"][5])
rows = [
    # out of the run: the sword drops to the left hip
    (0, dict(hips=(0, -.3, 0, 14, 10, 0), chest=(14, 12, 0), head=(-10, -20, 0), fR=(-.7, -.9, .25, 50, -4), fL=(.7, .35, 0, 0, 4),
             R=(-1.0, 2.1, 1.55), eR=(-.8, -.4, -.4), L=(1.45, 2.3, .9), eL=eL, sword=((.2, -.25, .95), (.1, -.95, -.25)))),
    (3, dict(hips=(.05, -.5, .6, 12, 20, 0), chest=(8, 18, 0), head=(-8, -36, 0))),
    (5, dict(hips=(.04, -.46, 2.3, 10, 18, 0), chest=(8, 18, 0), head=(-6, -34, 0))),
    (7, dict(hips=(0, -.5, 5.9, 8, 4, 0), chest=(8, 6, 0), head=(-4, -10, 0))),
    (9, dict(hips=(-.04, -.3, 7.85, 0, -14, 0), chest=(-2, -16, 0), head=(2, 26, 0))),
    (2, dict(R=(.1, 2.05, 1.8), eR=eR, sword=((.85, -.4, .3), (.2, -.8, -.4)), L=(1.3, 2.35, 1.5), eL=eL)),
    (3, dict(L=(1.2, 2.7, 2.2), eL=eL)),
    (4, both((.5, 2.1, 2.75), (.5, -.38, -.78), (.1, -.85, .5), eR, eL)),
    (5, both((.55, 2.05, 3.8), (.72, -.45, -.3), (.1, -.6, .75), eR, eL)),
    (6, both((.45, 2.35, 5.65), (.62, -.42, .62), (-.2, .1, .9), eR, eL)),
    (7, both((-.05, 3.0, 7.55), (.1, 0, 1), (-.5, .85, 0), hR, hL)),
    (8, both((-.7, 3.85, 8.45), (-.4, .6, .68), (-.5, .5, -.7), hR, hL)),
    (9, both((-1.1, 4.3, 8.95), (-.5, .82, .05), (-.4, -.1, -.9), hR, hL)),
    (10, dict(R=(-1.5, 4.2, 8.75), eR=(-.85, -.4, -.2), sword=((-.6, .75, -.1), (-.4, -.2, -.9)))),
    (10, dict(cL=(.75, 3.3, 1.6), eL=hL)), (11, dict(cL=(1.3, 2.8, 1.3), eL=(.65, -.6, -.4))),
    (12, dict(hips=(0, -.36, 8.3, 2, -88, 0), chest=(2, 6, 0), head=(2, 2, 0), R=(-1.8, 3.6, 8.25), eR=eR, sword=((-.7, .4, -.6), (-.5, .2, -.8)), cL=(1.65, 2.4, .7), eL=(.6, -.3, -.7))),
    # the turn: the feet go round one after the other, and the cut comes out of it
    (13, dict(hips=(0, -.42, 8.75, 4, -130, 0), chest=(5, 24, 0), head=(0, -24, 0))), spun(14, 5, -200, 9.3), spun(15, 6, -248, 9.95), spun(16, 7, -290, 10.6), spun(17, 8, -326, 11.15), spun(18, 9, -348, 11.55), spun(19, 10, -358, 11.8), (20, HELD), (RECOVER, spun(24, 16, -360, 11.87)[1]),
    # feet: the leap lands on the right, the left swings round in front of it, and the right lands the cut
    (3, dict(fL=(.7, .35, 0, 24, 4))), (5, dict(fL=(.75, 1.2, .3, 55, 8))), (7, dict(fL=(.8, 4.4, .35, 50, 10))), (9, dict(fL=(.85, 6.6, 0, 42, 8))),
    (3, dict(fR=(-.75, .9, .5, 20, -6))), (5, dict(fR=(-.8, 3.3, .5, 0, -8))), (6, dict(fR=(-.83, 5.1, .32, -4, -9))), (7, dict(fR=(-.85, 6.9, 0, 0, -10))),
    (10, dict(fL=(.8, 6.7, .04, 44, -10))), (12, dict(fL=(.3, 8.6, .3, 20, -110))), (14, dict(fL=(-.6, 9.7, 0, 0, -200))), (16, dict(fL=(-.5, 9.8, 0, 12, -270))),
    (18, dict(fL=(.5, 9.95, .15, 36, -335))), (20, dict(fL=(.88, 10.4, 0, 44, -344))),
    (11, dict(fR=(-.85, 6.9, 0, 10, -60))), (13, dict(fR=(-.1, 8.0, .25, 40, -150))), (15, dict(fR=(.55, 9.9, .35, 24, -240))), (17, dict(fR=(.0, 11.5, .3, 0, -320))), (19, dict(fR=(-.85, 12.2, 0, 0, -370))),
    (RECOVER, dict(fR=(-.85, 12.2, 0, 0, -370), fL=(.88, 10.4, 0, 44, -344))),
    # and back to the idle
    (27, dict(fL=(.84, 11.0, .16, 32, -350))), (30, dict(fL=IDLED["fL"])), (29, dict(fR=(-.85, 12.2, 0, 0, -370))), (31, dict(fR=(-.82, 12.32, .05, 4, -367))),
    (28, dict(hips=(-.12, -.26, 11.9, 2, -367, 1), chest=(10, -12, 2), head=(3, 16, -3), R=(-2.5, 2.35, 11.95), eR=(-.5, -.4, -.7),
              L=(1.8, 2.1, 12.0), eL=(.6, -.2, -.8), sword=((-.6, -.3, .6), (-.1, -.9, -.4)))),
    (END, IDLED)]
