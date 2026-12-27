"""Builds the sword and exports StarterSword.fbx.

Run:  blender -b --factory-startup --python-exit-code 1 --python assets/sword/export_fbx.py
"""

import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import build_sword  # noqa: E402

obj, report = build_sword.build()
path = os.path.join(HERE, "StarterSword.fbx")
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
for folder in (HERE, HERE.replace("\\", "/")):
    data = data.replace(folder.encode(), b"." * len(folder.encode()))
with open(path, "wb") as file:
    file.write(data)
print("StarterSword:", report)
