"""Builds a weapon, checks it and renders the previews into previews/ next to it.

Run:  "$BLENDER" -b --factory-startup --python-exit-code 1 \\
          --python <skill>/scripts/render_previews.py -- assets/<weapon>/build_<weapon>.py
"""

import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import weapon_kit  # noqa: E402

COMPARE_ZOOM = 2
MARGIN = 1.08

# The game's normal view. Keep in step with src/shared/Config/Camera.luau.
GAME_PITCH = 45
GAME_FOV = 45  # vertical
GAME_DISTANCE = 45
GAME_SCREEN_HEIGHT = 1080
# The game's ink outline: docs/art-style.md.
OUTLINE_PX = 2
OUTLINE_COLOR = (16 / 255, 13 / 255, 18 / 255)

build, folder = weapon_kit.load_build()
obj, report = build.build()
print(f"{build.NAME}: {report}")
out = os.path.join(folder, "previews")
os.makedirs(out, exist_ok=True)

scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "PNG"
world = scene.world or bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
background = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
background.inputs[0].default_value = (1, 1, 1, 1)
background.inputs[1].default_value = 0.6

camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
scene.collection.objects.link(camera)
scene.camera = camera
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 1.6
scene.collection.objects.link(sun)


def aim(item, position, target):
    item.location = position
    direction = Vector(target) - Vector(position)
    item.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def render(name, position, target, size, ortho=None, fov=None):
    """ortho is the longest image side in studs, fov its angle in degrees."""
    aim(camera, position, target)
    camera.data.type = "ORTHO" if ortho else "PERSP"
    if ortho:
        camera.data.ortho_scale = ortho
    else:
        camera.data.angle = math.radians(fov)
    # Key light over the camera's left shoulder.
    view = (Vector(target) - Vector(position)).normalized()
    side = view.cross(Vector((0, 0, 1))).normalized()
    aim(sun, -view * 5 - side * 2.5 + Vector((0, 0, 4)), (0, 0, 0))
    scene.render.resolution_x, scene.render.resolution_y = size
    path = os.path.join(out, name)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return path


def load(path):
    image = bpy.data.images.load(path)
    w, h = image.size
    pixels = np.array(image.pixels[:], dtype=np.float32).reshape(h, w, -1)
    return pixels[::-1, :, :3]


def save(pixels, path):
    h, w = pixels.shape[:2]
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[:, :, :3] = pixels
    image = bpy.data.images.new("Preview", w, h)
    image.pixels = rgba[::-1].ravel()
    image.filepath_raw = path
    image.file_format = "PNG"
    image.save()


def weapon_mask(pixels):
    return np.abs(pixels - pixels[0, 0]).max(axis=2) > 0.03


# ---------------------------------------------------------------- the three views

low, high = Vector(report["min"]), Vector(report["max"])
middle, extent = (low + high) / 2, high - low
frame = max(extent.z, extent.x, extent.y) * MARGIN
FAR = 10 + extent.length
width = min(1300, max(600, round(1300 * max(extent.x, extent.y) * 1.3 / frame)))
render("front.png", middle - Vector((0, FAR, 0)), middle, (width, 1300), ortho=frame)
render("side.png", middle + Vector((FAR, 0, 0)), middle, (width, 1300), ortho=frame)
direction = Vector((0.57, -0.78, 0.2)).normalized()
distance = extent.length * MARGIN / (2 * math.tan(math.radians(13.5)))
size = (max(800, width), 1300)
render("three_quarter.png", middle + direction * distance, middle, size, fov=27)

# ---------------------------------------------------------------- in-game view

# As many pixels as it covers on a 1080p screen, tilted as if held, with the outline.
size = (320, 240)
studs_high = 2 * GAME_DISTANCE * math.tan(math.radians(GAME_FOV / 2))
half_width = size[0] / 2 * studs_high / GAME_SCREEN_HEIGHT
pitch = math.radians(GAME_PITCH)
obj.rotation_euler = (0, math.radians(35), 0)
target = obj.rotation_euler.to_matrix() @ middle
offset = Vector((0, -math.cos(pitch), math.sin(pitch))) * GAME_DISTANCE
fov = math.degrees(2 * math.atan(half_width / GAME_DISTANCE))
path = render("ingame_small.png", target + offset, target, size, fov=fov)
obj.rotation_euler = (0, 0, 0)
picture = load(path)
inside = weapon_mask(picture)
grown = inside.copy()
for dy in range(-OUTLINE_PX, OUTLINE_PX + 1):
    for dx in range(-OUTLINE_PX, OUTLINE_PX + 1):
        if dx * dx + dy * dy <= OUTLINE_PX**2 + 1:
            grown |= np.roll(inside, (dy, dx), (0, 1))
picture[grown & ~inside] = OUTLINE_COLOR
save(picture, path)

# ---------------------------------------------------------------- comparison

# Reference on the left, render on the right, at the same scale and height.
# The reference is not in the repo, so this is skipped where it is missing.
reference_path = os.path.join(folder, "reference.png")
if os.path.exists(reference_path):
    left, top, right, bottom = build.REFERENCE["box"]
    scale = build.REFERENCE["px_per_stud"]
    origin_x, origin_y = build.REFERENCE["origin"]
    size = ((right - left) * COMPARE_ZOOM, (bottom - top) * COMPARE_ZOOM)
    x = ((left + right) / 2 - origin_x) / scale
    z = (origin_y - (top + bottom) / 2) / scale
    longest = max(right - left, bottom - top) / scale
    path = render("compare.png", (x, -FAR, z), (x, 0, z), size, ortho=longest)
    mine = load(path)
    reference = load(reference_path)[top:bottom, left:right]
    reference = reference.repeat(COMPARE_ZOOM, 0).repeat(COMPARE_ZOOM, 1)
    drawn, modeled = reference.min(axis=2) < 0.92, weapon_mask(mine)
    overlap = (drawn & modeled).sum() / (drawn | modeled).sum()
    print(f"Outline overlap with the reference: {overlap:.1%}")
    save(np.concatenate([reference, mine], axis=1), path)
else:
    print("No reference.png here: skipped the comparison")
