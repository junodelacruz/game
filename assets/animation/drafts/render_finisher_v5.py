"""The finisher's two clips in one scene, face to face: frames from the gameplay combat camera (Config/Camera combat), side and front. The enemy is
tinted and holds no sword.
The player walks up (the enemy and floor move toward the in-place clip, and the camera follows, as in the game).
blender -b execute.blend --python render_finisher_v2.py -- <skill scripts> <executed.blend> <out folder>"""
import bpy, math, os, sys
from mathutils import Matrix, Vector
A = sys.argv[sys.argv.index("--") + 1:]; sys.path.insert(0, A[0]); sys.dont_write_bytecode = True
import render_common as rc, sword

DISTANCE = 4.8  # studs between the two roots at the stab; Config/Finisher distance
WALK = 3.0  # Config/Finisher walk.distance
ASIDE = 1.0  # Config/Finisher aside: the attacker stands this far to their left, so the blade meets the middle of the chest

sc = bpy.context.scene; OUT = os.path.abspath(A[2]); os.makedirs(OUT, exist_ok=True)
front, _ = rc.setup(); side = rc.side_camera(right=True)
sword.attach("hand")

with bpy.data.libraries.load(os.path.abspath(A[1])) as (source, into):
    into.objects = [n for n in source.objects if n == "Armature" or n.endswith("_Geo")]
turned = Matrix.Translation((0, -DISTANCE - WALK, 0)) @ Matrix.Rotation(math.pi, 4, "Z")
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
middle = Vector((0, -(DISTANCE + WALK) / 2, .55))
side.location = Vector((-40, middle.y, 6.5)); side.rotation_euler = (middle - side.location).to_track_quat("-Z", "Y").to_euler()
side.data.ortho_scale = 13; front.data.ortho_scale = 9.5
camera = bpy.data.cameras.new("C"); camera.sensor_fit = "VERTICAL"; camera.angle_y = math.radians(70)
game = bpy.data.objects.new("C", camera); sc.collection.objects.link(game)
# The normal combat camera, which the finisher leaves alone: as it starts, behind the player and looking at the enemy
RIGHT, FOCUS_HEIGHT, AWAY, PITCH = 1.75, 1.5, 12, math.radians(12)
advance = list(sc["advance"])
floor = next(n for n in bpy.data.materials["RenderFloor"].node_tree.nodes if n.type == "VECT_MATH")

sc.frame_end = 216  # the enemy's clip (ENEMY_END) outlasts the attacker's, who holds their last pose
for f in range(sc.frame_end + 1):
    sc.frame_set(f)
    at = min(f, len(advance) - 1)
    ahead = WALK - advance[at]
    holder.location = (-ASIDE, -DISTANCE - ahead, holder.location.z)
    floor.inputs[1].default_value = (0, -advance[at], .5)
    pivot = Vector((-RIGHT, 0, FOCUS_HEIGHT))  # the player's right is -X, and they face -Y
    game.location = pivot + Vector((0, AWAY * math.cos(PITCH), AWAY * math.sin(PITCH)))
    game.rotation_euler = (pivot - game.location).to_track_quat("-Z", "Y").to_euler()
    for name, cam in (("game", game), ("side", side), ("front", front)):
        rc.shot(cam, f"{OUT}/{name}_{f:03d}.png", 320)
