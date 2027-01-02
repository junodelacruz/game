"""The guard's poses, from the user's video guard.mp4, mirrored: our sword hand is the right one and the idle's right foot
leads, so the sword arm is the front arm and the free hand is the one drawn back beside the head."""
OUT = (.75, -.3, -.55)                                              # where the free arm's elbow points
SW = (-.75, -.55, .1)                                               # and the sword arm's

GUARD = dict(hips=(-.02, -.42, -.05, 3, 26, 0), chest=(7, 20, 0), head=(-2, -40, 0),
             fR=(-.72, 1.0, 0, 0, -4), fL=(.85, -.85, 0, 16, 34),
             R=(-.75, 3.25, 2.0), eR=SW, L=(2.0, 4.1, -.45), eL=OUT,
             sword=((.68, .7, .2), (-.5, .35, .75)))
# A blow pushes the guard in: hips back over the rear leg, the chest folds over them, both hands sink
SHOVED = dict(hips=(.08, -.85, -.62, 14, 32, 0), chest=(30, 18, 0), head=(10, -36, 0),
              fR=(-.72, 1.0, 0, 0, -4), fL=(.85, -.85, 0, 26, 34),
              R=(-.75, 2.35, 1.75), eR=SW, L=(1.95, 3.1, -.25), eL=OUT,
              sword=((.74, .66, -.02), (-.5, .5, .7)))
# A parry: coiled under the blow, then the back leg drives the sword arm forward and out, the blade thrown open
COIL = dict(hips=(.1, -.72, -.4, 8, 44, 0), chest=(16, 30, 0), head=(2, -58, 0),
            fR=(-.72, 1.0, 0, 0, -4), fL=(.85, -.85, 0, 18, 34),
            R=(-.1, 2.75, 1.95), eR=(-.8, -.5, .1), L=(2.1, 2.9, -.9), eL=OUT,
            sword=((.82, .55, .1), (-.4, .5, .75)))
OPEN = dict(hips=(-.12, -.58, .42, 6, -14, 0), chest=(10, -34, 0), head=(-2, 40, 0),
            fR=(-.72, 1.0, 0, 0, -4), fL=(.85, -.85, 0, 40, 24),
            R=(-2.55, 3.55, 1.2), eR=(-.5, -.8, -.2), cL=(1.9, 3.15, .95), eL=OUT,
            sword=((-.62, .74, .25), (-.7, -.5, -.2)))
# The guard smashed: lifted off the front foot, the body wrenched round and back, both arms flung
SMASHED = dict(hips=(.02, -.42, -.55, -18, -22, 0), chest=(-20, -44, 0), head=(-8, 36, 0),
               fR=(-.74, .5, .3, -24, -14), fL=(.85, -.85, 0, 24, 26),
               R=(-2.45, 4.1, -2.0), eR=(-.5, -.6, -.5), L=(2.25, 4.4, -.1), eL=(.5, -.7, -.3),
               sword=((-.55, .35, -.76), (.1, -.9, -.3)))
# and caught on a heavy step back: low, open, the sword hanging
REEL = dict(hips=(-.05, -.82, -1.25, 14, -34, 0), chest=(24, -20, 0), head=(14, 30, 0),
            fR=(-1.15, -1.85, 0, 18, -38), fL=(.85, -.85, 0, 0, 14),
            R=(-2.35, 1.95, -1.9), eR=(-.7, -.2, -.6), L=(2.0, 2.0, -.45), eL=OUT,
            sword=((-.45, -.28, -.85), (.1, -.95, .2)))
KEYS = [GUARD, SHOVED, COIL, OPEN, SMASHED, REEL]


def but(P, **parts):
    """A pose with some parts changed."""
    return {**P, **parts}


def nudge(P, **by):
    """A pose with some parts moved by a little."""
    return {**P, **{k: tuple(a + b for a, b in zip(P[k], v)) for k, v in by.items()}}


def only(P, *parts):
    return {k: P[k] for k in parts}
