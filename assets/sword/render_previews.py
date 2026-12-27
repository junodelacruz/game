"""Builds the sword and renders the previews.

Run:  blender -b --factory-startup --python-exit-code 1 --python assets/sword/render_previews.py
"""

import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "previews")
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
import build_sword  # noqa: E402

# Front view area of reference.png (left, top, right, bottom) and its scale.
REF_CROP = (100, 15, 330, 895)
PX_PER_STUD = 853 / 4
REF_ORIGIN = (build_sword.CENTER_X, 737)
COMPARE_ZOOM = 2

obj, report = build_sword.build()
print("StarterSword:", report)

scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "PNG"
world = scene.world or bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
background = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
background.inputs[0].default_value = (1, 1, 1, 1)

camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
scene.collection.objects.link(camera)
scene.camera = camera
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 1.6
scene.collection.objects.link(sun)


def aim(item, position, target):
    item.location = position
    item.rotation_euler = (
        (Vector(target) - Vector(position)).to_track_quat("-Z", "Y").to_euler()
    )


def render(name, position, target, size, ortho=None, fov=None, ambient=0.6):
    background.inputs[1].default_value = ambient
    aim(camera, position, target)
    camera.data.type = "ORTHO" if ortho else "PERSP"
    if ortho:
        camera.data.ortho_scale = ortho  # longest image side, in studs
    else:
        camera.data.angle = math.radians(fov)
    # Key light over the camera's left shoulder.
    view = (Vector(target) - Vector(position)).normalized()
    side = view.cross(Vector((0, 0, 1))).normalized()
    aim(sun, -view * 5 - side * 2.5 + Vector((0, 0, 4)), (0, 0, 0))
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = os.path.join(OUT, name)
    bpy.ops.render.render(write_still=True)


def load(path):
    image = bpy.data.images.load(path)
    w, h = image.size
    pixels = np.array(image.pixels[:], dtype=np.float32).reshape(h, w, -1)
    return pixels[::-1, :, :3]


MID = (0.02, 0, 1.33)
os.makedirs(OUT, exist_ok=True)
scene.render.film_transparent = False
render("front.png", (MID[0], -10, MID[2]), MID, (600, 1300), ortho=4.3)
render("side.png", (10, 0, MID[2]), (0, 0, MID[2]), (600, 1300), ortho=4.3)
render("three_quarter.png", (5.5, -7.5, 3.2), (0, 0, 1.3), (800, 1300), fov=27)

# High third-person camera, sword small on screen and tilted as if held.
obj.rotation_euler = (0, math.radians(35), 0)
render("ingame_small.png", (0, -10, 9), (0.8, 0, 1), (320, 240), fov=40)
obj.rotation_euler = (0, 0, 0)

# Reference on the left, render on the right, at the same scale and height.
# The reference is not in the repo, so skip this step where it is missing.
if not os.path.exists(os.path.join(HERE, "reference.png")):
    sys.exit(0)
left, top, right, bottom = REF_CROP
size = ((right - left) * COMPARE_ZOOM, (bottom - top) * COMPARE_ZOOM)
x = ((left + right) / 2 - REF_ORIGIN[0]) / PX_PER_STUD
z = (REF_ORIGIN[1] - (top + bottom) / 2) / PX_PER_STUD
render("compare.png", (x, -10, z), (x, 0, z), size, ortho=(bottom - top) / PX_PER_STUD)
path = os.path.join(OUT, "compare.png")
mine = load(path)
reference = load(os.path.join(HERE, "reference.png"))[top:bottom, left:right]
reference = reference.repeat(COMPARE_ZOOM, 0).repeat(COMPARE_ZOOM, 1)

# Outline match, from the background color of each picture.
mask_ref = reference.min(axis=2) < 0.8
mask_mine = np.abs(mine - mine[0, 0]).max(axis=2) > 0.03
for row in range(mask_ref.shape[0]):  # fill the light steel inside the outline
    hits = np.flatnonzero(mask_ref[row])
    if len(hits):
        mask_ref[row, hits[0] : hits[-1] + 1] = True
overlap = (mask_ref & mask_mine).sum() / (mask_ref | mask_mine).sum()
print(f"Outline overlap (IoU): {overlap:.3f}")

sheet = np.ones((size[1], size[0] * 2, 4), dtype=np.float32)
sheet[:, : size[0], :3] = reference
sheet[:, size[0] :, :3] = mine
image = bpy.data.images.new("compare", size[0] * 2, size[1])
image.pixels = sheet[::-1].ravel()
image.filepath_raw = path
image.file_format = "PNG"
image.save()
