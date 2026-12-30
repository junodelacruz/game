"""Write an animation as a Roblox KeyframeSequence, ready to publish without the Animation Editor.
Movement (a make script that sets sc["run_cycle"]) loops at Movement priority; anything else plays once at Action.
Run: blender --background --factory-startup draw_v2.blend --python-exit-code 1 --python export_rbxmx.py -- <folder>/<name>.rbxmx [frame=Marker ...]
Then check it with verify_rbxmx.py. A clip with sc["clip_bones"] keys only those parts; anything else keys the whole body.
Markers are named moments that code can wait for with AnimationTrack:GetMarkerReachedSignal.

The rig file's shoulder pivot is 0.19 studs higher than the StarterCharacter's, so copying rotations would shift the arm.
This works from where each part must end up, and Studio's own joint positions. Copied from StarterCharacter: if the
character changes, update RIG.

An attack that turns the sword in the fist (sc["sword_turn"], see sword.py) also gets a pose for the sword, under RightHand."""
import bpy, os, sys
from mathutils import Matrix, Quaternion, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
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
SWORD = "StarterSword"                                          # the sword's name in Studio, which its pose must have
ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(ARGS[0])
MARKERS = [(int(f), name) for f, name in (a.split("=") for a in ARGS[1:])]
sc = bpy.context.scene; arm = bpy.data.objects["Armature"]
if os.path.exists(OUT): raise SystemExit(f"{OUT} exists: not overwriting")
LOOP = "run_cycle" in sc
PRIORITY = 1 if LOOP else 2                                     # Enum.AnimationPriority: Movement or Action
KEYED = set(sc["clip_bones"]) if "clip_bones" in sc else set(RIG)
if KEYED - set(RIG): raise SystemExit(f"RIG does not cover {sorted(KEYED - set(RIG))}")
if any(not 0 <= f <= sc.frame_end for f, _ in MARKERS): raise SystemExit("a marker is outside the animation")

move = lambda v: Matrix.Translation(Vector(v))
REST = {"HumanoidRootPart": Vector()}                           # part centres at rest, seen from the root
for part, (parent, c0, c1) in RIG.items(): REST[part] = REST[parent] + Vector(c0) - Vector(c1)
torso = sum(sword.bounds(bpy.data.objects["UpperTorso_Geo"]), Vector()) / 2
to_world = Matrix.Translation(torso) @ sword.TO_BLENDER @ move(-REST["UpperTorso"])


def transforms(frame):
    """{part: what its joint adds to the rest pose}, as Pose.CFrame wants it. Parts without keys stay at rest."""
    sc.frame_set(frame); bpy.context.view_layer.update()
    placed, out = {"HumanoidRootPart": Matrix()}, {}
    for part, (parent, c0, c1) in RIG.items():
        if part not in KEYED: placed[part] = placed[parent] @ move(REST[part] - REST[parent]); continue
        moved = arm.matrix_world @ arm.pose.bones[part].matrix @ (arm.matrix_world @ arm.data.bones[part].matrix_local).inverted()
        placed[part] = to_world.inverted() @ moved @ to_world @ move(REST[part])
        out[part] = move(c0).inverted() @ placed[parent].inverted() @ placed[part] @ move(c1)
    if "sword_turn" in sc:                                      # the sword's joint is at the grip, so it only turns
        turn = Quaternion(sc["sword_turn"][4 * (frame - sc.frame_start):][:4]).to_matrix().to_4x4()
        c0 = sword.cframe(sword.HAND_C0).to_3x3().to_4x4()
        out[SWORD] = c0.inverted() @ sword.TO_BLENDER.inverted() @ turn @ sword.TO_BLENDER @ c0
    return out


def tree(part, t):
    """The part's pose with its children inside. A part without keys gets no weight, and is left out if nothing under it has any."""
    inside = "".join(tree(p, t) for p, joint in RIG.items() if joint[0] == part)
    if part == "RightHand" and SWORD in t: inside += pose(SWORD, t[SWORD], 1)
    if part in t: return pose(part, t[part], 1, inside)
    return inside and pose(part, Matrix(), 0, inside)


def pose(name, m, weight, inside=""):
    cf = [m[0][3], m[1][3], m[2][3]] + [m[i][j] for i in range(3) for j in range(3)]
    tags = ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22")
    cf = "".join(f"<{t}>{v:.7g}</{t}>" for t, v in zip(tags, cf))
    return (f'<Item class="Pose"><Properties><string name="Name">{name}</string><CoordinateFrame name="CFrame">{cf}</CoordinateFrame>'
            f'<token name="EasingStyle">0</token><token name="EasingDirection">0</token><float name="Weight">{weight}</float></Properties>{inside}</Item>')


frames = []
for f in range(sc.frame_end + 1):
    t = transforms(f)
    marks = "".join(f'<Item class="KeyframeMarker"><Properties><string name="Name">{m}</string><string name="Value"></string></Properties></Item>'
                    for g, m in MARKERS if g == f)
    name = "End" if f == sc.frame_end else "Keyframe"
    frames.append(f'<Item class="Keyframe"><Properties><string name="Name">{name}</string><float name="Time">{f / sc.render.fps:.7g}</float></Properties>{tree("HumanoidRootPart", t)}{marks}</Item>')
    if f in (0, sc.get("sword_swap", 0), sc.frame_end):
        print("POSE", f, {p: [round(x, 6) for x in (m[0][3], m[1][3], m[2][3], *m[0][:3], *m[1][:3], *m[2][:3])] for p, m in t.items()})
with open(OUT, "w", encoding="utf8", newline="\n") as out:
    out.write('<roblox version="4"><Item class="KeyframeSequence"><Properties>'
              f'<string name="Name">{os.path.splitext(os.path.basename(OUT))[0]}</string><bool name="Loop">{str(LOOP).lower()}</bool>'
              f'<token name="Priority">{PRIORITY}</token><float name="AuthoredHipHeight">2</float></Properties>'
              + "".join(frames) + "</Item></roblox>\n")
print("WROTE", OUT, len(frames), "keyframes, markers", MARKERS, "loops" if LOOP else "plays once")
