"""Builds an approved weapon, exports <NAME>.fbx next to its script and verifies it.

Run:  "$BLENDER" -b --factory-startup --python-exit-code 1 \\
          --python <skill>/scripts/export_fbx.py -- assets/<weapon>/build_<weapon>.py
"""

import os
import sys

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import weapon_kit  # noqa: E402

build, folder = weapon_kit.load_build()
obj, report = build.build()
path = os.path.join(folder, build.NAME + ".fbx")
bpy.ops.export_scene.fbx(
    filepath=path,
    use_selection=True,
    object_types={"MESH"},
    apply_scale_options="FBX_SCALE_UNITS",  # "FBX Unit Scale" in the export dialog
    path_mode="COPY",
    embed_textures=True,
)

# The exporter writes this computer's folders into the file, and the repo is
# public. Blank them out, keeping the length so the binary layout stays valid.
with open(path, "rb") as file:
    data = file.read()
for private in (folder, os.path.expanduser("~")):
    for spelling in (private, private.replace("\\", "/")):
        data = data.replace(spelling.encode(), b"." * len(spelling.encode()))
with open(path, "wb") as file:
    file.write(data)

# Read the file back and compare it with what was built.
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=path)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
problems = []
if [o.name for o in meshes] != [build.NAME]:
    problems.append(f"objects are {[o.name for o in meshes]}")
else:
    size = [round(v, 3) for v in meshes[0].dimensions]
    if any(abs(a - b) > 0.002 for a, b in zip(size, report["size"])):
        problems.append(f"size is {size}")
    if len(meshes[0].data.polygons) != report["triangles"]:
        problems.append(f"{len(meshes[0].data.polygons)} triangles")
palette = bpy.data.images.get(build.NAME + "_palette")
if not (palette and palette.packed_file):
    problems.append("palette is not embedded")
if problems:
    os.remove(path)
    raise RuntimeError("Export check failed: " + ", ".join(problems))
print(f"{build.NAME}: {report}")
print(f"Exported and verified {os.path.basename(path)}")
