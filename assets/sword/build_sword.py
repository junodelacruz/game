"""Builds the StarterSword mesh and its palette texture.

Run:  blender -b --factory-startup --python-exit-code 1 --python assets/sword/build_sword.py
(or open it in Blender's Text Editor and press Run to see the result).

Axes: blade points +Z, flat of the blade faces the Y axis, front is -Y.
Origin: center of the grip. 1 Blender unit = 1 stud.

How it works: the *_SHAPE tables hold outlines traced from the front view of the
reference, in reference pixels. The dimensions below scale each part, so change
those to resize a part and the tables to reshape it.
"""

import math
import os

import bmesh
import bpy

# ---------------------------------------------------------------- dimensions (studs)

GRIP_LENGTH = 0.797  # visible leather, guard to pommel
GRIP_WIDTH = 0.223  # X
GRIP_DEPTH = 0.169  # Y
GRIP_SEAM_HEIGHT = 0.026  # height of the V groove between wraps
GRIP_SEAM_INSET = 0.88  # groove radius as a fraction of the grip radius
GRIP_WRAP_FLARE = 1.06  # each wrap is this much wider at its lower edge
GRIP_END_SIZE = 0.86  # the grip narrows to this where it enters the pommel
GRIP_WRAP_SLOPE = 0.45  # rise of a seam per stud of X

GUARD_WIDTH = 0.741
GUARD_HEIGHT = 0.258
GUARD_DEPTH = 0.352

BLADE_LENGTH = 2.790  # tip to root; the root is buried inside the guard
BLADE_WIDTH = 0.399  # widest horizontal slice; also scales the curve
BLADE_THICKNESS = 0.129

POMMEL_LENGTH = 0.281
POMMEL_WIDTH = 0.295
POMMEL_DEPTH = 0.197

MAX_TRIANGLES = 2000
OBJECT_NAME = "StarterSword"

# ---------------------------------------------------------------- palette

PALETTE_FILE = "StarterSword_palette.png"
PALETTE_GRID = 4  # cells per side
PALETTE_CELL_PX = 32
UV_FILL = 0.5  # share of a cell that a face may cover, keeps colors from bleeding

PALETTE = {
    "steel": "#B8C1CC",
    "steel_shade": "#7D889A",
    "dark_steel": "#4B5563",
    "dark_steel_light": "#646D7B",
    "leather": "#6B4A3A",
    "leather_seam": "#38261F",
    "accent": "#8E5AA8",  # on the reference swatches but unused on the sword
}

# ---------------------------------------------------------------- traced shapes (px)
# X is relative to the grip center line, Y is image Y (down).

CENTER_X = 213
GRIP_TOP_Y = 652
GRIP_BOTTOM_Y = 822

# Left edge, ridge and right edge from tip to root: ((x, y, edge), (x, y), (x, y, edge), half)
#   edge = half thickness of that edge as a fraction of the ridge (0 is sharp)
#   half = half thickness at the ridge in px, from the side view
# Two rows sharing a ridge point make a notch.
BLADE_HALF_PX = 13.75
BLADE_WIDTH_PX = 85
BLADE_TIP_Y = 29
BLADE_ROOT_Y = 624
BLADE_SHAPE = [
    ((261, 29, 0), (261, 29), (261, 29, 0), 0),
    ((232, 52, 0), (252, 52), (253, 52, 0), 4.5),
    ((207, 80, 0), (242.5, 80), (244, 80, 0), 7.5),
    ((187, 108, 0), (223, 108), (235, 108, 0), 10.5),
    ((172, 136, 0), (207, 136), (228, 136, 0), 13),
    ((155, 178, 0), (190, 178), (221, 178, 0), 13.75),
    ((143, 220, 0), (180, 220), (217, 220, 0), 13.75),
    ((137, 270, 0), (176, 270), (215.5, 262, 0), 13.75),
    ((137, 318, 0), (179, 318), (218, 318, 0), 13.75),
    ((143, 374, 0), (189, 374), (226, 374, 0), 13.75),
    ((154, 430, 0), (201, 430), (236, 430, 0), 13.75),
    ((160, 470, 0), (209, 470), (243, 470, 0), 13.75),
    ((161, 501, 0), (213, 502), (246.5, 502, 0), 13.75),
    ((183, 502, 0.42), (213, 502), (246.5, 502, 0), 13.75),
    ((187, 528, 0.42), (216, 535), (250, 535, 0), 13.75),
    ((188, 556, 0.42), (217, 574), (255.5, 572, 0), 13.75),
    ((186, 578, 0.42), (217, 574), (236, 576, 0.45), 13.75),
    ((184, 588, 0.42), (216, 588), (233.5, 586, 0.45), 13.75),
    ((180, 601, 0.42), (215, 602), (237, 601, 0.45), 13.75),
    ((168, 624, 0.42), (214, 624), (250, 624, 0.45), 13.75),
]

# Columns from left tip to right tip: top, crease, bottom as (x, y, half depth)
GUARD_WIDTH_PX = 158
GUARD_HEIGHT_PX = 55
GUARD_DEPTH_PX = 75
GUARD_SHAPE = [
    ((131, 635, 15), (131, 635, 15), (141, 654, 13)),
    ((158, 620, 17), (160, 628, 24), (159, 648, 17)),
    ((180, 611, 22), (187, 626, 31), (181, 645, 22)),
    ((213, 601, 26), (222, 635, 37.5), (214, 656, 26)),
    ((248, 616, 22), (250, 630, 31), (246, 645.5, 22)),
    ((264, 617.5, 17), (266, 628, 24), (265, 645, 17)),
    ((284, 616, 15), (284, 616, 15), (289, 649, 13)),
]
# Small dark collar under the guard: (y, half width, half depth)
COLLAR_SHAPE = [(638, 33, 20.5), (645, 33, 20.5), (653, 27, 19.5)]

GRIP_SEAM_YS = [679, 707, 737, 774, 805]  # where seams cross the center line
GRIP_ROOT_TOP_Y = 642  # hidden in the guard
GRIP_ROOT_BOTTOM_Y = 830  # hidden in the pommel

POMMEL_LENGTH_PX = 60
POMMEL_WIDTH_PX = 63
POMMEL_DEPTH_PX = 42
POMMEL_TIP = (217, 882)
# (center x, side y, front facet y, half width, half depth, half width of front facet)
# The top ring has to stay wider than the end of the grip (GRIP_END_SIZE).
POMMEL_SHAPE = [
    (213, 822, 822, 25, 19, 14),
    (215.5, 831, 837, 31.5, 21, 9.5),
    (216, 848, 850, 28.5, 19.5, 8),
]

# ---------------------------------------------------------------- helpers


def hex_to_rgb(value):
    return [int(value[i : i + 2], 16) / 255 for i in (1, 3, 5)]


def cell_center(name):
    index = list(PALETTE).index(name)
    col, row = index % PALETTE_GRID, index // PALETTE_GRID
    return (col + 0.5) / PALETTE_GRID, (row + 0.5) / PALETTE_GRID


class Part:
    """A closed solid collected face by face. Repeated points share a vertex."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.verts = {}

    def vert(self, co):
        key = tuple(round(c, 6) + 0.0 for c in co)
        if key not in self.verts:
            self.verts[key] = self.bm.verts.new(key)
        return self.verts[key]

    def face(self, points, color):
        loop = []
        for point in points:
            v = self.vert(point)
            if v not in loop:
                loop.append(v)
        if len(loop) < 3:
            return
        face = self.bm.faces.new(loop)
        for corner in face.loops:
            corner[self.uv].uv = cell_center(color)

    def both_sides(self, points, color):
        """Adds a face and its copy mirrored across the blade plane (Y)."""
        self.face(points, color)
        self.face([(x, -y, z) for x, y, z in points], color)

    def finish(self):
        bmesh.ops.triangulate(self.bm, faces=self.bm.faces[:])
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces[:])
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj


def loft(part, rings, colors, cap_color):
    """Joins rings with equal point counts. colors(ring, side) names the cell."""
    count = len(rings[0])
    for r in range(len(rings) - 1):
        for i in range(count):
            j = (i + 1) % count
            part.face(
                [rings[r][i], rings[r][j], rings[r + 1][j], rings[r + 1][i]],
                colors(r, i),
            )
    part.face(rings[0], cap_color)
    part.face(rings[-1], cap_color)


def octagon(half_w, half_d):
    """Flattened octagon with its wide flats facing front and back."""
    a, b = 0.5 * half_w, 0.45 * half_d
    return [
        (half_w, -b), (half_w, b), (a, half_d), (-a, half_d),
        (-half_w, b), (-half_w, -b), (-a, -half_d), (a, -half_d),
    ]  # fmt: skip


# ---------------------------------------------------------------- parts


def guard_z(y):
    return GRIP_LENGTH / 2 + (GRIP_TOP_Y - y) * GUARD_HEIGHT / GUARD_HEIGHT_PX


def build_blade():
    part = Part("Blade")
    scale_x = BLADE_WIDTH / BLADE_WIDTH_PX
    scale_y = BLADE_THICKNESS / (2 * BLADE_HALF_PX)
    scale_z = BLADE_LENGTH / (BLADE_ROOT_Y - BLADE_TIP_Y)
    root_z = guard_z(BLADE_ROOT_Y)

    def point(x, y, half):
        return (
            (x - CENTER_X) * scale_x,
            -half * scale_y,
            root_z + (BLADE_ROOT_Y - y) * scale_z,
        )

    def back(p):
        return (p[0], -p[1], p[2])

    rows = [
        (point(l[0], l[1], l[2] * h), point(*m, h), point(r[0], r[1], r[2] * h))
        for l, m, r, h in BLADE_SHAPE
    ]
    for (l0, m0, r0), (l1, m1, r1) in zip(rows, rows[1:]):
        part.both_sides([l0, l1, m1, m0], "steel")
        part.both_sides([m0, m1, r1, r0], "steel_shade")
        part.face([l0, l1, back(l1), back(l0)], "steel")
        part.face([r0, r1, back(r1), back(r0)], "steel_shade")
    l, m, r = rows[-1]
    part.face([l, m, r, back(r), back(m), back(l)], "steel_shade")
    return part.finish()


def build_guard():
    part = Part("Guard")
    scale_x = GUARD_WIDTH / GUARD_WIDTH_PX
    scale_y = GUARD_DEPTH / GUARD_DEPTH_PX

    def point(p):
        return ((p[0] - CENTER_X) * scale_x, -p[2] * scale_y, guard_z(p[1]))

    def back(p):
        return (p[0], -p[1], p[2])

    columns = [[point(p) for p in column] for column in GUARD_SHAPE]
    for (t0, c0, b0), (t1, c1, b1) in zip(columns, columns[1:]):
        part.both_sides([t0, c0, c1, t1], "dark_steel_light")
        part.both_sides([c0, b0, b1, c1], "dark_steel")
        part.face([t0, t1, back(t1), back(t0)], "dark_steel_light")
        part.face([b0, b1, back(b1), back(b0)], "dark_steel")
    for t, c, b in (columns[0], columns[-1]):
        part.face([t, c, b, back(b), back(c), back(t)], "dark_steel")
    return part.finish()


def build_collar():
    part = Part("Collar")
    scale_x = GUARD_WIDTH / GUARD_WIDTH_PX
    scale_y = GUARD_DEPTH / GUARD_DEPTH_PX
    rings = [
        [(x * scale_x, y * scale_y, guard_z(row)) for x, y in octagon(w, d)]
        for row, w, d in COLLAR_SHAPE
    ]
    loft(part, rings, lambda r, i: "dark_steel", "dark_steel")
    return part.finish()


def build_grip():
    part = Part("Grip")
    scale_z = GRIP_LENGTH / (GRIP_BOTTOM_Y - GRIP_TOP_Y)
    middle = (GRIP_TOP_Y + GRIP_BOTTOM_Y) / 2
    rings, seam_rings = [], set()

    def ring(z, size, slope=GRIP_WRAP_SLOPE):
        outline = octagon(GRIP_WIDTH / 2 * size, GRIP_DEPTH / 2 * size)
        rings.append([(x, y, z + x * slope) for x, y in outline])

    ring((middle - GRIP_ROOT_TOP_Y) * scale_z, 1.0, 0)
    for seam_y in GRIP_SEAM_YS:
        z = (middle - seam_y) * scale_z
        ring(z + GRIP_SEAM_HEIGHT / 2, GRIP_WRAP_FLARE)
        seam_rings.update((len(rings) - 1, len(rings)))
        ring(z, GRIP_SEAM_INSET)
        ring(z - GRIP_SEAM_HEIGHT / 2, 1.0)
    ring((middle - GRIP_BOTTOM_Y) * scale_z, GRIP_END_SIZE, 0)
    ring((middle - GRIP_ROOT_BOTTOM_Y) * scale_z, GRIP_END_SIZE, 0)

    loft(
        part,
        rings,
        lambda r, i: "leather_seam" if r in seam_rings else "leather",
        "leather",
    )
    return part.finish()


def build_pommel():
    part = Part("Pommel")
    scale_x = POMMEL_WIDTH / POMMEL_WIDTH_PX
    scale_y = POMMEL_DEPTH / POMMEL_DEPTH_PX
    scale_z = POMMEL_LENGTH / POMMEL_LENGTH_PX

    def point(x, depth, y):
        z = -GRIP_LENGTH / 2 - (y - GRIP_BOTTOM_Y) * scale_z
        return ((x - CENTER_X) * scale_x, depth * scale_y, z)

    rings = []
    for c, side_y, front_y, w, d, facet in POMMEL_SHAPE:
        rings.append([
            point(c - w, 0, side_y),
            point(c - facet, -d, front_y),
            point(c + facet, -d, front_y),
            point(c + w, 0, side_y),
            point(c + facet, d, front_y),
            point(c - facet, d, front_y),
        ])
    rings.append([point(POMMEL_TIP[0], 0, POMMEL_TIP[1])] * 6)

    def color(ring, side):
        is_center_facet = side in (1, 4)
        return "dark_steel_light" if ring == 0 or is_center_facet else "dark_steel"

    loft(part, rings, color, "dark_steel")
    return part.finish()


# ---------------------------------------------------------------- assembly


def union(parts):
    """Fuses the parts into one skin, which removes every buried face."""
    base = parts[0]
    for other in parts[1:]:
        modifier = base.modifiers.new("Union", "BOOLEAN")
        modifier.operation = "UNION"
        modifier.solver = "EXACT"
        modifier.object = other
        depsgraph = bpy.context.evaluated_depsgraph_get()
        mesh = bpy.data.meshes.new_from_object(base.evaluated_get(depsgraph))
        base.modifiers.clear()
        base.data = mesh
        bpy.data.objects.remove(other)
    return base


def spread_uvs(bm):
    """Gives each face a small real UV area inside its color cell."""
    uv = bm.loops.layers.uv.active
    half = UV_FILL / PALETTE_GRID / 2
    for face in bm.faces:
        center = face.loops[0][uv].uv.copy()
        # Snap to the cell middle, so the boolean's interpolation cannot drift.
        center.x = (math.floor(center.x * PALETTE_GRID) + 0.5) / PALETTE_GRID
        center.y = (math.floor(center.y * PALETTE_GRID) + 0.5) / PALETTE_GRID
        axis_u = (face.verts[1].co - face.verts[0].co).normalized()
        axis_v = face.normal.cross(axis_u)
        middle = face.calc_center_median()
        reach = max((v.co - middle).length for v in face.verts)
        for loop in face.loops:
            offset = loop.vert.co - middle
            loop[uv].uv = (
                center.x + offset.dot(axis_u) / reach * half,
                center.y + offset.dot(axis_v) / reach * half,
            )


def build_palette():
    size = PALETTE_GRID * PALETTE_CELL_PX
    pixels = [0.0, 0.0, 0.0, 1.0] * (size * size)
    for index, value in enumerate(PALETTE.values()):
        col, row = index % PALETTE_GRID, index // PALETTE_GRID
        rgba = hex_to_rgb(value) + [1.0]
        for y in range(row * PALETTE_CELL_PX, (row + 1) * PALETTE_CELL_PX):
            start = (y * size + col * PALETTE_CELL_PX) * 4
            pixels[start : start + PALETTE_CELL_PX * 4] = rgba * PALETTE_CELL_PX
    image = bpy.data.images.new("StarterSword_palette", size, size)
    image.pixels = pixels
    image.filepath_raw = os.path.join(
        os.path.dirname(os.path.abspath(__file__)), PALETTE_FILE
    )
    image.file_format = "PNG"
    image.save()
    return image


def build_material():
    material = bpy.data.materials.new(OBJECT_NAME)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Roughness"].default_value = 1.0
    shader.inputs["Specular IOR Level"].default_value = 0.0
    texture = nodes.new("ShaderNodeTexImage")
    texture.image = build_palette()
    texture.interpolation = "Closest"
    material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    return material


def check(obj):
    """Raises if the mesh breaks a requirement. Returns the numbers to report."""
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.normal_update()
    problems = []
    if any(not e.is_manifold or not e.is_contiguous for e in bm.edges):
        problems.append("non-manifold or flipped edges")
    if any(not v.is_manifold for v in bm.verts):
        problems.append("non-manifold vertices")
    if any(f.calc_area() < 1e-8 for f in bm.faces):
        problems.append("zero-area faces")
    if bm.calc_volume(signed=True) <= 0:
        problems.append("normals point inward")
    if len(bm.faces) >= MAX_TRIANGLES:
        problems.append(f"{len(bm.faces)} triangles")

    # One connected shell means no part is buried inside another.
    seen, stack = set(), [bm.verts[:][0]]
    while stack:
        v = stack.pop()
        if v not in seen:
            seen.add(v)
            stack.extend(e.other_vert(v) for e in v.link_edges)
    if len(seen) != len(bm.verts):
        problems.append("more than one shell")
    from mathutils.bvhtree import BVHTree

    tree = BVHTree.FromBMesh(bm)
    faces = bm.faces[:]
    crossing = [
        (a, b)
        for a, b in tree.overlap(tree)
        if a < b and not set(faces[a].verts) & set(faces[b].verts)
    ]
    if crossing:
        problems.append(f"{len(crossing)} self-intersections")

    low = [min(v.co[i] for v in bm.verts) for i in range(3)]
    high = [max(v.co[i] for v in bm.verts) for i in range(3)]
    triangles = len(bm.faces)
    bm.free()
    if problems:
        raise RuntimeError("StarterSword check failed: " + ", ".join(problems))
    return {
        "triangles": triangles,
        "size": [round(b - a, 3) for a, b in zip(low, high)],
        "min": [round(v, 3) for v in low],
        "max": [round(v, 3) for v in high],
        "origin": list(obj.location),
    }


def build():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)

    obj = union([
        build_guard(), build_blade(), build_collar(), build_grip(), build_pommel()
    ])  # fmt: skip
    obj.name = obj.data.name = OBJECT_NAME

    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-4)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.normal_update()
    spread_uvs(bm)
    for face in bm.faces:
        face.smooth = False  # hard edges
        face.material_index = 0
    bm.to_mesh(obj.data)
    bm.free()

    obj.data.materials.clear()
    obj.data.materials.append(build_material())
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    return obj, check(obj)


if __name__ == "__main__":
    print("StarterSword:", build()[1])
