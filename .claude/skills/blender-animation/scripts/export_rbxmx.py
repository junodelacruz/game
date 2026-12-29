"""Write a clip that moves only some bones as a Roblox KeyframeSequence, ready to publish without the Animation Editor.
Run: blender --background --factory-startup draw_v2.blend --python-exit-code 1 --python export_rbxmx.py -- <folder>/<name>.rbxmx

The rig file's shoulder pivot is 0.19 studs higher than the StarterCharacter's, so copying rotations would shift the arm.
This works from where each part must end up, and Studio's own joint positions. Copied from StarterCharacter: if the
character changes, update RIG."""
import bpy, os, sys
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import sword

# part: (parent, joint seen from the parent's centre, joint seen from the part's centre, rest centre seen from UpperTorso)
RIG = {
    "RightUpperArm": ("UpperTorso", (1, .563017, 0), (-.5, .394327, 0), (1.5, .168690, 0)),
    "RightLowerArm": ("RightUpperArm", (0, -.334165, 0), (0, .258579, 0), (1.5, -.424054, 0)),
    "RightHand": ("RightLowerArm", (0, -.500929, 0), (0, .125045, 0), (1.5, -1.050028, 0)),
}
ABOVE = ["HumanoidRootPart", "LowerTorso", "UpperTorso"]        # need poses to hang the arm on, with no weight
PRIORITY_ACTION = 2
OUT = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
sc = bpy.context.scene; arm = bpy.data.objects["Armature"]
if os.path.exists(OUT): raise SystemExit(f"{OUT} exists: not overwriting")
if list(sc["clip_bones"]) != list(RIG): raise SystemExit("RIG does not cover this clip's bones")

torso = sum(sword.bounds(bpy.data.objects["UpperTorso_Geo"]), Vector()) / 2
to_world = Matrix.Translation(torso) @ sword.TO_BLENDER
move = lambda v: Matrix.Translation(Vector(v))


def transforms(frame):
    """{part: what its joint adds to the rest pose}, as Pose.CFrame wants it."""
    sc.frame_set(frame); bpy.context.view_layer.update()
    placed, out = {"UpperTorso": Matrix()}, {}
    for part, (parent, c0, c1, rest) in RIG.items():
        moved = arm.matrix_world @ arm.pose.bones[part].matrix @ (arm.matrix_world @ arm.data.bones[part].matrix_local).inverted()
        placed[part] = to_world.inverted() @ moved @ to_world @ move(rest)
        out[part] = move(c0).inverted() @ placed[parent].inverted() @ placed[part] @ move(c1)
    return out


def pose(name, m, weight, inside=""):
    cf = [m[0][3], m[1][3], m[2][3]] + [m[i][j] for i in range(3) for j in range(3)]
    tags = ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22")
    cf = "".join(f"<{t}>{v:.7g}</{t}>" for t, v in zip(tags, cf))
    return (f'<Item class="Pose"><Properties><string name="Name">{name}</string><CoordinateFrame name="CFrame">{cf}</CoordinateFrame>'
            f'<token name="EasingStyle">0</token><token name="EasingDirection">0</token><float name="Weight">{weight}</float></Properties>{inside}</Item>')


frames = []
for f in range(sc.frame_end + 1):
    t = transforms(f); tree = ""
    for part in reversed(list(RIG)): tree = pose(part, t[part], 1, tree)
    for part in reversed(ABOVE): tree = pose(part, Matrix(), 0, tree)
    name = "End" if f == sc.frame_end else "Keyframe"
    frames.append(f'<Item class="Keyframe"><Properties><string name="Name">{name}</string><float name="Time">{f / sc.render.fps:.7g}</float></Properties>{tree}</Item>')
    if f in (0, sc["sword_swap"], sc.frame_end):
        print("POSE", f, {p: [round(x, 6) for x in (m[0][3], m[1][3], m[2][3], *m[0][:3], *m[1][:3], *m[2][:3])] for p, m in t.items()})
with open(OUT, "w", encoding="utf8", newline="\n") as out:
    out.write('<roblox version="4"><Item class="KeyframeSequence"><Properties>'
              f'<string name="Name">{os.path.splitext(os.path.basename(OUT))[0]}</string><bool name="Loop">false</bool>'
              f'<token name="Priority">{PRIORITY_ACTION}</token><float name="AuthoredHipHeight">2</float></Properties>'
              + "".join(frames) + "</Item></roblox>\n")
print("WROTE", OUT, len(frames), "keyframes")
