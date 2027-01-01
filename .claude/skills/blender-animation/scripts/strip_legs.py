"""Make a version of an exported .rbxmx that leaves the hips and legs to whatever plays below, so it can be layered over
a run. The hips' turn moves into the waist, so the upper body still faces the same way; their drop is lost.
Run: python strip_legs.py <in>.rbxmx <out>.rbxmx"""
import os, sys
import xml.etree.ElementTree as ET

src, out = sys.argv[1], sys.argv[2]
if os.path.exists(out): raise SystemExit(f"{out} exists: not overwriting")
TAGS = [f"R{i}{j}" for i in range(3) for j in range(3)]
prop = lambda item, name: next(p for p in item.find("Properties") if p.get("name") == name)
child = lambda item, name: next(i for i in item.findall("Item") if i.get("class") == "Pose" and prop(i, "Name").text == name)
rotation = lambda pose: [[float(prop(pose, "CFrame").find(f"R{i}{j}").text) for j in range(3)] for i in range(3)]

tree = ET.parse(src)
sequence = tree.getroot().find("Item")
prop(sequence, "Name").text = os.path.splitext(os.path.basename(out))[0]
for keyframe in sequence.findall("Item"):
    lower = child(child(keyframe, "HumanoidRootPart"), "LowerTorso")
    upper = child(lower, "UpperTorso")
    a, b = rotation(lower), rotation(upper)
    for tag in TAGS:
        i, j = int(tag[1]), int(tag[2])
        prop(upper, "CFrame").find(tag).text = f"{sum(a[i][k] * b[k][j] for k in range(3)):.7g}"
    for value, tag in zip([0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1], ["X", "Y", "Z"] + TAGS):
        prop(lower, "CFrame").find(tag).text = str(value)
    prop(lower, "Weight").text = "0"
    for item in lower.findall("Item"):
        if item is not upper: lower.remove(item)        # the legs
tree.write(out, encoding="utf-8")
print("WROTE", out)
