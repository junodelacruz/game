"""The Swordsman's attacks as two poses each: raised, as it hangs while the game holds it, and the end of the blow.
z is seen from the root, which the game moves. Built from the approved combo, release and finisher (issue #216)."""
import os, sys
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "combo"))
from moves import shift, both

UP, OUT, BACK = (-.85, -.35, -.35), (.55, .05, -.85), (.55, .05, -.85)
ACROSS, OPEN = (-.7, -.7, .1), (-.2, -.75, -.6)
COCK, DRIVE, AIM = (-.8, 0, -.6), (-.9, -.4, -.1), (.6, -.75, -.25)
FLAT = (0, -1, 0)
THRUST, LINE = (.21, .06, 1), (.17, .04, 1)                                   # the blades of the two thrusts, along the way they go
STEP_UP = dict(fR=(-.84, .45, .34, -6, -8), fL=(.82, -1.1, 0, 30, 12))        # the front foot hangs while the lunge carries it
LANDED = dict(fR=(-.85, .45, 0, 0, -8), fL=(.85, -1.7, 0, 46, 18))

# 1, quick slash: the combo's first cut, from over the right shoulder to the left hip
QUICK_UP = dict(hips=(0, -.36, -.35, 3, -24, 0), chest=(2, -24, 0), head=(4, 42, 0), **STEP_UP,
                R=(-2.15, 4.45, -.25), eR=UP, cL=(1.7, 2.3, 1.1), eL=OUT, sword=((.3, .62, -.72), (-.3, .5, .4)))
QUICK_END = dict(hips=(-.12, -.66, -.2, 12, 24, 0), chest=(17, 31, 0), head=(-6, -43, 0), **LANDED,
                 R=(.95, 1.85, .85), eR=(-.9, -.3, .2), cL=(1.85, 2.2, .1), eL=OUT, sword=((.93, -.33, .02), (-.05, -.2, -.95)))
# 2, wide sweep: coiled to the left with the blade laid past the shoulder, opened out level to the right
SWEEP_UP = dict(hips=(-.06, -.5, -.4, 6, 30, 0), chest=(8, 42, 0), head=(-2, -60, 0), **STEP_UP,
                R=(.95, 3.25, .7), eR=ACROSS, cL=(1.72, 2.15, .15), eL=BACK, sword=((.8, .08, -.5), (.4, -.45, .7)))
SWEEP_END = dict(hips=(-.16, -.5, -.15, 5, -16, 0), chest=(7, -28, 0), head=(-2, 40, 0), **LANDED,
                 R=(-2.7, 3.2, -.45), eR=OPEN, cL=(1.85, 2.2, .05), eL=BACK, sword=((-.95, -.02, -.3), (.3, 0, -.95)))
# 4, heavy thrust: both hands on the hilt at the right ribs, the body sunk behind it, then all of it driven in
HEAVY_UP = dict(hips=(-.06, -.72, -.55, 8, -36, 0), chest=(12, -26, 0), head=(-4, 58, 0), fR=(-.84, .4, .26, -8, -10), fL=(.85, -1.1, 0, 16, 26),
                **both((-1.35, 2.6, .35), THRUST, FLAT, (-.9, -.3, -.3), (.5, -.9, .1)))
HEAVY_END = dict(hips=(-.06, -.86, .1, 14, 4, 0), chest=(20, 4, 0), head=(-14, -6, 0), fR=(-.85, 1.0, 0, 0, -8), fL=(.85, -1.75, 0, 48, 14),
                 **both((-.85, 2.75, 2.7), THRUST, FLAT, (-.9, -.5, 0), (.9, -.5, 0)))
# Fast cut: no time to raise it. The blade stands beside the head and is thrown down short, elbow first
FAST_UP = dict(hips=(0, -.3, -.2, 4, -14, 0), chest=(4, -18, 0), head=(0, 30, 0), fR=(-.84, .5, .2, -4, -8), fL=(.82, -.9, 0, 24, 10),
               R=(-1.95, 3.5, .5), eR=(-.8, -.6, 0), cL=(1.7, 2.3, .7), eL=OUT, sword=((-.05, 1, -.1), (.2, .1, 1)))
FAST_END = dict(hips=(-.08, -.5, -.15, 9, 14, 0), chest=(12, 18, 0), head=(-4, -26, 0), fR=(-.85, .45, 0, 0, -8), fL=(.85, -1.4, 0, 40, 16),
                R=(.35, 1.95, 1.35), eR=(-.9, -.3, .1), cL=(1.85, 2.25, .2), eL=OUT, sword=((.7, -.5, .5), (.2, -.75, -.6)))
# Delayed cut: stretched tall on the back leg, both hands over the head, then everything drops
LATE_UP = dict(hips=(.03, -.08, -.45, -6, -4, 0), chest=(-13, -4, 0), head=(14, 6, 0), fR=(-.85, .55, .5, 4, -10), fL=(.84, -.75, 0, 8, 12),
               **both((-.12, 5.4, -.35), (0, .35, -.94), (0, .94, .35), (-.95, .05, .3), (.95, .05, .3)))
LATE_END = dict(hips=(-.06, -.95, -.2, 17, 0, 0), chest=(26, 0, 0), head=(-19, 0, 0), fR=(-.85, .65, 0, 0, -8), fL=(.85, -1.8, 0, 48, 14),
                **both((-.12, 1.8, 2.1), (0, -.28, .96), (0, -.96, -.28), (-.85, -.45, -.25), (.85, -.45, -.25)))
# Red sweep: crouched and wound far to the right, the blade low and flat behind; it goes all the way across
RED_UP = dict(hips=(.08, -.85, -.45, 10, -44, 0), chest=(16, -38, 0), head=(-6, 76, 0), fR=(-.95, .3, .14, -6, -22), fL=(.95, -1.1, 0, 14, 30),
              R=(-2.0, 2.35, -1.55), eR=(-.6, -.5, -.6), cL=(.95, 2.5, 1.55), eL=(.7, -.7, 0), sword=((-.75, .05, -.66), (-.66, 0, .75)))
RED_END = dict(hips=(-.1, -.8, -.15, 9, 36, 0), chest=(12, 40, 0), head=(-4, -66, 0), fR=(-.95, .6, 0, 0, 4), fL=(.9, -1.6, 0, 44, 30),
               R=(1.25, 2.75, 1.05), eR=(-.6, -.75, .25), cL=(1.9, 2.3, -.1), eL=BACK, sword=((.8, .12, -.59), (-.59, 0, -.8)))
# Blue thrust: side on and upright, the hilt drawn back at the chest in one hand, the other sighting; the finisher's line
BLUE_UP = dict(hips=(-.1, -.5, -.6, 1, -42, 0), chest=(3, -30, 0), head=(4, 68, 0), fR=(-.8, .55, .28, -8, -12), fL=(.85, -1.05, 0, 10, 30),
               R=(-1.55, 2.95, -1.0), eR=COCK, cL=(1.8, 3.25, 1.05), eL=AIM, sword=(LINE, FLAT))
BLUE_END = dict(hips=(-.06, -.84, .2, 12, 13, 0), chest=(14, 20, 0), head=(-8, -26, 0), fR=(-.85, 1.15, 0, 0, -6), fL=(.85, -1.8, 0, 46, 18),
                R=(-.85, 3.1, 2.75), eR=DRIVE, cL=(1.8, 2.3, -.12), eL=OUT, sword=(LINE, FLAT))
NAMES = ["quick", "sweep", "heavy", "fast", "late", "red", "blue"]
KEYS = [globals()[n.upper() + e] for n in NAMES for e in ("_UP", "_END")]
