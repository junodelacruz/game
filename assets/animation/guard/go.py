"""Key a guard clip again in the open Blender, measure it and take review pictures."""
import bpy, importlib, math, sys
import controls as c, setup, stageview as sv, checks, poses


def keyposes(folder, of="poses", cams=("REV_side", "REV_quarter", "REV_game")):
    """Every named pose held on a frame of its own, 0, 1, 2..."""
    for m in (c, setup, sv, checks, poses): importlib.reload(m)
    keys = importlib.reload(importlib.import_module(of)).KEYS
    arm, sc = bpy.data.objects["Armature"], bpy.context.scene
    short = c.clip(arm, "Keyposes_" + of, list(enumerate(keys))); last = len(keys) - 1; sc.frame_start, sc.frame_end = 0, last
    sv.cameras(lambda f: 0, middle=(0, 0, .6))
    sv.shoot(range(last + 1), folder, cams)
    return dict(short=short, checks={k: v for k, v in checks.run(arm, 0, last).items() if not k.startswith(("turn", "slide"))})


def go(name, frames=(), folder=None, cams=("REV_side", "REV_quarter", "REV_game"), size=(420, 300)):
    for m in (c, setup, sv, checks, poses): importlib.reload(m)
    if "hits" in sys.modules: importlib.reload(sys.modules["hits"])
    clip = importlib.reload(importlib.import_module(name))
    arm, sc = bpy.data.objects["Armature"], bpy.context.scene
    short = c.clip(arm, name, clip.rows); sc.frame_start, sc.frame_end = 0, clip.END
    sv.cameras(lambda f: 0, middle=(0, 0, .6))
    out = dict(short=short, reach=c.reach(arm, 0, clip.END), checks=checks.run(arm, 0, clip.END), turns=turns(clip.END))
    if folder: sv.shoot(frames or range(clip.END + 1), folder, cams, size)
    return out


def turns(last, parts=("RightUpperArm", "RightLowerArm", "LeftUpperArm", "LeftLowerArm")):
    """How many degrees each part turns on its parent in every frame, to find a flip."""
    arm = bpy.data.objects["Armature"]; was, out = {}, {n: [] for n in parts}
    for f in range(last + 1):
        bpy.context.scene.frame_set(f)
        for n in parts:
            b = arm.pose.bones[n]; q = (b.parent.matrix.inverted() @ b.matrix).to_quaternion()
            if f: a = math.degrees(was[n].rotation_difference(q).angle); out[n].append(round(min(a, 360 - a)))
            was[n] = q
    return {n: " ".join(map(str, v)) for n, v in out.items()}


def previews(names, folder, size=(480, 360)):
    for n in names: go(n, folder=folder + "/" + n, size=size, cams=("REV_quarter", "REV_side", "REV_game"))
    return folder
