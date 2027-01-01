"""Key a combo clip again in the open Blender, measure it and take review pictures."""
import bpy, importlib
import controls as c, setup, stageview as sv, checks, moves


def go(name, frames=(), folder=None, cams=("REV_side", "REV_quarter", "REV_game")):
    clip = importlib.import_module(name)
    steps = [importlib.import_module(n) for n in ("attack1", "attack2", "attack3", "attack4", "charge", "release", "dash")]
    for m in [c, setup, sv, checks, moves] + steps: importlib.reload(m)
    if clip not in steps: importlib.reload(clip)
    arm, sc = bpy.data.objects["Armature"], bpy.context.scene
    short = c.clip(arm, "Combo_" + name, clip.rows, getattr(clip, "BODY_FIRST", True)); sc.frame_start, sc.frame_end = 0, clip.END
    sv.cameras(getattr(clip, "root", None) or moves.travel(clip.STEP), middle=(0, -1.2, .4))
    out = dict(short=short, reach=c.reach(arm, 0, clip.END), checks=checks.run(arm, 0, clip.END))
    if folder: sv.shoot(frames, folder, cams)
    return out


def turns(last, parts=("RightUpperArm", "RightLowerArm", "LeftUpperArm", "LeftLowerArm")):
    """How many degrees each part turns on its parent in every frame, to find a flip."""
    import math
    arm = bpy.data.objects["Armature"]; was, out = {}, {n: [] for n in parts}
    for f in range(last + 1):
        bpy.context.scene.frame_set(f)
        for n in parts:
            b = arm.pose.bones[n]; q = (b.parent.matrix.inverted() @ b.matrix).to_quaternion()
            if f: a = math.degrees(was[n].rotation_difference(q).angle); out[n].append(round(min(a, 360 - a)))
            was[n] = q
    return {n: " ".join(map(str, v)) for n, v in out.items()}


def preview(names, folder, size=(600, 450)):
    """Every frame of each clip, as far as the next one takes over, with cameras that travel along. Returns the count."""
    import math, os, shutil
    from mathutils import Vector
    sc = bpy.context.scene; n = 0; os.makedirs(folder, exist_ok=True)
    for i, name in enumerate(names):
        go(name); clip = importlib.import_module(name); root = moves.travel(clip.STEP)
        last = clip.END + 1 if i == len(names) - 1 else clip.CHAIN
        for c_, y in (("REV_quarter", -17.2), ("REV_side", -1.2)):
            o = bpy.data.objects[c_]; o.animation_data_clear()
            for f in range(last): o.location.y = y - root(f); o.keyframe_insert("location", index=1, frame=f)
        for p in sv.shoot(range(last), os.path.join(folder, name), ("REV_game", "REV_quarter", "REV_side"), size):
            cam, f = os.path.basename(p)[:-4].split("_"); shutil.copyfile(p, os.path.join(folder, f"{cam}_{n + int(f):03d}.png"))
        n += last
    return n
