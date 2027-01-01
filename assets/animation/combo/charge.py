"""Charge hold: attack 1's wind-up, sunk onto the back leg and straining, until it is let go. The sword flicks up as the
charge is full (frame 25). It starts from attack 1's frame 5, where the game switches, and the game stops it at
holdTime, frame 33. It stays in place."""
HIT, END, FULL, STOP = None, 36, 25, 33
STEP = ((0, 0), (1, 0))
MARKERS = []
eR, eL = (-.85, -.35, -.35), (.55, .05, -.85)
S1, S2 = ((.3, .62, -.72), (-.3, .5, .4)), ((.3, .58, -.76), (-.3, .7, .4))
# What the release starts from
HELD = dict(hips=(.08, -.7, -.12, 4, -32, 0), chest=(6, -32, 0), head=(0, 58, 0),
            fR=(-.85, .95, 0, 0, -12), fL=(.82, -.49, 0, 14, 12),
            R=(-2.0, 3.85, -.55), eR=eR, L=(1.2, 2.5, 1.5), eL=eL, sword=S2)
rows = [
    (0, dict(hips=(0, -.36, .2, 3, -24, 0), chest=(2, -24, 0), head=(4, 42, 0), fR=(-.84, .9, .16, 0, -8), fL=(.8, -.49, 0, 22, 8),
             R=(-2.25, 4.45, .05), eR=eR, L=(1.8, 2.25, 1.05), eL=eL, sword=S1)),
    (3, dict(fR=(-.85, .95, 0, 0, -12))), (6, dict(fL=(.82, -.49, 0, 14, 12))),
    # sinks back, then strains a little lower the whole time
    (7, dict(hips=(.07, -.6, -.06, 3, -29, 0), chest=(4, -29, 0), head=(2, 53, 0), R=(-2.1, 4.0, -.4), eR=eR, L=(1.35, 2.5, 1.4), eL=eL, sword=S2)),
    (15, dict(hips=(.08, -.64, -.09, 4, -30, 0), chest=(5, -30, 0), head=(1, 55, 0), R=(-2.05, 3.92, -.48), eR=eR, L=(1.28, 2.5, 1.45), eL=eL, sword=S2)),
    (22, dict(hips=(.08, -.69, -.12, 5, -31, 0), chest=(7, -31, 0), head=(-1, 57, 0), R=(-2.0, 3.84, -.55), eR=eR, L=(1.2, 2.5, 1.5), eL=eL, sword=((.34, .5, -.8), (-.3, .75, .35)))),
    # full: the body jolts and the blade snaps up
    (25, dict(hips=(.08, -.6, -.1, 1, -33, 0), chest=(0, -34, 0), head=(4, 61, 0), R=(-2.05, 4.15, -.45), eR=eR, L=(1.15, 2.6, 1.5), eL=eL, sword=((.25, .85, -.45), (-.3, .4, .7)))),
    (29, dict(hips=(.08, -.71, -.13, 4, -32, 0), chest=(7, -32, 0), head=(-1, 58, 0), R=(-2.0, 3.82, -.57), eR=eR, L=(1.2, 2.5, 1.5), eL=eL, sword=S2)),
    (STOP, HELD), (END, HELD)]
