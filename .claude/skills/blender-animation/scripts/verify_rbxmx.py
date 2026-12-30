"""Play an exported .rbxmx on Studio's joints and compare every part on every frame with the approved animation. Saves nothing.
Run: blender --background --factory-startup draw_v2.blend --python-exit-code 1 --python verify_rbxmx.py -- <folder>/<name>.rbxmx"""
import bpy, os, sys
import xml.etree.ElementTree as ET
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import sword

# StarterCharacter's joints, read from Studio on 2026-12-29: part: (C0, C1). Kept apart from export_rbxmx.py so a wrong number there shows.
JOINTS = {
    "LowerTorso": ((0, -1, 0), (0, -.199972, 0)), "UpperTorso": ((0, .200025, 0), (0, -.799986, 0)), "Head": ((0, .800017, 0), (0, -.586, 0)),
    "LeftUpperArm": ((-1, .563017, 0), (.5, .394327, 0)), "LeftLowerArm": ((.000479, -.334056, 0), (.000479, .258688, 0)), "LeftHand": ((.000479, -.500929, 0), (.000479, .125045, 0)),
    "RightUpperArm": ((1, .563017, 0), (-.5, .394327, 0)), "RightLowerArm": ((0, -.334165, 0), (0, .258579, 0)), "RightHand": ((0, -.500929, 0), (0, .125045, 0)),
    "LeftUpperLeg": ((-.5, -.199972, 0), (0, .420782, 0)), "LeftLowerLeg": ((0, -.401102, 0), (0, .379018, 0)), "LeftFoot": ((0, -.547157, 0), (0, .10194, 0)),
    "RightUpperLeg": ((.5, -.199972, 0), (0, .420782, 0)), "RightLowerLeg": ((0, -.400946, 0), (0, .379174, 0)), "RightFoot": ((0, -.547157, 0), (0, .10194, 0)),
}
LIMIT_STUDS, LIMIT_DEGREES = .005, .05
sc = bpy.context.scene; arm = bpy.data.objects["Armature"]
SWORD = "StarterSword"
want = set(sc["clip_bones"]) if "clip_bones" in sc else set(JOINTS)
value = lambda item, name: next(p for p in item.find("Properties") if p.get("name") == name)
move = lambda v: Matrix.Translation(Vector(v))
if "sword_turn" in sc:                                         # the sword as the renders showed it, and one left where the FBX puts it
    shown, spare = sword.attach(), sword.load(); centre_of = sum(sword.bounds(spare), Vector()) / 2; spare_at = spare.matrix_world.copy()
geo = {p: sum(sword.bounds(bpy.data.objects[p + "_Geo"]), Vector()) / 2 for p in JOINTS}
frames = [i for i in ET.parse(sys.argv[sys.argv.index("--") + 1]).getroot().find("Item") if i.get("class") == "Keyframe"]
if len(frames) != sc.frame_end + 1: raise SystemExit(f"{len(frames)} keyframes for {sc.frame_end + 1} frames")
worst, keyed, sword_worst = [0, 0, ""], set(), 0


def walk(item, parent, placed, f):
    part = value(item, "Name").text; here = parent
    if part == SWORD:
        c = {x.tag: float(x.text) for x in value(item, "CFrame")}
        m = Matrix([[c[f"R{i}{j}"] for j in range(3)] + [c["XYZ"[i]]] for i in range(3)] + [[0, 0, 0, 1]])
        placed[SWORD] = parent @ sword.cframe(sword.HAND_C0) @ m @ sword.cframe(sword.SWORD_C1).inverted()
    if part in JOINTS:
        c = {x.tag: float(x.text) for x in value(item, "CFrame")}; c0, c1 = JOINTS[part]
        m = Matrix([[c[f"R{i}{j}"] for j in range(3)] + [c["XYZ"[i]]] for i in range(3)] + [[0, 0, 0, 1]])
        here = parent @ move(c0) @ m @ move(c1).inverted()
        if float(value(item, "Weight").text): keyed.add(part); placed[part] = here
    for i in item.findall("Item"): walk(i, here, placed, f)


root = geo["UpperTorso"] - sword.TO_BLENDER.to_3x3() @ Vector((0, .199983, 0))        # where the root part's centre is in Blender
centre, rest = {"HumanoidRootPart": Vector()}, {}                # part centres at rest: from Studio's joints, then in Blender
for part, (c0, c1) in JOINTS.items():
    parent = {"LowerTorso": "HumanoidRootPart", "UpperTorso": "LowerTorso", "Head": "UpperTorso"}.get(part) or (
        "UpperTorso" if part.endswith("UpperArm") else "LowerTorso" if part.endswith("UpperLeg")
        else part.replace("Lower", "Upper") if "Lower" in part else part.replace("Hand", "LowerArm").replace("Foot", "LowerLeg"))
    centre[part] = centre[parent] + Vector(c0) - Vector(c1); rest[part] = move(root) @ sword.TO_BLENDER @ centre[part]
print("REST, mesh centre from Studio's part centre:", {p: round((geo[p] - rest[p]).length, 4) for p in JOINTS})
for f, frame in enumerate(frames):
    if abs(float(value(frame, "Time").text) - f / sc.render.fps) > 1e-4: raise SystemExit(f"keyframe {f} is at the wrong time")
    sc.frame_set(f); bpy.context.view_layer.update(); placed = {}
    for i in frame.findall("Item"):
        if i.get("class") == "Pose": walk(i, Matrix(), placed, f)
        else: print("MARKER", value(i, "Name").text, "frame", f)
    if (SWORD in placed) != ("sword_turn" in sc): raise SystemExit(f"keyframe {f}: the sword's pose is missing or unexpected")
    if SWORD in placed:
        got = move(root) @ sword.TO_BLENDER @ placed.pop(SWORD) @ sword.TO_BLENDER.inverted() @ move(-centre_of) @ spare_at
        now = shown.evaluated_get(bpy.context.evaluated_depsgraph_get()).matrix_world
        off = max((got @ Vector(v.co) - now @ Vector(v.co)).length for v in shown.data.vertices)
        sword_worst = max(sword_worst, off)
    for part, m in placed.items():
        got = move(root) @ sword.TO_BLENDER @ m @ sword.TO_BLENDER.inverted()
        turn = arm.matrix_world @ arm.pose.bones[part].matrix @ (arm.matrix_world @ arm.data.bones[part].matrix_local).inverted()
        off = (got.translation - turn @ rest[part]).length
        angle = got.to_quaternion().rotation_difference(turn.to_quaternion()).angle * 57.2958; angle = min(angle, 360 - angle)
        if off > worst[0]: worst[0], worst[2] = off, f"{part} frame {f}"
        worst[1] = max(worst[1], angle)
if keyed != want: raise SystemExit(f"keys for the wrong parts: extra {sorted(keyed - want)}, missing {sorted(want - keyed)}")
print("KEYED", sorted(keyed)); print("MAX DIFFERENCE %.6f studs (%s) | %.4f deg" % (worst[0], worst[2], worst[1]))
if "sword_turn" in sc:
    print("SWORD, furthest any point is off: %.6f studs" % sword_worst)
    if sword_worst > 2 * LIMIT_STUDS: raise SystemExit("the sword does not match the animation")
if worst[0] > LIMIT_STUDS or worst[1] > LIMIT_DEGREES: raise SystemExit("the export does not match the animation")
