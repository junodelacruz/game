"""Shared render setup: floor, lights and the two cameras. Never saved into the rig .blend by itself."""
import bpy, math
from mathutils import Vector

FLOOR_Z = -2.0035          # sole height in the rest pose
# Same values as game/src/shared/Config/Camera.luau
GAME_PITCH, GAME_FOV, GAME_DISTANCE = 45.0, 45.0, 45.0
FOCUS = Vector((0, 0, 0.35))

def _look(cam, target):
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()

def setup():
    sc = bpy.context.scene
    for o in bpy.data.objects:                      # helper geometry, not the character
        if o.name.endswith(("_Att", "_OuterCage")):
            o.hide_render = True
    coll = sc.collection
    me = bpy.data.meshes.new("RenderFloor")
    s = 40
    me.from_pydata([(-s,-s,FLOOR_Z),(s,-s,FLOOR_Z),(s,s,FLOOR_Z),(-s,s,FLOOR_Z)], [], [(0,1,2,3)])
    fl = bpy.data.objects.new("RenderFloor", me); coll.objects.link(fl)
    mat = bpy.data.materials.new("RenderFloor"); mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Roughness"].default_value = 1.0
    chk = nt.nodes.new("ShaderNodeTexChecker"); chk.inputs["Scale"].default_value = 1.0   # 1 stud squares
    chk.inputs["Color1"].default_value = (.20,.25,.20,1); chk.inputs["Color2"].default_value = (.25,.31,.25,1)
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    off = nt.nodes.new("ShaderNodeVectorMath"); off.inputs[1].default_value = (0, 0, 0.5)
    nt.links.new(geo.outputs["Position"], off.inputs[0]); nt.links.new(off.outputs[0], chk.inputs["Vector"])
    nt.links.new(chk.outputs["Color"], bsdf.inputs["Base Color"])
    me.materials.append(mat)
    for name, rot, e in (("Key",(45,0,-35),3.0),("Fill",(60,0,60),1.0)):
        l = bpy.data.lights.new("Render"+name, "SUN"); l.energy = e; l.angle = 0.05
        o = bpy.data.objects.new("Render"+name, l); o.rotation_euler = [math.radians(a) for a in rot]; coll.objects.link(o)
    w = bpy.data.worlds.new("RenderWorld"); sc.world = w; w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value = (.45,.5,.58,1); bg.inputs[1].default_value = .7
    sc.view_settings.view_transform = "Standard"

    def cam(name, loc, target):
        c = bpy.data.cameras.new(name); c.clip_end = 500
        o = bpy.data.objects.new(name, c); o.location = loc; coll.objects.link(o); _look(o, target); return o
    # The character faces -Y, so both cameras sit on -Y.
    front = cam("CamFront", Vector((0, -40, 0.55)), Vector((0, 0, 0.55)))
    front.data.type = "ORTHO"; front.data.ortho_scale = 6.4
    p = math.radians(GAME_PITCH)
    game = cam("CamGame", FOCUS + GAME_DISTANCE * Vector((0, -math.cos(p), math.sin(p))), FOCUS)
    game.data.sensor_fit = "VERTICAL"; game.data.angle_y = math.radians(GAME_FOV)
    for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", "CYCLES"):
        try: sc.render.engine = e; break
        except TypeError: pass
    sc.render.image_settings.file_format = "PNG"
    return front, game

def side_camera(right=False):
    """From the character's left, or its right so the body does not hide a held sword. Slightly raised to show the floor."""
    c = bpy.data.cameras.new("CamSide"); c.type = "ORTHO"; c.ortho_scale = 7.6; c.clip_end = 500
    o = bpy.data.objects.new("CamSide", c); bpy.context.scene.collection.objects.link(o)
    o.location = Vector((-40 if right else 40, 0, 6.5)); _look(o, Vector((0, 0, .55)))
    return o

def shot(cam, path, size=600, crop=None):
    """crop = fraction of the frame height kept around the centre (true game perspective, enlarged)."""
    r = bpy.context.scene.render
    bpy.context.scene.camera = cam
    r.resolution_percentage = 100
    if crop:
        r.resolution_x = r.resolution_y = round(size / crop)
        r.use_border = r.use_crop_to_border = True
        a, b = .5 - crop/2, .5 + crop/2
        r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = a, b, a, b
    else:
        r.use_border = False; r.resolution_x = r.resolution_y = size
    r.filepath = path
    bpy.ops.render.render(write_still=True)

def solid_skin(skin=(.62, .60, .57, 1)):
    """Roblox draws the skin colour behind transparent texture areas. Mimic that so the head is visible."""
    for m in {m for o in bpy.data.objects if o.name.endswith("_Geo") for m in o.data.materials if m}:
        nt = m.node_tree
        b = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if not b: continue
        for l in list(b.inputs["Alpha"].links): nt.links.remove(l)
        b.inputs["Alpha"].default_value = 1
        src = b.inputs["Base Color"].links[0].from_node if b.inputs["Base Color"].links else None
        if src and src.type == "TEX_IMAGE":
            mix = nt.nodes.new("ShaderNodeMixRGB"); mix.inputs[1].default_value = skin
            nt.links.new(src.outputs["Alpha"], mix.inputs[0]); nt.links.new(src.outputs["Color"], mix.inputs[2])
            nt.links.new(mix.outputs[0], b.inputs["Base Color"])
        else:
            b.inputs["Base Color"].default_value = skin
