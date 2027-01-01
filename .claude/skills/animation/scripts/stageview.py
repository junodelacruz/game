"""Review pictures from the open Blender window's own renderer, into a folder outside the repo."""
import bpy, math, os
from mathutils import Vector

# The normal combat camera (Config/Camera combat), which the finisher leaves alone
RIGHT, FOCUS_HEIGHT, AWAY, PITCH, FOV = 1.75, 1.5, 12, math.radians(12), math.radians(70)


def cameras(travel, middle=(-.2, -5.4, .4)):
    """travel(f): how far the attacker's root has gone, which the game camera follows."""
    sc = bpy.context.scene; out = {}
    def cam(name):
        o = bpy.data.objects.get(name)
        if not o: o = bpy.data.objects.new(name, bpy.data.cameras.new(name)); sc.collection.objects.link(o)
        return o
    def look(o, at): o.rotation_euler = (Vector(at) - o.location).to_track_quat("-Z", "Y").to_euler()
    g = cam("REV_game"); g.data.sensor_fit = "VERTICAL"; g.data.angle_y = FOV; g.animation_data_clear()
    for f in range(0, 32):
        pivot = Vector((-RIGHT, -travel(f), FOCUS_HEIGHT)); g.location = pivot + Vector((0, AWAY * math.cos(PITCH), AWAY * math.sin(PITCH)))
        look(g, pivot); g.keyframe_insert("location", frame=f); g.keyframe_insert("rotation_euler", frame=f)
    for name, at in (("side", (-40, middle[1], 5)), ("quarter", (-28, middle[1] - 16, 14)), ("front", (16, middle[1] - 30, 9))):
        o = cam("REV_" + name); o.data.type = "ORTHO"; o.data.ortho_scale = 11.5; o.data.clip_end = 300; o.location = at; look(o, middle)
    return ["REV_game", "REV_side", "REV_quarter"]


def shoot(frames, folder, cams=("REV_side", "REV_quarter", "REV_game"), size=(420, 300)):
    sc = bpy.context.scene; r = sc.render; os.makedirs(folder, exist_ok=True); made = []
    keep = sc.frame_current; r.resolution_x, r.resolution_y = size; r.resolution_percentage = 100; r.use_border = False
    r.engine = "BLENDER_WORKBENCH"; s = sc.display.shading; s.light = "STUDIO"; s.color_type = "MATERIAL"; s.show_cavity = True; s.show_shadows = True
    s.background_type = "VIEWPORT"; s.background_color = (.42, .47, .55)
    lone = all(n[4:].startswith("d") for n in cams); hidden = {"Armature": lone, "Enemy": lone, "Death": not lone}
    for o in bpy.data.objects:                                          # the finisher and the other death are seen apart
        arm = o if o.type == "ARMATURE" else o.parent or (o.constraints[0].target if o.constraints else None)
        if arm and arm.name in hidden and (o.name.endswith("_Geo") or "_Geo." in o.name or "Sword" in o.name): o.hide_render = hidden[arm.name]
    for f in frames:
        sc.frame_set(f)
        for n in cams:
            sc.camera = bpy.data.objects[n]; r.filepath = os.path.join(folder, f"{n[4:]}_{f:03d}.png"); bpy.ops.render.render(write_still=True); made.append(r.filepath)
    sc.frame_set(keep); return made
