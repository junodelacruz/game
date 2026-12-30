"""Tests that check_style.py measures a broken pose as broken. Saves nothing.
Run: blender --background --factory-startup ../assets/rig_working.blend --python-exit-code 1 --python test_check_style.py"""
import bpy, math, os, sys
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import check_style, style, sword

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
only("foot rotation", "LeftFoot")
bpy.context.scene["loose_feet"] = True
assert not any("foot rotation" in f for f in failures()), "clips from before the rule may turn the feet"
del bpy.context.scene["loose_feet"]

# A thigh flipped round its own length for one frame looks the same in renders, but not once blended
for f, turn in ((0, 0), (1, 150)):
    pose("LeftUpperLeg", turn=Matrix.Rotation(math.radians(turn), 4, "Y"))
    arm.pose.bones["LeftUpperLeg"].rotation_mode = "QUATERNION"
    arm.pose.bones["LeftUpperLeg"].rotation_quaternion = Matrix.Rotation(math.radians(turn), 4, "Y").to_quaternion()
    arm.pose.bones["LeftUpperLeg"].keyframe_insert("rotation_quaternion", frame=f)
found = style.judge(check_style.measure_body(0, 1))
assert any(f.startswith("FAIL spin: frame 1, LeftUpperLeg, 150") for f in found), f"spin not reported: {found}"
arm.animation_data_clear()

# The sword is measured too: clean at rest, and reported with a value below the floor or through the body
blade = sword.attach()
pose()
assert not style.judge(check_style.measure_sword(blade, 0, 0))
pose("LowerTorso", move=(0, -2.1, 0))
assert any(f.startswith("FAIL sword below floor: frame 0, Sword/floor") for f in style.judge(check_style.measure_sword(blade, 0, 0)))
pose()
blade.constraints.clear(); blade.matrix_basis = Matrix.Translation((1.5, 0, 0)) @ blade.matrix_basis
assert any(f.startswith("FAIL sword clipping: frame 0, Sword/") for f in style.judge(check_style.measure_sword(blade, 0, 0)))
print("STYLE TESTS passed")
