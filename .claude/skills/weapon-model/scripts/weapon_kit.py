"""Shared code for weapon build scripts, taken from assets/sword/build_sword.py.

Axes: blade or head points +Z, the flat faces the Y axis, front is -Y.
Origin: center of the grip, where the right hand holds it. 1 Blender unit = 1 stud.

A build script (assets/<weapon>/build_<weapon>.py) must have:
    NAME       object and file name, such as "StarterAxe"
    REFERENCE  dict(box=(left, top, right, bottom), px_per_stud=..., origin=(x, y))
               the front view in reference.png; origin is the grip center in pixels
    build()    returns kit.assemble([...parts...])
See references/modeling-and-export.md for a skeleton.
"""

import importlib.util
import math
import os
import sys

import bmesh
import bpy
from mathutils.bvhtree import BVHTree

MAX_TRIANGLES = 2000
PALETTE_GRID = 4  # cells per side, so 16 colors at most
PALETTE_CELL_PX = 32
UV_FILL = 0.5  # share of a cell that a face may cover, keeps colors from bleeding


def load_build():
    """Loads the build script named after `--` on the command line."""
    if "--" not in sys.argv:
        raise SystemExit("Usage: blender ... --python <script> -- <build_weapon.py>")
    path = os.path.abspath(sys.argv[sys.argv.index("--") + 1])
    spec = importlib.util.spec_from_file_location("weapon_build", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module, os.path.dirname(path)


def back(point):
    """The same point on the other side of the weapon."""
    return (point[0], -point[1], point[2])


def octagon(half_w, half_d):
    """Flattened octagon with its wide flats facing front and back. For grips."""
    a, b = 0.5 * half_w, 0.45 * half_d
    return [
        (half_w, -b), (half_w, b), (a, half_d), (-a, half_d),
        (-half_w, b), (-half_w, -b), (-a, -half_d), (a, -half_d),
    ]  # fmt: skip


class Part:
    """A closed solid collected face by face. Repeated points share a vertex."""

    def __init__(self, kit, name):
        self.kit = kit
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
        """Adds a face. Points that coincide are merged, and lines are skipped."""
        loop = []
        for point in points:
            v = self.vert(point)
            if v not in loop:
                loop.append(v)
        if len(loop) < 3:
            return
        face = self.bm.faces.new(loop)
        for corner in face.loops:
            corner[self.uv].uv = self.kit.cell_center(color)

    def both_sides(self, points, color):
        """Adds a face and its copy on the other side of the weapon."""
        self.face(points, color)
        self.face([back(p) for p in points], color)

    def loft(self, rings, colors, cap_color):
        """Joins rings with equal point counts. colors(ring, side) names the color."""
        count = len(rings[0])
        for r in range(len(rings) - 1):
            for i in range(count):
                j = (i + 1) % count
                self.face(
                    [rings[r][i], rings[r][j], rings[r + 1][j], rings[r + 1][i]],
                    colors(r, i),
                )
        self.face(rings[0], cap_color)
        self.face(rings[-1], cap_color)

    def finish(self):
        bmesh.ops.triangulate(self.bm, faces=self.bm.faces[:])
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces[:])
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj


class Kit:
    """One weapon's name, folder and palette ({color name: "#RRGGBB"})."""

    def __init__(self, name, folder, palette):
        if len(palette) > PALETTE_GRID**2:
            raise ValueError(f"The palette holds {PALETTE_GRID**2} colors at most")
        self.name, self.folder, self.palette = name, folder, palette

    def part(self, name):
        return Part(self, name)

    def cell_center(self, color):
        index = list(self.palette).index(color)
        col, row = index % PALETTE_GRID, index // PALETTE_GRID
        return (col + 0.5) / PALETTE_GRID, (row + 0.5) / PALETTE_GRID

    def assemble(self, make_parts):
        """Builds the parts and fuses them into one mesh.

        make_parts: functions that each return part.finish(). Start with the part
        that touches the most others. Returns (object, report).
        """
        for old in list(bpy.data.objects):
            bpy.data.objects.remove(old)
        obj = _union([make() for make in make_parts])
        obj.name = obj.data.name = self.name

        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
        bmesh.ops.dissolve_degenerate(bm, edges=bm.edges[:], dist=1e-4)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        bm.normal_update()
        _spread_uvs(bm)
        for face in bm.faces:
            face.smooth = False  # hard edges
            face.material_index = 0
        bm.to_mesh(obj.data)
        bm.free()

        obj.data.materials.clear()
        obj.data.materials.append(self._material())
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        return obj, check(obj)

    def _palette_image(self):
        size = PALETTE_GRID * PALETTE_CELL_PX
        pixels = [0.0, 0.0, 0.0, 1.0] * (size * size)
        for index, value in enumerate(self.palette.values()):
            col, row = index % PALETTE_GRID, index // PALETTE_GRID
            rgba = [int(value[i : i + 2], 16) / 255 for i in (1, 3, 5)] + [1.0]
            for y in range(row * PALETTE_CELL_PX, (row + 1) * PALETTE_CELL_PX):
                start = (y * size + col * PALETTE_CELL_PX) * 4
                pixels[start : start + PALETTE_CELL_PX * 4] = rgba * PALETTE_CELL_PX
        image = bpy.data.images.new(self.name + "_palette", size, size)
        image.pixels = pixels
        image.filepath_raw = os.path.join(self.folder, self.name + "_palette.png")
        image.file_format = "PNG"
        image.save()
        return image

    def _material(self):
        material = bpy.data.materials.new(self.name)
        material.use_nodes = True
        nodes = material.node_tree.nodes
        shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
        shader.inputs["Roughness"].default_value = 1.0
        shader.inputs["Specular IOR Level"].default_value = 0.0
        texture = nodes.new("ShaderNodeTexImage")
        texture.image = self._palette_image()
        texture.interpolation = "Closest"
        material.node_tree.links.new(
            texture.outputs["Color"], shader.inputs["Base Color"]
        )
        return material


def _union(parts):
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


def _spread_uvs(bm):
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

    # One connected shell means every part touches and none is buried in another.
    seen, stack = set(), [bm.verts[:][0]]
    while stack:
        v = stack.pop()
        if v not in seen:
            seen.add(v)
            stack.extend(e.other_vert(v) for e in v.link_edges)
    if len(seen) != len(bm.verts):
        problems.append("more than one shell")

    faces = bm.faces[:]
    tree = BVHTree.FromBMesh(bm)
    crossing = sum(
        a < b and not set(faces[a].verts) & set(faces[b].verts)
        for a, b in tree.overlap(tree)
    )
    if crossing:
        problems.append(f"{crossing} self-intersections")

    low = [min(v.co[i] for v in bm.verts) for i in range(3)]
    high = [max(v.co[i] for v in bm.verts) for i in range(3)]
    triangles = len(bm.faces)
    bm.free()
    if problems:
        raise RuntimeError(f"{obj.name} check failed: " + ", ".join(problems))
    return {
        "triangles": triangles,
        "size": [round(b - a, 3) for a, b in zip(low, high)],
        "min": [round(v, 3) for v in low],
        "max": [round(v, 3) for v in high],
        # Roblox centers a mesh on its bounding box: the grip is this far from it.
        "grip from center": [round(-(a + b) / 2, 3) for a, b in zip(low, high)],
    }
