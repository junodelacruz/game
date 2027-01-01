"""Tests that a clip imported by import_keyframes.py exports again as the same joint transforms. Writes only to a
temporary folder.
Run: blender --background --factory-startup ../assets/rig_working.blend --python-exit-code 1 --python test_import.py"""
import bpy, json, os, runpy, sys, tempfile
import xml.etree.ElementTree as ET
from mathutils import Euler, Matrix, Quaternion, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import import_keyframes
from rig import RIG

TAGS = ("X", "Y", "Z", "R00", "R01", "R02", "R10", "R11", "R12", "R20", "R21", "R22")


def cframe(m):
    return [*m.translation, *m.to_3x3()[0], *m.to_3x3()[1], *m.to_3x3()[2]]


def dumped(*frames):
    """What dump_keyframes.luau returns for [(time, {part: cframe})]."""
    parts = [p for p in RIG if not p.endswith("Hand")]
    rows = []
    for time, poses in frames:
        row = [time, *poses.get("LowerTorso", [0, 0, 0])[:3]]
        for p in parts:
            c = poses.get(p)
            q = Matrix((c[3:6], c[6:9], c[9:12])).to_quaternion() if c else Quaternion()
            row += [q.x, q.y, q.z, q.w]
        rows.append(row)
    return {"parts": parts, "rows": rows}


# a pose with every joint turned a different way, and the hips moved
poses = {}
for i, part in enumerate(p for p in RIG if not p.endswith("Hand")):
    m = Euler((.05 * i, -.03 * i, .2 - .02 * i)).to_matrix().to_4x4()
    if part == "LowerTorso": m.translation = Vector((.1, -.4, .2))
    poses[part] = cframe(m)
data = dumped((0.0, {}), (1 / 30, poses))

with tempfile.TemporaryDirectory() as folder:
    src, blend, out = (os.path.join(folder, n) for n in ("in.json", "clip.blend", "out.rbxmx"))
    with open(src, "w", encoding="utf-8") as f: json.dump(data, f)
    import_keyframes.main([src, blend])
    sys.argv = ["blender", "--", out]
    runpy.run_path(os.path.join(os.path.dirname(os.path.abspath(__file__)), "export_rbxmx.py"))
    frames = ET.parse(out).getroot().findall("./Item/Item[@class='Keyframe']")

assert len(frames) == 2, len(frames)
got = {p.find("Properties/string").text: [float(p.find("Properties/CoordinateFrame/" + t).text) for t in TAGS]
       for p in frames[1].iter("Item") if p.get("class") == "Pose"}
for part, want in poses.items():
    off = max(abs(a - b) for a, b in zip(want, got[part]))
    assert off < 1e-3, f"{part} is off by {off}"

# the hands are never turned, and a clip can be turned to face another way
turned, _ = import_keyframes.tracks(dumped((0, {})), yaw=90)
assert "RightHand" not in turned
assert turned["HumanoidRootPart"][0][1].angle > 1.5
assert abs(import_keyframes.heading(Quaternion((0, 1, 0), 1.0)) - 57.2958) < .01
moved = import_keyframes.drift({p: [(Vector(), Quaternion()), (Vector((2, -1, 4)), Quaternion())] for p in ("HumanoidRootPart", "LowerTorso")}, .5)
assert (moved["LowerTorso"][1][0] - Vector((1, -1, 2))).length < 1e-6
eased = import_keyframes.ease([0, 0, 0, 6, 0, 0, 0], 2)
assert eased[3] >= 6 and 0 < eased[0] < eased[3], eased
w = [import_keyframes.weight(f, 10, 30) for f in (10, 14, 18, 30, 37, 44)]
assert w[0] == 0 and 0 < w[1] < w[2] == w[3] == 1 and 0 < w[4] < 1 and w[5] == 0, w
print("test_import passed")
