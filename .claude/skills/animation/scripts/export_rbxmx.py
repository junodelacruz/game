"""Write a clip from the open Blender as a Roblox KeyframeSequence, and check the file against the animation.
Run through the Blender MCP:  import export_rbxmx; export_rbxmx.export("Enemy", r"C:/.../finisher_executed_v2.rbxmx", 218)

The rig file's shoulder pivot is 0.19 studs higher than the StarterCharacter's, so copying rotations would shift the
arm. This works from where each part must end up, and Studio's own joint positions. If the character changes, update
RIG and JOINTS. The sword's turn in the fist (CTRL_Sword) becomes a pose named StarterSword, under RightHand."""
import bpy, os
import xml.etree.ElementTree as ET
from mathutils import Matrix, Vector
import sword

# part: (parent, joint seen from the parent's centre, joint seen from the part's centre). Parents come first.
RIG = {
    "LowerTorso": ("HumanoidRootPart", (0, -1, 0), (0, -.199972, 0)),
    "UpperTorso": ("LowerTorso", (0, .200025, 0), (0, -.799986, 0)),
    "Head": ("UpperTorso", (0, .800017, 0), (0, -.586, 0)),
}
for side, x in (("Left", -1), ("Right", 1)):
    RIG |= {
        side + "UpperArm": ("UpperTorso", (x, .563017, 0), (-.5 * x, .394327, 0)),
        side + "LowerArm": (side + "UpperArm", (0, -.334165, 0), (0, .258579, 0)),
        side + "Hand": (side + "LowerArm", (0, -.500929, 0), (0, .125045, 0)),
        side + "UpperLeg": ("LowerTorso", (.5 * x, -.199972, 0), (0, .420782, 0)),
        side + "LowerLeg": (side + "UpperLeg", (0, -.401, 0), (0, .3791, 0)),
        side + "Foot": (side + "LowerLeg", (0, -.547157, 0), (0, .10194, 0)),
    }
# StarterCharacter's joints, read from Studio on 2026-12-29. Kept apart from RIG, so that a wrong number there shows.
JOINTS = {
    "LowerTorso": ((0, -1, 0), (0, -.199972, 0)), "UpperTorso": ((0, .200025, 0), (0, -.799986, 0)), "Head": ((0, .800017, 0), (0, -.586, 0)),
    "LeftUpperArm": ((-1, .563017, 0), (.5, .394327, 0)), "LeftLowerArm": ((.000479, -.334056, 0), (.000479, .258688, 0)), "LeftHand": ((.000479, -.500929, 0), (.000479, .125045, 0)),
    "RightUpperArm": ((1, .563017, 0), (-.5, .394327, 0)), "RightLowerArm": ((0, -.334165, 0), (0, .258579, 0)), "RightHand": ((0, -.500929, 0), (0, .125045, 0)),
    "LeftUpperLeg": ((-.5, -.199972, 0), (0, .420782, 0)), "LeftLowerLeg": ((0, -.401102, 0), (0, .379018, 0)), "LeftFoot": ((0, -.547157, 0), (0, .10194, 0)),
    "RightUpperLeg": ((.5, -.199972, 0), (0, .420782, 0)), "RightLowerLeg": ((0, -.400946, 0), (0, .379174, 0)), "RightFoot": ((0, -.547157, 0), (0, .10194, 0)),
}
SWORD = "StarterSword"                                          # the sword's name in Studio, which its pose must have
PRIORITY = {"Idle": 0, "Movement": 1, "Action": 2}              # Enum.AnimationPriority
FPS, LIMIT_STUDS, LIMIT_DEGREES = 30, .005, .05
LIMIT_BLADE = .04                                               # CTRL_Sword turns 0.03 studs beside Studio's grip
UPRIGHT = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))    # the rig's own axes to Blender's, for every character
move = lambda v: Matrix.Translation(Vector(v))

REST = {"HumanoidRootPart": Vector()}                           # part centres at rest, seen from the root
for part, (parent, c0, c1) in RIG.items(): REST[part] = REST[parent] + Vector(c0) - Vector(c1)


def to_world():
    """Roblox's root space to Blender's, for a character at rest. Measured on the rig file's own meshes."""
    o = bpy.data.objects["UpperTorso_Geo"]; v = [x.co for x in o.data.vertices]
    at = bpy.data.objects["Armature"].matrix_world.inverted() @ o.matrix_world
    v = [UPRIGHT @ (at @ p) for p in v]; middle = Vector((min(p[i] for p in v) + max(p[i] for p in v)) / 2 for i in range(3))
    return Matrix.Translation(middle) @ sword.TO_BLENDER @ move(-REST["UpperTorso"])


def moved(arm, bone, back=None):
    """How far a bone is from its rest place, in Blender's axes, without the root's own travel."""
    b = arm.pose.bones[bone]; m = b.matrix @ b.bone.matrix_local.inverted()
    return UPRIGHT @ (back @ m if back else m) @ UPRIGHT.inverted()


def transforms(arm, frame, world, parts, travel, with_sword):
    """{part: what its joint adds to the rest pose}, as Pose.CFrame wants it. Parts without keys stay at rest."""
    bpy.context.scene.frame_set(frame); bpy.context.view_layer.update()
    back = move((0, 0, -travel(frame))) if travel else None
    placed, out = {"HumanoidRootPart": Matrix()}, {}
    for part, (parent, c0, c1) in RIG.items():
        if part not in parts: placed[part] = placed[parent] @ move(REST[part] - REST[parent]); continue
        placed[part] = world.inverted() @ moved(arm, part, back) @ world @ move(REST[part])
        out[part] = move(c0).inverted() @ placed[parent].inverted() @ placed[part] @ move(c1)
    if with_sword:                                              # the sword's joint is at the grip, so it only turns
        turn = (moved(arm, "RightHand").to_3x3().inverted() @ moved(arm, "CTRL_Sword").to_3x3()).to_4x4()
        c0 = sword.cframe(sword.HAND_C0).to_3x3().to_4x4()
        out[SWORD] = c0.inverted() @ sword.TO_BLENDER.inverted() @ turn @ sword.TO_BLENDER @ c0
    return out


def pose(name, m, weight, inside=""):
    cf = [m[0][3], m[1][3], m[2][3]] + [m[i][j] for i in range(3) for j in range(3)]
    tags = ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22")
    cf = "".join(f"<{t}>{v:.7g}</{t}>" for t, v in zip(tags, cf))
    return (f'<Item class="Pose"><Properties><string name="Name">{name}</string><CoordinateFrame name="CFrame">{cf}</CoordinateFrame>'
            f'<token name="EasingStyle">0</token><token name="EasingDirection">0</token><float name="Weight">{weight}</float></Properties>{inside}</Item>')


def tree(part, t):
    """The part's pose with its children inside. A part without keys gets no weight, and is left out if nothing under it has any."""
    inside = "".join(tree(p, t) for p, joint in RIG.items() if joint[0] == part)
    if part == "RightHand" and SWORD in t: inside += pose(SWORD, t[SWORD], 1)
    if part in t: return pose(part, t[part], 1, inside)
    return inside and pose(part, Matrix(), 0, inside)


def export(name, out, last, parts=None, markers=(), loop=False, priority="Action", travel=None, with_sword=True):
    """name: the character (armature). last: the clip's last frame. parts: only these get keys. markers: (frame, name)
    pairs that code can wait for. travel(frame): studs the root has gone by itself, which the game moves, not the clip."""
    if os.path.exists(out): raise FileExistsError(f"{out}: give each export a new name")
    if any(not 0 <= f <= last for f, _ in markers): raise ValueError("a marker is outside the animation")
    arm = bpy.data.objects[name]; parts = set(parts or RIG); assert parts <= set(RIG), parts - set(RIG)
    sc = bpy.context.scene; keep = sc.frame_current; world = to_world(); frames = []
    for f in range(last + 1):
        marks = "".join(f'<Item class="KeyframeMarker"><Properties><string name="Name">{m}</string><string name="Value"></string></Properties></Item>'
                        for g, m in markers if g == f)
        t = transforms(arm, f, world, parts, travel, with_sword)
        frames.append(f'<Item class="Keyframe"><Properties><string name="Name">{"End" if f == last else "Keyframe"}</string>'
                      f'<float name="Time">{f / FPS:.7g}</float></Properties>{tree("HumanoidRootPart", t)}{marks}</Item>')
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf8", newline="\n") as file:
        file.write('<roblox version="4"><Item class="KeyframeSequence"><Properties>'
                   f'<string name="Name">{os.path.splitext(os.path.basename(out))[0]}</string><bool name="Loop">{str(loop).lower()}</bool>'
                   f'<token name="Priority">{PRIORITY[priority]}</token><float name="AuthoredHipHeight">2</float></Properties>'
                   + "".join(frames) + "</Item></roblox>\n")
    report = verify(name, out, last, parts, travel, with_sword); sc.frame_set(keep)
    return report


def verify(name, path, last, parts=None, travel=None, with_sword=True):
    """Play the file on Studio's own joints and compare every part, and the blade, with the animation on every frame."""
    arm = bpy.data.objects[name]; parts = set(parts or RIG); world = to_world()
    value = lambda item, key: next(p for p in item.find("Properties") if p.get("name") == key)
    def cframe(item):
        c = {x.tag: float(x.text) for x in value(item, "CFrame")}
        return Matrix([[c[f"R{i}{j}"] for j in range(3)] + [c["XYZ"[i]]] for i in range(3)] + [[0, 0, 0, 1]])
    def walk(item, parent, placed, keyed):
        part = value(item, "Name").text; here = parent
        if part == SWORD: placed[SWORD] = parent @ sword.cframe(sword.HAND_C0) @ cframe(item) @ sword.cframe(sword.SWORD_C1).inverted()
        if part in JOINTS:
            c0, c1 = JOINTS[part]; here = parent @ move(c0) @ cframe(item) @ move(c1).inverted()
            if float(value(item, "Weight").text): keyed.add(part); placed[part] = here
        for i in item.findall("Item"): walk(i, here, placed, keyed)
    frames = [i for i in ET.parse(path).getroot().find("Item") if i.get("class") == "Keyframe"]
    assert len(frames) == last + 1, f"{len(frames)} keyframes for {last + 1} frames"
    far, turned, at, blade = 0, 0, "", 0
    grip = sword.cframe(sword.HAND_C0) @ sword.cframe(sword.SWORD_C1).inverted()
    for f, item in enumerate(frames):
        assert abs(float(value(item, "Time").text) - f / FPS) < 1e-4, f"keyframe {f} is at the wrong time"
        bpy.context.scene.frame_set(f); bpy.context.view_layer.update(); placed, keyed = {}, set()
        back = move((0, 0, -travel(f))) if travel else None
        for i in item.findall("Item"):
            if i.get("class") == "Pose": walk(i, Matrix(), placed, keyed)
        assert keyed == parts, f"keys for the wrong parts: {keyed ^ parts}"
        assert (SWORD in placed) == with_sword, f"keyframe {f}: the sword's pose is missing or unexpected"
        if with_sword:                                          # a turn about the fist, by CTRL_Sword
            want = world.inverted() @ moved(arm, "CTRL_Sword", back) @ world @ move(REST["RightHand"]) @ grip
            got = placed.pop(SWORD); blade = max([blade] + [((got @ p) - (want @ p)).length for p in (Vector((0, 2, 0)), Vector((0, -2, 0)))])
        for part, got in placed.items():
            want = world.inverted() @ moved(arm, part, back) @ world @ move(REST[part])
            off = (got.translation - want.translation).length; angle = got.to_quaternion().rotation_difference(want.to_quaternion()).angle * 57.2958
            if off > far: far, at = off, f"{part} frame {f}"
            turned = max(turned, min(angle, 360 - angle))
    report = {"studs": round(far, 5), "at": at, "degrees": round(turned, 4), "sword studs": round(blade, 5), "frames": len(frames)}
    if far > LIMIT_STUDS or turned > LIMIT_DEGREES or blade > LIMIT_BLADE: raise ValueError(f"the export does not match the animation: {report}")
    return report


LEGS = {"LowerTorso"} | {s + p for s in ("Left", "Right") for p in ("UpperLeg", "LowerLeg", "Foot")}


def split(path, body_out, legs_out):
    """A whole-body file as two clips that are one when played together: the upper body with the markers and the sword,
    and the hips and legs. Unlike parts=[...], the chest keeps its turn on the hips as they really are."""
    name = lambda i: next(p for p in i.find("Properties") if p.get("name") == "Name")
    for out, legs in ((body_out, False), (legs_out, True)):
        if os.path.exists(out): raise FileExistsError(f"{out}: give each export a new name")
        file = ET.parse(path); name(file.getroot().find("Item")).text = os.path.splitext(os.path.basename(out))[0]
        def prune(item):
            """Leaves out the other clip's parts; one with parts of ours under it stays, without weight."""
            for i in item.findall("Item"):
                if i.get("class") == "KeyframeMarker":
                    if legs: item.remove(i)
                    continue
                prune(i); ours = (name(i).text in LEGS) == legs and name(i).text != "HumanoidRootPart"
                if ours: continue
                if not i.findall("Item"): item.remove(i); continue
                for p in i.find("Properties"):
                    if p.get("name") == "Weight": p.text = "0"
                    if p.get("name") == "CFrame":
                        for x in p: x.text = "1" if x.tag in ("R00", "R11", "R22") else "0"
        for frame in file.getroot().find("Item").findall("Item"): prune(frame)
        file.write(out, encoding="utf-8")
