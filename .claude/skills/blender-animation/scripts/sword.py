"""Puts the starter sword in the character's right hand or on its back, placed as SwordService places it in game.
Only for renders and checks, and only in memory: nothing here saves a file, so the sword never
reaches a .blend or an animation FBX. A make script asks for it with: sc["sword"] = True"""
import bpy, os
from mathutils import Matrix, Quaternion, Vector

NAME = "Sword_Preview"                       # must not end in _Geo: those are the character
# Copied from Studio (StarterCharacter and the SwordTemplate part). CFrame order: x, y, z, then rows.
HAND_C0 = (0, -0.149954513, 0,   1, 0, 0,   0, 0, 1,   0, -1, 0)    # RightHand.RightGripAttachment
SWORD_C1 = (0, -1.32, 0,         -0.171301, -0.259324, -0.950477,   # sword GripAttachment
            0.431771, 0.847398, -0.309017,   0.885568, -0.463323, -0.033191)   # Orientation 18, -92, 27
BACK_C0 = (0, -0.199986, 0.5,    1, 0, 0,   0, 1, 0,   0, 0, 1)     # UpperTorso.BodyBackAttachment
SHEATH_C1 = (0, 0, -0.18,        -0.819152, 0.573576, 0,            # sword SheathAttachment
             -0.573576, -0.819152, 0,   0, 0, 1)                    # Orientation 0, 0, -145
# Where the sword can be: the part it follows, and that part's attachment and the sword's
PLACES = {"hand": ("RightHand", HAND_C0, SWORD_C1), "back": ("UpperTorso", BACK_C0, SHEATH_C1)}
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


def place_at(sc, frame):
    """"hand" or "back": where the sword is on a frame. A draw or sheathe clip has sc["sword_swap"], the frame
    it changes place, and sc["sword_from"], where it is before that. Anything else holds it throughout."""
    if "sword_swap" not in sc: return "hand"
    first = sc["sword_from"]
    return first if frame < sc["sword_swap"] else {"hand": "back", "back": "hand"}[first]


def held(sc):
    """First and last frame with the sword in the hand."""
    if "sword_swap" not in sc: return sc.frame_start, sc.frame_end
    return (sc["sword_swap"], sc.frame_end) if sc["sword_from"] == "back" else (sc.frame_start, sc["sword_swap"])


def attach(place="hand"):
    """Import the sword and make it follow the right hand, or the back when sheathed. Returns the object."""
    part, c0, c1 = PLACES[place]
    arm = bpy.data.objects["Armature"]
    obj = load()
    low, high = bounds(obj)
    centre = (low + high) / 2
    back = TO_BLENDER.inverted()
    size = back @ (high - low)
    assert all(abs(abs(size[i]) - SIZE[i]) < .005 for i in range(3)), f"the sword's size changed: {size}"
    pivot = back @ (obj.matrix_world.translation - centre)
    assert (pivot - PIVOT).length < .005, f"the sword's origin is not where Studio has it: {pivot}"

    # sword.CFrame = part.CFrame * C0 * C1:Inverse(), as the Motor6D does it
    middle = sum(bounds(bpy.data.objects[part + "_Geo"]), Vector()) / 2
    move = (Matrix.Translation(middle) @ TO_BLENDER @ cframe(c0) @ cframe(c1).inverted()
            @ back @ Matrix.Translation(-centre))
    rest = move @ obj.matrix_world
    obj["blade"] = [v.index for v in obj.data.vertices if (obj.matrix_world @ v.co).z > BLADE_FROM]

    c = obj.constraints.new("CHILD_OF")
    c.target, c.subtarget = arm, part
    c.inverse_matrix = (arm.matrix_world @ arm.data.bones[part].matrix_local).inverted()
    obj.matrix_basis = rest
    if place == "hand" and "sword_turn" in bpy.context.scene: turn_in_hand(obj, rest)
    bpy.context.view_layer.update()
    return obj


def grip_point():
    """Where the right fist holds the sword, in the rest pose. The sword turns about it."""
    return sum(bounds(bpy.data.objects["RightHand_Geo"]), Vector()) / 2 + TO_BLENDER.to_3x3() @ Vector(HAND_C0[:3])


def turn_in_hand(obj, rest):
    """An attack can turn the sword in the fist, through its own joint (SwordJoint), because the hand never rotates.
    sc["sword_turn"] has 4 numbers for each frame: the turn as a quaternion, seen with the hand at rest."""
    sc = bpy.context.scene; q = list(sc["sword_turn"]); grip = Matrix.Translation(grip_point())
    obj.rotation_mode = "QUATERNION"; last = None
    for i in range(len(q) // 4):
        m = grip @ Quaternion(q[4 * i:4 * i + 4]).to_matrix().to_4x4() @ grip.inverted() @ rest
        loc, turn, obj.scale = m.decompose()
        if last: turn.make_compatible(last)
        obj.location, obj.rotation_quaternion, last = loc, turn, turn
        for path in ("location", "rotation_quaternion"): obj.keyframe_insert(path, frame=sc.frame_start + i)
