"""Measure the finished idle from the saved file. Changes nothing.
Run: blender --background --factory-startup idle_v4.blend --python check_idle.py -- [feet] [motion] [arms]
Name parts to run only those (they are independent, so they can run side by side). No name = all."""
import bpy, re, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
sc = bpy.context.scene; arm = bpy.data.objects["Armature"]; act = arm.animation_data.action
W = arm.matrix_world
N = sc.frame_end                                              # frame N repeats frame 0
curves = list(act.fcurves) if hasattr(act, "fcurves") else [c for l in act.layers for s in l.strips for b in s.channelbags for c in b.fcurves]
print("ACTIONS", [a.name for a in bpy.data.actions], "range", sc.frame_start, sc.frame_end, "fps", sc.render.fps)
print("KEYED BONES", sorted({re.search(r'\["(.+?)"\]', c.data_path).group(1) for c in curves}))
print("KEYED CHANNELS", sorted({c.data_path.split(".")[-1] for c in curves}))

def at(f):
    sc.frame_set(int(f), subframe=f - int(f)); bpy.context.view_layer.update()

def hipmove():
    """Largest movement of any hip-block vertex over the loop: catches shift, tilt and twist."""
    at(0); r = verts("LowerTorso_Geo")[0]; m = 0
    for f in range(0, N, 4):
        at(f); m = max(m, max((a - b).length for a, b in zip(verts("LowerTorso_Geo")[0], r)))
    return round(m, 5)

def verts(name):
    dg = bpy.context.evaluated_depsgraph_get(); o = bpy.data.objects[name].evaluated_get(dg); me = o.to_mesh()
    v = [o.matrix_world @ x.co for x in me.vertices]; p = [tuple(q.vertices) for q in me.polygons]; o.to_mesh_clear(); return v, p

parts = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["feet", "motion", "arms"]

if "feet" in parts:
    # feet: every sole vertex, including halfway between keys
    ref = {}; drift = {}; low = 9
    for i in range(0, 2 * N + 1):
        at(i / 2)
        for n in ("LeftFoot_Geo", "RightFoot_Geo"):
            v = verts(n)[0]; ref.setdefault(n, v)
            drift[n] = max(drift.get(n, 0), max((a - b).length for a, b in zip(v, ref[n]))); low = min(low, min(x.z for x in v))
    print("FOOT max drift (studs)", drift, "lowest sole z", round(low, 4))

if "motion" in parts:
    # seam: pose and per-frame step
    P = {}
    for f in (0, 1, N - 1, N):
        at(f); P[f] = {b.name: (W @ b.matrix).copy() for b in arm.pose.bones}
    dif = lambda a, b: max((P[a][n].translation - P[b][n].translation).length for n in P[a])
    print("SEAM pose gap last vs first:", dif(N, 0), " step into the last frame:", round(dif(N - 1, N), 5), " step 0->1:", round(dif(0, 1), 5))

    hip, chest, hand, knee = [], [], [], {"Left": [], "Right": []}
    for f in range(N):
        at(f); pb = arm.pose.bones
        hip.append((W @ pb["LowerTorso"].matrix).translation.x)
        chest.append(pb["UpperTorso"].matrix_basis.translation.y)
        hand.append((W @ pb["LeftHand"].matrix).translation.x)
        for s in knee:
            u, l = (pb[s + n].matrix.to_3x3().col[1] for n in ("UpperLeg", "LowerLeg")); knee[s].append(u.angle(l) * 57.2958)
    peaks = [f for f in range(N) if chest[f] > chest[f - 1] and chest[f] >= chest[(f + 1) % N]]
    print("HIPS moves", hipmove(), "studs")
    print("HIPS x range", round(min(hip), 3), round(max(hip), 3), "| BREATH peaks at frames", peaks)
    for s in knee: print("KNEE", s, "bend deg", round(min(knee[s]), 1), "-", round(max(knee[s]), 1))

    # do the arms trail the torso? (positive lag = hands arrive later than the chest)
    cx, hx, cy, hy = [], [], [], []
    for f in range(N):
        at(f); g = lambda n: (W @ arm.pose.bones[n].matrix).translation.copy()
        sl, sr, hl, hr = g("LeftUpperArm"), g("RightUpperArm"), g("LeftHand"), g("RightHand")
        cx.append((sl.x + sr.x) / 2); hx.append((hl.x + hr.x) / 2)      # sideways, both sides averaged
        cy.append((sl.y - sr.y) / 2); hy.append((hl.y - hr.y) / 2)      # turning: left minus right cancels breathing
    def lag(a, b):
        ma, mb = sum(a) / N, sum(b) / N
        return max(range(-30, 31), key=lambda k: sum((a[f] - ma) * (b[(f + k) % N] - mb) for f in range(N)))
    print("HAND LAG in frames: sideways", lag(cx, hx) if max(cx) - min(cx) > .02 else "n/a (no sway)", "| turning", lag(cy, hy))

if "arms" in parts:
    # arms cutting into the body
    bad = {}
    for f in range(0, N, 3):
        at(f)
        body = {n: BVHTree.FromPolygons(*verts(n)) for n in ("UpperTorso_Geo", "LowerTorso_Geo", "LeftUpperLeg_Geo", "RightUpperLeg_Geo")}
        for s in ("Left", "Right"):
            for part in ("UpperArm", "LowerArm", "Hand"):
                t = BVHTree.FromPolygons(*verts(f"{s}{part}_Geo"))
                for n, b in body.items():
                    if t.overlap(b): bad.setdefault((s + part, n), []).append(f)
    print("ARM INTERSECTIONS", bad or "none")

