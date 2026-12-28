"""Puts the starter sword in the character's right hand, placed as SwordService places it in game.
Only for renders and checks, and only in memory: nothing here saves a file, so the sword never
reaches a .blend or an animation FBX. A make script asks for it with: sc["sword"] = True"""
import bpy, os
from mathutils import Matrix, Vector

NAME = "Sword_Preview"                       # must not end in _Geo: those are the character
# Copied from Studio (StarterCharacter and the SwordTemplate part). CFrame order: x, y, z, then rows.
HAND_C0 = (0, -0.149954513, 0,   1, 0, 0,   0, 0, 1,   0, -1, 0)    # RightHand.RightGripAttachment
SWORD_C1 = (0, -1.32, 0,         -0.171301, -0.259324, -0.950477,   # sword GripAttachment
            0.431771, 0.847398, -0.309017,   0.885568, -0.463323, -0.033191)   # Orientation 18, -92, 27
PIVOT = Vector((-0.01407, -1.32017, 0))      # the mesh's origin seen from the part's centre (PivotOffset)
SIZE = Vector((0.741, 3.999, 0.352))
# Roblox axes (x right, y up, z back) to this rig's (the character faces -Y, its right is -X)
BLADE_FROM = 0.7                             # studs above the mesh origin: past the grip and crossguard
TO_BLENDER = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))).to_4x4()


def cframe(c):
    return Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))


def bounds(obj):
    """Low and high corner of a mesh in the rest pose."""
    v = [obj.matrix_world @ x.co for x in obj.data.vertices]
    return (Vector(min(p[i] for p in v) for i in range(3)), Vector(max(p[i] for p in v) for i in range(3)))


def repo_sword():
    d = os.path.dirname(os.path.abspath(__file__))
    while not os.path.exists(os.path.join(d, "assets", "sword", "StarterSword.fbx")):
        if os.path.dirname(d) == d: raise SystemExit("assets/sword/StarterSword.fbx not found")
        d = os.path.dirname(d)
    return os.path.join(d, "assets", "sword")


def load():
    folder = repo_sword()
    before = set(bpy.data.objects)
    render = bpy.context.scene.render
    fps, fps_base = render.fps, render.fps_base   # the import would leave the scene at 24 fps
    bpy.ops.import_scene.fbx(filepath=os.path.join(folder, "StarterSword.fbx"), use_anim=False)
    render.fps, render.fps_base = fps, fps_base
    new = [o for o in bpy.data.objects if o not in before]
    assert len(new) == 1 and new[0].type == "MESH", f"expected one sword mesh, got {[o.name for o in new]}"
    obj = new[0]; obj.name = NAME
    bpy.context.view_layer.update()
    # The FBX has its texture paths blanked, so point the material at the palette again
    image = bpy.data.images.load(os.path.join(folder, "StarterSword_palette.png"), check_existing=True)
    for m in obj.data.materials:
        for n in m.node_tree.nodes:
            if n.type == "TEX_IMAGE": n.image, n.interpolation = image, "Closest"
    return obj


def attach():
    """Import the sword and make it follow RightHand. Returns the object."""
    arm = bpy.data.objects["Armature"]
    obj = load()
    low, high = bounds(obj)
    centre = (low + high) / 2
    back = TO_BLENDER.inverted()
    size = back @ (high - low)
    assert all(abs(abs(size[i]) - SIZE[i]) < .005 for i in range(3)), f"the sword's size changed: {size}"
    pivot = back @ (obj.matrix_world.translation - centre)
    assert (pivot - PIVOT).length < .005, f"the sword's origin is not where Studio has it: {pivot}"

    # sword.CFrame = hand.CFrame * C0 * C1:Inverse(), as the Motor6D does it
    hand = sum(bounds(bpy.data.objects["RightHand_Geo"]), Vector()) / 2
    place = (Matrix.Translation(hand) @ TO_BLENDER @ cframe(HAND_C0) @ cframe(SWORD_C1).inverted()
             @ back @ Matrix.Translation(-centre))
    rest = place @ obj.matrix_world
    obj["blade"] = [v.index for v in obj.data.vertices if (obj.matrix_world @ v.co).z > BLADE_FROM]

    c = obj.constraints.new("CHILD_OF")
    c.target, c.subtarget = arm, "RightHand"
    c.inverse_matrix = (arm.matrix_world @ arm.data.bones["RightHand"].matrix_local).inverted()
    obj.matrix_basis = rest
    bpy.context.view_layer.update()
    return obj
