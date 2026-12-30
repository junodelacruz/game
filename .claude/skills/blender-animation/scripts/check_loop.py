"""Measure a finished run (or any loop saved by make_run.py) from the saved file. Changes nothing.
Run: blender --background --factory-startup run_v6.blend --python check_loop.py"""
import bpy, math, re
from mathutils import Vector
from mathutils.bvhtree import BVHTree
sc = bpy.context.scene; arm = bpy.data.objects["Armature"]; act = arm.animation_data.action; W = arm.matrix_world
N, CONTACT, SPEED = int(sc["run_cycle"]), int(sc["run_contact"]), sc["run_ground_speed"]
FLOOR = -2.0035; SUB = 4
curves = list(act.fcurves) if hasattr(act, "fcurves") else [c for l in act.layers for s in l.strips for b in s.channelbags for c in b.fcurves]
print("ACTIONS", [a.name for a in bpy.data.actions], "range", sc.frame_start, sc.frame_end, "fps", sc.render.fps)
print("KEYED BONES", sorted({re.search(r'\["(.+?)"\]', c.data_path).group(1) for c in curves}),
      "interpolation", {k.interpolation for c in curves for k in c.keyframe_points})

def at(f):
    sc.frame_set(int(f), subframe=f - int(f)); bpy.context.view_layer.update()
def verts(name):
    o = bpy.data.objects[name].evaluated_get(bpy.context.evaluated_depsgraph_get()); me = o.to_mesh()
    v = [o.matrix_world @ x.co for x in me.vertices]; p = [tuple(q.vertices) for q in me.polygons]; o.to_mesh_clear(); return v, p
pos = lambda n: (W @ arm.pose.bones[n].matrix).translation.copy()

# Seam: frame N must equal frame 0, and the speed must carry across it
P = {}
for f in (0, 1, N - 1, N):
    at(f); P[f] = {b.name: (W @ b.matrix).copy() for b in arm.pose.bones}
gap = max(max(abs(P[N][n][i][j] - P[0][n][i][j]) for i in range(3) for j in range(4)) for n in P[0])
print("SEAM largest matrix difference, last vs first frame: %.6f" % gap)
kick = max(((P[1][n].translation - P[0][n].translation) - (P[N][n].translation - P[N - 1][n].translation)).length for n in P[0])
sp = []
for f in range(1, N):
    at(f - 1); a = {b.name: pos(b.name) for b in arm.pose.bones}; at(f); b1 = {k: pos(k) for k in a}; at(f + 1)
    sp.append(max(((pos(k) - b1[k]) - (b1[k] - a[k])).length for k in a))
print("SEAM speed change %.4f studs/frame (largest elsewhere in the loop %.4f)" % (kick, max(sp)))

# Feet: the lowest sole vertex must move exactly with the ground while planted: backwards (+Y), or sideways for a strafe
way = sc.get("run_ground_side", 0)                           # 1 = the ground moves to the character's left (+X)
GROUND = Vector((way, 0, 0) if way else (0, 1, 0))
low = 9
for side, start in (("Left", 0), ("Right", N // 2)):
    g = f"{side}Foot_Geo"; drift = worst = 0; air = 9; lift = 0
    for i in range(CONTACT * SUB):
        at(start + i / SUB); a = verts(g)[0]; k = min(range(len(a)), key=lambda j: a[j].z); lift = max(lift, a[k].z - FLOOR)
        at(start + (i + 1) / SUB); b = verts(g)[0]
        slip = (b[k] - a[k]).dot(GROUND) - SPEED / sc.render.fps / SUB
        drift += slip; worst = max(worst, abs(drift))
    for i in range(N * SUB):
        f = i / SUB; at(f); z = min(v.z for v in verts(g)[0]) - FLOOR; low = min(low, z)
        if CONTACT + .5 < (f - start) % N < N - .5: air = min(air, z)
    print(f"FOOT {side}: worst slide {worst:.4f} studs over the contact, highest gap while planted {lift:.4f}, lowest clearance in the air {air:.4f}")
print("GROUND deepest penetration %.4f" % min(low, 0))

hips = []; bend = []; tilt = []
for f in range(N):
    at(f); hips.append(pos("LowerTorso"))
    a, b = pos("LeftUpperLeg"), pos("RightUpperLeg"); tilt.append(abs(a.z - b.z))
    u, l = (arm.pose.bones["Left" + n].matrix.to_3x3().col[1] for n in ("UpperLeg", "LowerLeg")); bend.append(u.angle(l) * 57.2958)
rng = lambda v: max(v) - min(v)
print("HIPS side %.4f  bounce %.4f  tilt %.4f studs | KNEE bend %.0f-%.0f deg" % (rng([h.x for h in hips]), rng([h.z for h in hips]), max(tilt), min(bend), max(bend)))

head = []
for f in range(N):
    at(f); m = W @ arm.pose.bones["Head"].matrix; q = m.to_3x3() @ (W @ arm.data.bones["Head"].matrix_local).to_3x3().inverted()
    face = q.col[1] * -1                                     # the way the face points (rest: -Y)
    head.append((m.translation.x, m.translation.z, math.degrees(math.asin(face.z)), math.degrees(math.atan2(face.x, -face.y))))
print("HEAD side %.3f  up/down %.3f studs | nod %.0f to %.0f deg | turn %.0f to %.0f deg" % (rng([h[0] for h in head]), rng([h[1] for h in head]),
      min(h[2] for h in head), max(h[2] for h in head), min(h[3] for h in head), max(h[3] for h in head)))

def overlaps(As, Bs):
    bad = {}
    for i in range(N * 2):
        at(i / 2); trees = {n: BVHTree.FromPolygons(*verts(n + "_Geo")) for n in set(As + Bs)}
        for a in As:
            for b in Bs:
                if trees[a].overlap(trees[b]): bad.setdefault((a, b), []).append(i / 2)
    return bad or "none"
S = ("Left", "Right")
print("ARM INTERSECTIONS", overlaps([s + p for s in S for p in ("UpperArm", "LowerArm", "Hand")], ["UpperTorso", "LowerTorso", "Head", "LeftUpperLeg", "RightUpperLeg", "LeftLowerLeg", "RightLowerLeg"]))
print("LEG-LEG INTERSECTIONS", overlaps(["Left" + p for p in ("UpperLeg", "LowerLeg", "Foot")], ["Right" + p for p in ("UpperLeg", "LowerLeg", "Foot")]))
