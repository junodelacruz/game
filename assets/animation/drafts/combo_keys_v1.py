"""Key poses of the four attacks. blender -b rig_working.blend --python combo_keys_v1.py -- <skill scripts> <out folder> [pose ...]"""
import bpy, os, sys
A = sys.argv[sys.argv.index("--") + 1:]; sys.dont_write_bytecode = True
sys.path[:0] = [A[0], os.path.dirname(os.path.abspath(__file__))]
import combo_pose as c, make_sword_attack1_v3 as base, render_common as rc
from mathutils import Vector
# hips: (x, up, forward), (pitch, yaw, roll). chest: on top of the hips. head: in the world. foot: x, z, lift, heel, yaw.
# arm: right fist from its shoulder, as a direction and a share of the reach. left: left fist, height above the floor. blade, edge: directions. elbows: which way they point.
K = {
 "1 wind-up": dict(hips=((.14, -.4, -.08), (0, -28, 0)), chest=(-6, -28, 0), head=(6, 0, 0), footL=(.55, -.35, 0, 0, 12), footR=(-.6, .6, .3, -12, -14),
    arm=((-.6, .55, -.2), .8), blade=(-.4, .5, -.8), edge=(-.2, .8, .6), elbowR=(-.4, -1, .2), left=(1.5, 2.2, .7), elbowL=(1, -.2, -.4)),
 "1 hit": dict(hips=((0, -.55, .15), (8, 14, 0)), chest=(12, 14, 0), head=(8, 0, 0), footL=(.6, -1.1, 0, 28, 14), footR=(-.55, 1.1, 0, 0, 0),
    arm=((.1, -.15, 1), .97), blade=(-.2, .25, .95), edge=(.75, -.65, .3), elbowR=(-1, -.8, 0), left=(1.8, 2.1, -.2), elbowL=(1, 0, -.6)),
 "1 end": dict(hips=((0, -.64, .15), (8, 46, 0)), chest=(14, 34, 0), head=(8, 14, 0), footL=(.65, -1.05, 0, 34, 40), footR=(-.55, 1.0, 0, 0, 24),
    arm=((.6, -.65, .5), .96), blade=(.95, -.2, .1), edge=(-.2, -.9, -.4), elbowR=(-.3, -.4, 1), left=(1.0, 2.0, -1.5), elbowL=(.6, .2, -1)),
 "2 wind-up": dict(hips=((0, -.76, .2), (8, 50, 0)), chest=(12, 40, 0), head=(6, 6, 0), footL=(.65, -1.05, 0, 34, 44), footR=(-.55, 1.0, 0, 0, 26),
    arm=((.85, -.1, .35), .8), blade=(.5, .05, -.85), edge=(.85, 0, .5), elbowR=(-.2, .2, 1), left=(.8, 1.9, -1.4), elbowL=(.6, .2, -1)),
 "2 hit": dict(hips=((0, -.64, .2), (8, 4, 0)), chest=(8, 10, 0), head=(6, 0, 0), footL=(.7, -1.0, 0, 28, 22), footR=(-.6, 1.0, 0, 0, 4),
    arm=((-.1, .02, 1), .96), blade=(.5, .05, .85), edge=(-.85, 0, .5), elbowR=(-1, -.2, .2), left=(1.7, 2.1, -.6), elbowL=(1, 0, -.6)),
 "2 end": dict(hips=((0, -.58, .1), (4, -30, 0)), chest=(4, -28, 0), head=(6, -8, 0), footL=(.7, -1.0, 0, 20, 4), footR=(-.65, 1.0, 0, 0, -22),
    arm=((-1, .03, .2), .97), blade=(-.93, .15, -.3), edge=(.3, 0, -.93), elbowR=(-.2, -.6, -1), left=(1.7, 2.1, .7), elbowL=(1, -.2, -.4)),
 "3 wind-up": dict(hips=((-.08, -.76, 0), (10, -46, 0)), chest=(16, -34, 0), head=(10, -6, 0), footL=(.55, 1.0, 0, 0, -18), footR=(-.7, -.9, 0, 18, -46), both=True,
    fist=(-1.8, 1.95, .03), blade=(-.79, -.58, -.47), edge=(-.5, -.75, .55), elbowR=(-1.24, .42, -1.08), elbowL=(-1.23, .73, 1)),
 "3 hit": dict(hips=((0, -.55, .15), (8, -8, 0)), chest=(10, -4, 0), head=(4, 0, 0), footL=(.6, 1.0, 0, 0, 4), footR=(-.65, -.95, 0, 30, -20), both=True,
    fist=(-.1, 2.35, 2.0), blade=(-.4, -.15, .9), edge=(.65, .75, .4), elbowR=(-1, -.4, 0), elbowL=(1, -.4, 0)),
 "3 end": dict(hips=((.05, -.42, .15), (0, 38, 0)), chest=(-4, -6, 0), head=(0, 4, 0), footL=(.65, .95, 0, 0, 24), footR=(-.6, -.9, 0, 36, 14), both=True,
    fist=(.69, 4.0, 1.32), blade=(.4, .9, -.05), edge=(.5, .4, -.7), elbowR=(-.92, .38, 1.79), elbowL=(1.01, -1.78, .94)),
 "4 wind-up": dict(hips=((0, -.9, -.1), (16, -34, 0)), chest=(12, -20, 0), head=(10, 0, 0), footL=(.6, .75, 0, 0, -10), footR=(-.7, -.6, .12, 24, -30), left=(-.99, 1.99, 1.36),
    fist=(-1.96, 2.5, .57), blade=(.06, .2, 1), edge=(0, -1, 0), elbowR=(-1.52, 1.48, -.21), elbowL=(.81, -1.78, 1.34)),
 "4 hit": dict(hips=((0, -.85, .5), (14, 10, 0)), chest=(12, -2, 0), head=(4, 0, 0), footL=(.65, -1.15, 0, 42, 20), footR=(-.55, 1.6, 0, 0, 0), both=True,
    fist=(-.35, 2.5, 2.65), blade=(0, .03, 1), edge=(0, -1, 0), elbowR=(-1, -.7, 0), elbowL=(1, -.1, .1)),
 "4 end": dict(hips=((0, -.95, .6), (16, 12, 0)), chest=(14, -2, 0), head=(4, 0, 0), footL=(.65, -1.15, 0, 46, 24), footR=(-.55, 1.6, 0, 0, 0), both=True,
    fist=(-.35, 2.3, 2.95), blade=(0, 0, 1), edge=(0, -1, 0), elbowR=(-1, -.7, 0), elbowL=(1, -.3, .1)),
}
if __name__ == "__main__":
    out = os.path.abspath(A[1]); os.makedirs(out, exist_ok=True); base.clean()
    front, _ = rc.setup(); rc.solid_skin(); front.data.ortho_scale = 10; side = rc.side_camera(right=True); side.data.ortho_scale = 10; game = base.combat_camera()
    blade = c.Sword()
    for i, (n, P) in enumerate(K.items()):
        if A[2:] and not any(n.startswith(a) for a in A[2:]): continue
        print("NOTE", n, c.apply(P, blade), flush=True); base.measure(blade.o, n); c.apply(P, blade)
        for v, cam, crop in (("game", game, .6), ("side", side, None), ("front", front, None)): rc.shot(cam, f"{out}/{i:02d}_{v}.png", 360, crop=crop)
