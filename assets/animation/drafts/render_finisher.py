"""The finisher's two clips in one scene, face to face: frames from the game, side and front cameras. The enemy is
tinted and holds no sword.
blender -b execute.blend --python render_finisher.py -- <skill scripts> <executed.blend> <out folder>"""
import bpy, math, os, sys
from mathutils import Matrix, Vector
A = sys.argv[sys.argv.index("--") + 1:]; sys.path.insert(0, A[0]); sys.dont_write_bytecode = True
import render_common as rc, sword

DISTANCE = 4.2  # studs between the two roots; Config/Finisher distance

sc = bpy.context.scene; OUT = os.path.abspath(A[2]); os.makedirs(OUT, exist_ok=True)
front, _ = rc.setup(); side = rc.side_camera(right=True)
sword.attach("hand")

with bpy.data.libraries.load(os.path.abspath(A[1])) as (source, into):
    into.objects = [n for n in source.objects if n == "Armature" or n.endswith("_Geo")]
turned = Matrix.Translation((0, -DISTANCE, 0)) @ Matrix.Rotation(math.pi, 4, "Z")
holder = bpy.data.objects.new("Enemy", None); sc.collection.objects.link(holder); holder.matrix_world = turned
tint = {}
for o in into.objects:
    sc.collection.objects.link(o)
    if not o.parent:
        o.parent = holder
    for slot in o.material_slots:
        m = tint.get(slot.material)
        if not m:
            m = tint[slot.material] = bpy.data.materials.new("EnemySkin"); m.use_nodes = True
            b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
            b.inputs["Base Color"].default_value = (.35, .09, .07, 1)
        slot.material = m
rc.solid_skin()

# Both stay in the picture
middle = Vector((0, -DISTANCE / 2, .55))
side.location = Vector((-40, middle.y, 6.5)); side.rotation_euler = (middle - side.location).to_track_quat("-Z", "Y").to_euler()
side.data.ortho_scale = 11; front.data.ortho_scale = 9.5
camera = bpy.data.cameras.new("C"); camera.sensor_fit = "VERTICAL"; camera.angle_y = math.radians(70)
game = bpy.data.objects.new("C", camera); sc.collection.objects.link(game)
# The finisher's own shot (Config/Finisher camera): low, from beside and behind the player's right shoulder
look_at = Vector((0, -DISTANCE * .55, .9))
game.location = look_at + Vector((-7.5, 4.5, 2.2))
game.rotation_euler = (look_at - game.location).to_track_quat("-Z", "Y").to_euler()

for f in range(sc.frame_end + 1):
    sc.frame_set(f)
    for name, cam in (("game", game), ("side", side), ("front", front)):
        rc.shot(cam, f"{OUT}/{name}_{f:03d}.png", 320)
