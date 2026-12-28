"""Tests for sword.py and check_sword.py. Saves nothing.
Run: blender --background --factory-startup ../assets/rig_working.blend --python-exit-code 1 --python test_sword.py"""
import bpy, os, sys
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import check_sword, sword

sc = bpy.context.scene; arm = bpy.data.objects["Armature"]
for o in bpy.data.objects:
    if o.animation_data: o.animation_data_clear()
for pb in arm.pose.bones: pb.matrix_basis = Matrix()
blade = sword.attach()

def points():
    bpy.context.view_layer.update(); return check_sword.verts(blade)[0]

def cut():
    return check_sword.measure(blade, 0, 0)

# Rest pose: the grip is in the hand, the blade points straight forward (-Y) and curves up
grip = sum(sword.bounds(bpy.data.objects["RightHand_Geo"]), Vector()) / 2 + Vector((0, 0, sword.HAND_C0[1]))
tip = max(points(), key=lambda p: (p - grip).length)
assert abs((tip - grip).length - 3.32) < .05, f"tip is {(tip - grip).length:.3f} studs from the grip"
assert tip.y < -3 and abs(tip.x - grip.x) < .01, f"blade does not point forward: {tip}"
assert .2 < tip.z - grip.z < .3, f"the curved tip should rise, cutting edge down: {tip.z - grip.z:.3f}"
assert min((p - grip).length for p in points()) < .2, "no part of the sword is at the grip"
cuts, under, _ = cut()
assert not cuts and not under, f"rest pose should be clean: {cuts} {under}"

# It follows the hand: moving the whole character moves it the same way
before = points()[0].copy()
arm.pose.bones["LowerTorso"].location = (0, 1, 0)
assert (points()[0] - before - Vector((0, 0, 1))).length < 1e-4, "the sword did not follow the hand"

# ...and it is found when it goes into the floor or the body
arm.pose.bones["LowerTorso"].location = (0, -2.1, 0)
assert cut()[1] == [0.0], "a sword below the floor was not reported"
arm.pose.bones["LowerTorso"].location = (0, 0, 0)
blade.constraints.clear(); blade.matrix_basis = Matrix.Translation((1.5, 0, 0)) @ blade.matrix_basis
assert {"LeftUpperArm", "LeftLowerArm", "LeftHand", "UpperTorso", "LowerTorso"} & set(cut()[0]), "a sword through the body was not reported"

# The right forearm only counts when the blade is in it, not the crossguard
blade.matrix_basis = Matrix.Translation((-1.5, 0, 0)) @ blade.matrix_basis
assert "RightLowerArm" not in cut()[0]
blade.matrix_basis = Matrix.Translation((0, 2, .4)) @ blade.matrix_basis
assert "RightLowerArm" in cut()[0], "the blade through the right forearm was not reported"

assert check_sword.spans([0, .25, .5, 3]) == "0-0.5, 3"
print("SWORD TESTS passed")
