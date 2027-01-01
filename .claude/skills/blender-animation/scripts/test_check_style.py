"""Tests that check_style.py measures a broken pose as broken. Saves nothing.
Run: blender --background --factory-startup ../assets/rig_working.blend --python-exit-code 1 --python test_check_style.py"""
import bpy, math, os, sys
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import check_style, check_sword, style, sword

arm = bpy.data.objects["Armature"]
for o in bpy.data.objects:
    if o.animation_data: o.animation_data_clear()


def pose(bone=None, move=None, turn=None):
    """Rest pose with one bone moved (studs, in armature space) or turned (matrix)."""
    for pb in arm.pose.bones: pb.matrix_basis = Matrix()
    if bone:
        rest = arm.data.bones[bone].matrix_local.to_3x3()
        m = turn or Matrix()
        if move: m = Matrix.Translation(rest.inverted() @ Vector(move)) @ m
        arm.pose.bones[bone].matrix_basis = m


def failures():
    return style.judge(check_style.measure_body(0, 0))


def only(check, parts):
    found = failures()
    assert any(f.startswith(f"FAIL {check}: frame 0, {parts}, ") for f in found), f"{check} {parts} not reported: {found}"
    return found


pose()
assert not failures(), f"the rest pose should pass: {failures()}"

# A limb pulled off its joint is a gap there, and nowhere else. +X is the character's left
pose("LeftUpperArm", move=(0.3, 0, 0))
found = only("gap", "LeftUpperArm/UpperTorso")
assert len(found) == 1, f"only the separated joint should fail: {found}"
pose("LeftLowerLeg", move=(0, -0.8, 0))     # further: knee parts overlap deeply at rest
only("gap", "LeftLowerLeg/LeftUpperLeg")

# Slightly into each other is not a gap or a failure
pose("LeftUpperArm", move=(-0.05, 0, 0))
assert not failures(), f"slight clipping should pass: {failures()}"

# An arm pushed well into the torso
pose("LeftUpperArm", move=(-0.8, 0, 0))
only("arm in body", "LeftUpperArm/UpperTorso")

pose("LeftHand", turn=Matrix.Rotation(math.radians(20), 4, "X"))
only("hand rotation", "LeftHand")
pose("LeftFoot", turn=Matrix.Rotation(math.radians(20), 4, "X"))
assert not failures(), f"the foot may turn at the ankle: {failures()}"

# A thigh flipped round its own length for one frame looks the same in renders, but not once blended
for f, turn in ((0, 0), (1, 150)):
    pose("LeftUpperLeg", turn=Matrix.Rotation(math.radians(turn), 4, "Y"))
    arm.pose.bones["LeftUpperLeg"].rotation_mode = "QUATERNION"
    arm.pose.bones["LeftUpperLeg"].rotation_quaternion = Matrix.Rotation(math.radians(turn), 4, "Y").to_quaternion()
    arm.pose.bones["LeftUpperLeg"].keyframe_insert("rotation_quaternion", frame=f)
found = style.judge(check_style.measure_body(0, 1))
assert any(f.startswith("FAIL spin: frame 1, LeftUpperLeg, 150") for f in found), f"spin not reported: {found}"
arm.animation_data_clear()

# An arm that jumps in one frame, and one that goes out and back slowly enough to pass that
def swing_arm(*degrees):
    pose()
    pb = arm.pose.bones["LeftUpperArm"]; pb.rotation_mode = "QUATERNION"
    for f, d in enumerate(degrees):
        pb.rotation_quaternion = Matrix.Rotation(math.radians(d), 4, "X").to_quaternion()
        pb.keyframe_insert("rotation_quaternion", frame=f)
    found = style.judge(check_style.measure_body(0, len(degrees) - 1))
    arm.animation_data_clear()
    return found

found = swing_arm(0, -80)
assert any(f.startswith("FAIL arm whip: frame 1, LeftUpperArm") for f in found), f"arm whip not reported: {found}"
found = swing_arm(0, -25, -50, -75, -50, -25, 0)
assert any(f.startswith("FAIL arm wander: frame 6, LeftUpperArm") for f in found), f"arm wander not reported: {found}"
assert not any("arm whip" in f for f in found), found
assert not any("arm w" in f for f in swing_arm(0, -25, -50, -75, -100, -125, -150)), "a steady swing should pass"

# A forearm folded backward under a hanging arm
pose("LeftLowerArm", turn=(lambda m: m.inverted() @ Matrix.Rotation(math.radians(70), 4, "X") @ m)(arm.data.bones["LeftLowerArm"].matrix_local.to_3x3().to_4x4()))
found = failures()
assert any(f.startswith("FAIL elbow wrong way: frame 0, LeftLowerArm") for f in found), f"backward elbow not reported: {found}"
pose("LeftLowerArm", turn=(lambda m: m.inverted() @ Matrix.Rotation(math.radians(-70), 4, "X") @ m)(arm.data.bones["LeftLowerArm"].matrix_local.to_3x3().to_4x4()))
assert not any("elbow" in f for f in failures()), "a forward elbow is natural"

# A pose the script says it reaches: the rest pose is no overhead, and its sword is in view
blade = sword.attach()
pose()
found = style.judge(check_style.measure_intent(blade, "0:overhead"))
assert any(f.startswith("FAIL pose intent: frame 0, overhead") for f in found), f"missed overhead not reported: {found}"
assert not style.judge(check_style.measure_intent(blade, "0:sword seen"))
# Arms straight up and brought in over the head, the blade pointing up
for s, sg in (("Left", 1), ("Right", -1)):
    pb = arm.pose.bones[s + "UpperArm"]; rest = arm.data.bones[pb.name].matrix_local.to_3x3().to_4x4()
    pb.matrix_basis = rest.inverted() @ Matrix.Translation((-sg * .6, .5, 0)) @ Matrix.Rotation(math.radians(180), 4, "X") @ rest
bpy.context.view_layer.update()
hand = arm.matrix_world @ arm.pose.bones["RightHand"].head
blade.constraints.clear()
v, _ = check_sword.verts(blade)
blade.matrix_world = Matrix.Translation(Vector((hand.x, hand.y, hand.z + 2)) - sum((v[i] for i in blade["blade"]), Vector()) / len(blade["blade"])) @ blade.matrix_world
bpy.context.view_layer.update()
found = style.judge(check_style.measure_intent(blade, "0:overhead"))
assert not found, f"an overhead should pass: {found}"
pose()
bpy.data.objects.remove(blade)

# A swung sword: fine with the sharp (convex, mesh -X) edge first, reported with the spine first
blade = sword.attach()
blade.constraints.clear(); at = blade.matrix_world.copy(); blade.rotation_mode = "QUATERNION"
bpy.context.scene.frame_start, bpy.context.scene.frame_end = 0, 2
edge = (at.to_3x3().normalized() @ Vector((-1, 0, 0))).normalized()
for sign, leads in ((1, True), (-1, False)):
    blade.animation_data_clear()
    for f in range(3):
        blade.matrix_world = Matrix.Translation(edge * sign * f) @ at
        for path in ("location", "rotation_quaternion", "scale"): blade.keyframe_insert(path, frame=f)
    found = style.judge(check_style.measure_intent(blade, "1-1:edge leads"))
    assert (not found) == leads, f"edge leading is {leads}: {found}"
bpy.context.scene.frame_set(0)
bpy.data.objects.remove(blade)

# The sword is measured too: clean at rest, and reported with a value below the floor or through the body
blade = sword.attach()
pose()
assert not style.judge(check_style.measure_sword(blade, 0, 0))
pose("LowerTorso", move=(0, -2.1, 0))
assert any(f.startswith("FAIL sword below floor: frame 0, Sword/floor") for f in style.judge(check_style.measure_sword(blade, 0, 0)))
pose()
blade.constraints.clear(); blade.matrix_basis = Matrix.Translation((1.5, 0, 0)) @ blade.matrix_basis
assert any(f.startswith("FAIL sword clipping: frame 0, Sword/") for f in style.judge(check_style.measure_sword(blade, 0, 0)))
pose("LeftFoot", move=(0, -1.0, 0))
assert any(f.startswith("FAIL below floor: frame 0, LeftFoot") for f in failures()), "a foot through the floor"
assert check_style.falls("3:overhead;0-29:reacts;30-90:falls") == [(0, 29), (30, 90)]
pose()
assert not style.judge(check_style.measure_intent(None, "0-0:falls"))
print("STYLE TESTS passed")
