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
sc.render.fps = 30
blade = sword.attach()
assert sc.render.fps == 30, f"adding the sword changed the frame rate to {sc.render.fps}"

def points():
    bpy.context.view_layer.update(); return check_sword.verts(blade)[0]

def cut():
    return check_sword.measure(blade, 0, 0)

# Rest pose: the grip is in the hand, the blade points forward, out to the character's right (-X) and down
grip = sum(sword.bounds(bpy.data.objects["RightHand_Geo"]), Vector()) / 2 + Vector((0, 0, sword.HAND_C0[1]))
tip = max(points(), key=lambda p: (p - grip).length)
assert abs((tip - grip).length - 3.33) < .05, f"tip is {(tip - grip).length:.3f} studs from the grip"
assert (tip - grip - Vector((-1.47, -2.88, -.8))).length < .05, f"blade does not sit as GripAttachment has it: {tip - grip}"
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
# Put the middle of the blade inside the forearm, whatever angle the grip has
v = points(); middle = sum((v[i] for i in blade["blade"]), Vector()) / len(blade["blade"])
forearm = sum(sword.bounds(bpy.data.objects["RightLowerArm_Geo"]), Vector()) / 2
blade.matrix_basis = Matrix.Translation(forearm - middle) @ blade.matrix_basis
assert "RightLowerArm" in cut()[0], "the blade through the right forearm was not reported"

# Sheathed: it sits behind the back with the handle over the right shoulder, and follows the chest, not the hand
sheathed = sword.attach("back")
def back_points():
    bpy.context.view_layer.update(); return check_sword.verts(sheathed)[0]
before = back_points()
handle, tip = max(before, key=lambda p: p.z), min(before, key=lambda p: p.z)
assert handle.x < -.5 and tip.x > .5, f"the handle is not over the right shoulder: {handle} {tip}"
assert min(p.y for p in before) > .5, "the sheathed sword is inside the torso"
arm.pose.bones["RightUpperArm"].rotation_mode = "XYZ"; arm.pose.bones["RightUpperArm"].rotation_euler = (1, 0, 0)
assert (back_points()[0] - before[0]).length < 1e-5, "the sheathed sword followed the arm"
arm.pose.bones["UpperTorso"].location = (0, 1, 0)
assert (back_points()[0] - before[0] - Vector((0, 0, 1))).length < 1e-4, "the sheathed sword did not follow the chest"

# A draw changes place on its swap frame, a sheathe the other way round, and anything else holds the sword throughout
sc.frame_start, sc.frame_end = 0, 18
assert sword.place_at(sc, 0) == "hand" and sword.held(sc) == (0, 18)
sc["sword_swap"], sc["sword_from"] = 7, "back"
assert [sword.place_at(sc, f) for f in (0, 6, 7, 18)] == ["back", "back", "hand", "hand"] and sword.held(sc) == (7, 18)
sc["sword_from"] = "hand"
assert [sword.place_at(sc, f) for f in (0, 6, 7, 18)] == ["hand", "hand", "back", "back"] and sword.held(sc) == (0, 7)

assert check_sword.spans([0, .25, .5, 3]) == "0-0.5, 3"
print("SWORD TESTS passed")
