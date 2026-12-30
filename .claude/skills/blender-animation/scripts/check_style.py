"""Fail an animation that breaks the style. Changes nothing. Limits and rules are in style.py.
Run: blender --background --factory-startup run_v9.blend --python-exit-code 1 --python check_style.py
Exits 1 on any failure."""
import bpy, math, os, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import check_sword, style, sword

SUB = 2                                        # samples per frame
GRID = 8                                       # volume is sampled on a GRID x GRID x GRID box around each part
SIDES = (("Left", "Right"), ("Right", "Left"))
TORSO = ["UpperTorso", "LowerTorso"]
ARM = ("UpperArm", "LowerArm", "Hand")
LEG = ("UpperLeg", "LowerLeg", "Foot")
LEGS = [s + p for s, _ in SIDES for p in LEG]

JOINTS = [("Head", "UpperTorso"), ("UpperTorso", "LowerTorso")]
for s, _ in SIDES:
    JOINTS += [(s + "UpperArm", "UpperTorso"), (s + "LowerArm", s + "UpperArm"), (s + "Hand", s + "LowerArm"),
               (s + "UpperLeg", "LowerTorso"), (s + "LowerLeg", s + "UpperLeg"), (s + "Foot", s + "LowerLeg")]

# (check, part, the parts it must not sink into)
CLIPS = [("head in torso", "Head", ["UpperTorso"])]
for s, other in SIDES:
    CLIPS += [("arm in body", s + p, TORSO + ["Head"] + LEGS) for p in ARM]
    CLIPS += [("leg in torso", s + p, TORSO) for p in LEG]
for p in ARM: CLIPS.append(("arm in arm", "Left" + p, ["Right" + q for q in ARM]))
for p in LEG: CLIPS.append(("leg in leg", "Left" + p, ["Right" + q for q in LEG]))


class Part:
    """One body part as it is posed now."""
    def __init__(self, name):
        self.v, p = check_sword.verts(bpy.data.objects[name + "_Geo"])
        self.tree = BVHTree.FromPolygons(self.v, p)
        self.low = Vector(min(x[i] for x in self.v) for i in range(3))
        self.high = Vector(max(x[i] for x in self.v) for i in range(3))

    def near(self, other):
        return all(self.low[i] <= other.high[i] and other.low[i] <= self.high[i] for i in range(3))

    def contains(self, point):
        """A point is inside when rays in two directions each cross the surface an odd number of times."""
        if any(not self.low[i] <= point[i] <= self.high[i] for i in range(3)): return False
        for direction in (Vector((1, 1, 1)).normalized(), Vector((-.3, .9, -.31)).normalized()):
            origin, crossings = point, 0
            while True:
                hit = self.tree.ray_cast(origin, direction)[0]
                if hit is None: break
                crossings += 1; origin = hit + direction * 1e-5
            if not crossings % 2: return False
        return True


def gap(a, b):
    """Studs between two parts, 0 if they touch or overlap."""
    if a.near(b) and (a.tree.overlap(b.tree) or b.contains(a.v[0]) or a.contains(b.v[0])): return 0.0
    return min(min(b.tree.find_nearest(x)[3] for x in a.v), min(a.tree.find_nearest(x)[3] for x in b.v))


def bone(arm, name):
    return arm.matrix_world @ arm.pose.bones[name].matrix


def rest_volumes(arm, names):
    """Points filling each part, in its bone's space, so they follow the bone in any pose."""
    arm.data.pose_position = "REST"; bpy.context.view_layer.update()
    volumes = {}
    for n in names:
        part = Part(n); back = bone(arm, n).inverted(); size = part.high - part.low
        grid = (Vector(part.low[a] + size[a] * (c[a] + .5) / GRID for a in range(3))
                for c in ((i, j, k) for i in range(GRID) for j in range(GRID) for k in range(GRID)))
        volumes[n] = [back @ q for q in grid if part.contains(q)]
    arm.data.pose_position = "POSE"; bpy.context.view_layer.update()
    return volumes


def measure_body(first, last):
    sc = bpy.context.scene; arm = bpy.data.objects["Armature"]
    names = sorted({n for joint in JOINTS for n in joint})
    volumes = rest_volumes(arm, names)
    found, clips = {}, {}
    def add(check, parts, frame, value): found.setdefault((check, parts), []).append((frame, value))
    hips_rest = (arm.matrix_world @ arm.data.bones["LowerTorso"].matrix_local).to_3x3().inverted()
    head_rest = (arm.matrix_world @ arm.data.bones["Head"].matrix_local).to_3x3().inverted()

    before = {}
    for i in range(first * SUB, last * SUB + 1):
        f = i / SUB; sc.frame_set(i // SUB, subframe=f - i // SUB); bpy.context.view_layer.update()
        for s, _ in SIDES:
            for part in ("Hand",) if sc.get("loose_feet") else ("Hand", "Foot"):   # loose_feet: approved before the rule
                turn = math.degrees(arm.pose.bones[s + part].matrix_basis.to_quaternion().angle)
                add(part.lower() + " rotation", s + part, f, min(turn, 360 - turn))
        if i % SUB == 0:                                 # keys are on whole frames
            for n in names:
                now = arm.pose.bones[n].matrix_basis.to_quaternion()
                if n in before:
                    turn = math.degrees(before[n].rotation_difference(now).angle)
                    add("spin", n, f, min(turn, 360 - turn))
                before[n] = now
        hips, head = bone(arm, "LowerTorso"), bone(arm, "Head")
        side = (hips.to_3x3() @ hips_rest @ Vector((1, 0, 0))).normalized()   # the hips' left-right axis
        face = (head.to_3x3() @ head_rest @ Vector((0, -1, 0))).normalized()  # the character faces -Y
        add("hip shift", "LowerTorso", f, hips.translation.x)
        add("hip tilt", "LowerTorso", f, math.degrees(math.asin(side.z)))
        add("head nod", "Head", f, math.degrees(math.asin(face.z)))
        add("head bob", "Head/LowerTorso", f, head.translation.z - hips.translation.z)

        posed = {n: Part(n) for n in names}
        for a, b in JOINTS:
            add("gap", f"{a}/{b}", f, gap(posed[a], posed[b]))
        for check, name, others in CLIPS:
            m = bone(arm, name)
            near = [posed[o] for o in others if posed[name].near(posed[o])]
            points = [m @ q for q in volumes[name]] if near else []
            inside = {o: 0 for o in others}; total = 0
            for q in points:
                hit = [o for o in others if posed[o] in near and posed[o].contains(q)]
                total += bool(hit)
                for o in hit: inside[o] += 1
            share = total / len(volumes[name])
            clips.setdefault((check, name), []).append((f, share, max(inside, key=inside.get)))
    for (check, name), samples in clips.items():     # name the other part from the deepest sample
        _, share, other = max(samples, key=lambda x: x[1])
        found[check, f"{name}/{other}" if share else name] = [(f, v) for f, v, _ in samples]
    return found


def measure_sword(blade, first, last):
    """The drawn sword, by the rules of check_sword.py."""
    detail = {}
    check_sword.measure(blade, first, last, detail)
    found = {}
    for (part, f), value in detail.items():
        check, parts = ("sword below floor", "Sword/floor") if part == "floor" else ("sword clipping", f"Sword/{part}")
        found.setdefault((check, parts), []).append((f, value))
    return found


def main():
    sc = bpy.context.scene
    found = measure_body(sc.frame_start, sc.frame_end)
    if sc.get("sword"):                                  # the sheathed sword is not checked (issue #58)
        found.update(measure_sword(sword.attach(), *sword.held(sc)))
    clip = sc.get("clip_bones")                          # layer_clip.py: only these bones come from the clip
    if clip:
        body = {k: v for k, v in found.items() if not style.concerns(k, clip)}
        found = {k: v for k, v in found.items() if k not in body}
        for line in style.judge(body): print(line.replace("FAIL", "BODY", 1), "- from the fade between two approved animations")
    if sc.get("layered_run") and "sword_swap" in sc:
        found, accepted = style.split_swap(found, sc["sword_swap"])
        for line in style.judge(accepted): print(line.replace("FAIL", "ACCEPTED", 1), "- at the swap while running (issue #58)")
    failures = style.judge(found)
    for line in failures: print(line)
    print("STYLE", f"{len(failures)} failed" if failures else "passed")
    if failures: sys.exit(1)


if __name__ == "__main__":
    main()
