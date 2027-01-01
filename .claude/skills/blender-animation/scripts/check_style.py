"""Fail an animation that breaks the style. Changes nothing. Limits and rules are in style.py.
Slight body clipping only prints WARN.
Run: blender --background --factory-startup run_v9.blend --python-exit-code 1 --python check_style.py
Exits 1 on any FAIL.
More intents can be asked after --, as "6-11:edge leads"."""
import bpy, math, os, sys
from mathutils import Vector
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import check_sword, gate, style, sword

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


def turned(arm, name):
    """How far a part has turned from its rest pose, in the world."""
    rest = arm.matrix_world @ arm.data.bones[name].matrix_local
    return bone(arm, name).to_3x3().normalized() @ rest.to_3x3().normalized().inverted()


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

    before, points_of = {}, {}
    facings = []
    for i in range(first * SUB, last * SUB + 1):
        f = i / SUB; sc.frame_set(i // SUB, subframe=f - i // SUB); bpy.context.view_layer.update()
        for s, _ in SIDES:
            turn = math.degrees(arm.pose.bones[s + "Hand"].matrix_basis.to_quaternion().angle)
            add("hand rotation", s + "Hand", f, min(turn, 360 - turn))
        if i % SUB == 0:                                 # keys are on whole frames
            for n in names:
                now = arm.pose.bones[n].matrix_basis.to_quaternion()
                if n in before:
                    turn = math.degrees(before[n].rotation_difference(now).angle)
                    add("spin", n, f, min(turn, 360 - turn))
                before[n] = now
            torso = turned(arm, "UpperTorso").inverted()
            for s, _ in SIDES:
                ways = [tuple(torso @ turned(arm, s + part) @ Vector((0, 0, -1))) for part in ("UpperArm", "LowerArm")]
                add("elbow wrong way", s + "LowerArm", f, style.elbow(*ways, s == "Left"))
                for part in ("UpperArm", "LowerArm"):     # which way the box hangs, against the chest
                    way = torso @ turned(arm, s + part) @ Vector((0, 0, -1))
                    points_of.setdefault(s + part, []).append((f, tuple(way)))
        hips, head = bone(arm, "LowerTorso"), bone(arm, "Head")
        side = (hips.to_3x3() @ hips_rest @ Vector((1, 0, 0))).normalized()   # the hips' left-right axis
        face = (head.to_3x3() @ head_rest @ Vector((0, -1, 0))).normalized()  # the character faces -Y
        add("hip shift", "LowerTorso", f, hips.translation.x)
        ahead = (hips.to_3x3() @ hips_rest @ Vector((0, -1, 0)))
        if i % SUB == 0 and math.hypot(ahead.x, ahead.y) > .5:   # lying down, there is no facing to speak of
            facings.append((i // SUB, math.degrees(math.atan2(ahead.x, -ahead.y))))
        add("hip tilt", "LowerTorso", f, math.degrees(math.asin(side.z)))
        add("head nod", "Head", f, math.degrees(math.asin(face.z)))
        add("head bob", "Head/LowerTorso", f, head.translation.z - hips.translation.z)

        posed = {n: Part(n) for n in names}
        for n in names:
            add("below floor", n, f, style.FLOOR - posed[n].low.z)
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
    found["body flip", "LowerTorso"] = style.flips(facings)
    for name, directions in points_of.items():
        found["arm whip", name] = style.whips(directions)
        if name.endswith("UpperArm"): found["arm wander", name] = style.wanders(directions)
    for (check, name), samples in clips.items():     # name the other part from the deepest sample
        _, share, other = max(samples, key=lambda x: x[1])
        found[check, f"{name}/{other}" if share else name] = [(f, v) for f, v, _ in samples]
        if check == "arm in body":          # a hand moves with its forearm
            segment = name.replace("Hand", "LowerArm")
            found["arm through body", f"{name}/{other}" if share else name] = style.through(
                [(f, v) for f, v, _ in samples], style.whips(points_of[segment]))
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


def overhead(blade, posed):
    """Studs a raised sword is short of an overhead: each holding hand above the head and over it, the blade above
    it as the combat camera sees it."""
    head = posed["Head"]
    top, centre = head.high.z, (head.low + head.high) / 2
    crown = style.on_screen((centre.x, centre.y, top))[1]
    short = []
    for n in ["RightHand"] + (["LeftHand"] if bpy.context.scene.get("two_hands") else []):
        hand = (posed[n].low + posed[n].high) / 2
        short += [top - hand.z, abs(hand.x - centre.x) - 1.0]
    v, _ = check_sword.verts(blade)
    mean = sum((v[i] for i in blade["blade"]), Vector()) / len(blade["blade"])
    short.append(crown - style.on_screen(mean)[1])
    return max(0.0, *short)


def sword_seen(blade, posed):
    """Studs of blade too many hidden: at least half of it must not be behind the body, from the combat camera."""
    p = math.radians(style.PITCH)
    eye = Vector((-style.SHOULDER, style.DISTANCE * math.cos(p), style.FLOOR + style.FOCUS + style.DISTANCE * math.sin(p)))
    v, _ = check_sword.verts(blade)
    points = [v[i] for i in blade["blade"]]
    def hidden(q):
        d = q - eye
        return any(part.tree.ray_cast(eye, d.normalized(), d.length - .02)[0] is not None for part in posed.values())
    share = sum(map(hidden, points)) / len(points)
    length = max((a - points[0]).length for a in points)
    return max(0.0, share - .5) * length


def cut_down(blade, posed):
    """(x of the sword hand, x and z of the blade) now, for straight_down to compare over the cut."""
    v, _ = check_sword.verts(blade)
    mean = sum((v[i] for i in blade["blade"]), Vector()) / len(blade["blade"])
    return ((posed["RightHand"].low + posed["RightHand"].high) / 2).x, mean.x, mean.z


INTENTS = {"overhead": overhead, "sword seen": sword_seen}
def heights(blade, posed):
    """(hips height, head height) now, for only_down to compare over a fall."""
    return tuple((posed[n].low.z + posed[n].high.z) / 2 for n in ("LowerTorso", "Head"))


# "13-20:cut down", "30-90:falls". A fall needs no sword
OVER_FRAMES = {"cut down": (cut_down, style.straight_down), "falls": (heights, style.only_down)}


def falls(intents):
    """[(first, last)] of each declared fall."""
    return [tuple(int(x) for x in f.split("-")) for f, name in (i.split(":") for i in intents.split(";") if i)
            if name in ("falls", "reacts")]


def edge_leads(blade, first, last):
    """[(frame, deg the sharp edge is off the way the blade moves)] over a swing. The sharp side is the convex one,
    which is the mesh's -X; its +Z runs along the blade."""
    sc = bpy.context.scene; poses = {}
    for f in range(max(sc.frame_start, first - 1), min(sc.frame_end, last + 1) + 1):
        sc.frame_set(f); bpy.context.view_layer.update()
        v, _ = check_sword.verts(blade); turn = blade.matrix_world.to_3x3().normalized()
        poses[f] = (sum((v[i] for i in blade["blade"]), Vector()) / len(blade["blade"]),
                    turn @ Vector((0, 0, 1)), turn @ Vector((-1, 0, 0)))
    return [(f, style.edge_off(poses[f - 1][0], poses[f + 1][0], poses[f][1], poses[f][2]))
            for f in range(first, last + 1) if f - 1 in poses and f + 1 in poses]


def measure_intent(blade, intents):
    """intents: "frame:name;frame:name", what the make script says it shows (sc["intent"])."""
    sc = bpy.context.scene
    names = sorted({n for joint in JOINTS for n in joint})
    found = {}
    for item in intents.split(";"):
        frame, name = item.split(":")
        if name == "reacts": continue                        # only skips the stance checks
        if name == "edge leads":
            first, last = (int(x) for x in frame.split("-"))
            found.setdefault(("edge trails", "Sword/edge"), []).extend(edge_leads(blade, first, last))
            continue
        if name in OVER_FRAMES:
            sample, judge = OVER_FRAMES[name]
            first, last = (int(x) for x in frame.split("-"))
            samples = []
            for f in range(first, last + 1):
                sc.frame_set(f); bpy.context.view_layer.update()
                samples.append(sample(blade, {n: Part(n) for n in names}))
            found.setdefault(("pose intent", name), []).append((last, judge(samples)))
            continue
        sc.frame_set(int(frame)); bpy.context.view_layer.update()
        found.setdefault(("pose intent", name), []).append((int(frame), INTENTS[name](blade, {n: Part(n) for n in names})))
    return found


def main():
    sc = bpy.context.scene
    found = measure_body(sc.frame_start, sc.frame_end)
    extra = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []     # "6-11:edge leads" to ask more
    intents = ";".join(filter(None, [sc.get("intent")] + extra))
    found = style.skip_falls(found, falls(intents))
    blade = None
    if sc.get("sword"):                                  # the sheathed sword is not checked (issue #58)
        blade = sword.attach()
        found.update(measure_sword(blade, *sword.held(sc)))
    elif intents:
        intents = ";".join(i for i in intents.split(";") if i.endswith((":falls", ":reacts")))
    if intents: found.update(measure_intent(blade, intents))
    clip = sc.get("clip_bones")                          # layer_clip.py: only these bones come from the clip
    if clip:
        body = {k: v for k, v in found.items() if not style.concerns(k, clip)}
        found = {k: v for k, v in found.items() if k not in body}
        for line in style.judge(body): print(line.replace("FAIL", "BODY", 1), "- from the fade between two approved animations")
    if sc.get("layered_run") and "sword_swap" in sc:
        found, accepted = style.split_swap(found, sc["sword_swap"])
        for line in style.judge(accepted): print(line.replace("FAIL", "ACCEPTED", 1), "- at the swap while running (issue #58)")
    if "sword_swap" in sc:                               # the draw and sheathe reach over the shoulder to the back
        found.pop(("elbow wrong way", "RightLowerArm"), None)
    failures = style.judge(found)
    for line in failures: print(line)
    warnings = len(failures) - len(style.failed(failures))
    failures = style.failed(failures)
    gate.stamp(bpy.data.filepath, failures)
    print("STYLE", f"{len(failures)} failed" if failures else "passed", f"({warnings} warnings)" if warnings else "")
    if failures: sys.exit(1)


if __name__ == "__main__":
    main()
