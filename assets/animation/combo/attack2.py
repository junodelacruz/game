"""Combo attack 2: a level cut, left to right, with hardly a step. From the user's videos combo2 and fullcombo: the hand
comes up to the left shoulder with the blade laid back past it, the chest uncoils, and the arm is left straight out.
Starts where attack 1 holds. The root goes 0.5 (Config/Attack)."""
from setup import IDLE
from moves import shift
import attack1
HIT, CHAIN, END = 9, 16, 26
STEP = ((5, 0), (9, .5))
MARKERS = [(6, "SlashStart"), (8, "FootDown"), (11, "SlashEnd")]
START = shift(attack1.HELD, -2)
ACROSS, OPEN, BACK = (-.7, -.7, .1), (-.2, -.75, -.6), (.55, .05, -.85)

# What attack 3 starts from
HELD = dict(hips=(-.16, -.44, .36, 5, -14, 0), chest=(7, -26, 0), head=(-2, 36, 0),
            fR=(-.85, .7, 0, 0, -12), fL=(.88, -.95, 0, 46, 16),
            R=(-2.7, 3.2, .05), eR=OPEN, cL=(1.85, 2.2, .1), eL=BACK,
            sword=((-.95, -.02, -.3), (.3, 0, -.95)))
rows = [(0, START),
    # feet: a short push of the front foot, the back toes come along
    (4, dict(fR=(-.85, .4, 0, 0, -8))), (6, dict(fR=(-.85, .56, .07, 4, -10))), (8, dict(fR=(-.85, .7, 0, 0, -12))),
    (5, dict(fL=(.85, -1.95, 0, 48, 20))), (11, dict(fL=(.88, -.95, 0, 46, 16))),
    # coil to the left, then the hips open before the chest
    (3, dict(hips=(-.08, -.5, -.3, 7, 31, 0), chest=(9, 37, 0), head=(-2, -56, 0))),
    (5, dict(hips=(-.08, -.48, -.2, 6, 30, 0), chest=(8, 42, 0), head=(-2, -60, 0))),
    (7, dict(hips=(-.1, -.5, .08, 7, 6, 0), chest=(9, 26, 0), head=(-2, -28, 0))),
    (9, dict(hips=(-.15, -.54, .34, 7, -12, 0), chest=(9, -8, 0), head=(-2, 18, 0))),
    (11, dict(hips=(-.18, -.52, .4, 6, -18, 0), chest=(8, -31, 0), head=(-2, 44, 0))),
    # the sword arm
    (2, dict(R=(.95, 2.65, .95), eR=ACROSS, sword=((.95, .05, -.1), (0, -.9, .1)))),
    (4, dict(R=(.95, 3.25, .9), eR=ACROSS, sword=((.8, .08, -.5), (.4, -.45, .7)))),
    (6, dict(R=(.9, 3.3, 1.15), eR=ACROSS, sword=((.85, .06, -.35), (.35, -.1, .9)))),
    (7, dict(R=(.45, 3.25, 1.75), eR=ACROSS, sword=((.9, .02, .4), (-.4, 0, .9)))),
    (8, dict(R=(-.45, 3.2, 2.2), eR=(-.6, -.75, -.1), sword=((.35, 0, .95), (-.95, 0, .35)))),
    (9, dict(R=(-1.4, 3.2, 2.1), eR=(-.4, -.8, -.3), sword=((-.35, 0, .94), (-.94, 0, -.35)))),
    (10, dict(R=(-2.2, 3.2, 1.35), eR=OPEN, sword=((-.88, 0, .45), (-.45, 0, -.88)))),
    (12, dict(R=(-2.72, 3.22, -.1), eR=OPEN, sword=((-.92, 0, -.42), (.42, 0, -.92)))),
    # the free arm hangs from the chest and trails behind it as it opens
    (3, dict(cL=(1.72, 2.15, .15), eL=BACK)), (6, dict(cL=(1.72, 2.12, .2), eL=BACK)),
    *((f, dict(cL=(1.72 + .03 * (f - 7), 2.12 + .02 * (f - 7), lag), eL=BACK)) for f, lag in ((7, .15), (8, .05), (9, -.05), (10, -.08), (11, -.03), (12, .05))),
    (CHAIN, HELD),
    # and back to the idle
    (17, dict(fL=(.88, -.95, .02, 48, 16))), (20, dict(fL=(.84, -.4, .18, 34, 10))), (23, dict(fL=(.8, .01, 0, 20, 6))),
    (22, dict(fR=(-.85, .7, 0, 0, -12))), (24, dict(fR=(-.82, .82, .06, 4, -8))),
    (21, dict(hips=(-.12, -.26, .44, 2, -7, 1), chest=(10, -12, 2), head=(3, 16, -3), R=(-2.5, 2.35, .45), eR=(-.5, -.4, -.7),
              L=(1.8, 2.1, .5), sword=((-.6, -.3, .6), (-.1, -.9, -.4)))),
    (END, shift(IDLE, .5))]
