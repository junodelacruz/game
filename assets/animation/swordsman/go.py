"""Key the Swordsman's attacks in the open Blender, measure them and take review pictures."""
import bpy, importlib, math
import attack1, attack2, attack4, checks, clips, controls as c, moves, poses, stageview as sv

ORDER = (c, sv, checks, moves, poses, clips)


def aim(root, last):
    """The review cameras, and one where the player stands, all going along with the root."""
    from mathutils import Vector
    sv.cameras(root, middle=(0, 0, .6))
    for name, at, scale in (("front", (-5, -30, 6), 10), ("side", (-40, 0, 5), 10), ("quarter", (-28, -16, 14), 10)):
        o = bpy.data.objects["REV_" + name]; o.animation_data_clear(); o.data.ortho_scale = scale
        o.location = at; o.rotation_euler = (Vector((0, 0, .9)) - o.location).to_track_quat("-Z", "Y").to_euler()
        for f in range(last + 1): o.location.y = at[1] - root(f); o.keyframe_insert("location", index=1, frame=f)


def go(name, folder=None, frames=None, cams=("REV_front", "REV_side", "REV_quarter"), size=(420, 300)):
    for m in ORDER: importlib.reload(m)
    clip = clips.CLIPS[name]; arm, sc = bpy.data.objects["Armature"], bpy.context.scene
    short = c.clip(arm, name, clip.rows); sc.frame_start, sc.frame_end = 0, clip.END; aim(clip.root, clip.END)
    out = dict(short=short, reach=c.reach(arm, 0, clip.END), checks=checks.run(arm, 0, clip.END), turns=turns(clip.END))
    if folder: sv.shoot(range(clip.END + 1) if frames is None else frames, folder + "/" + name, cams, size)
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


def everything(gap=12):
    """All seven, one after the other on one timeline, to play with Space. Returns where each starts."""
    for m in ORDER: importlib.reload(m)
    rows, steps, starts, f = [], [], {}, 0
    for i, (name, clip) in enumerate(clips.CLIPS.items()):
        starts[name] = f; rows += [(f + g, moves.shift(P, i * clips.TRAVEL)) for g, P in clip.rows]; steps.append((f, clip.root)); f += clip.END + gap
    root = lambda g: sum(r(max(0, g - at)) for at, r in steps)
    c.clip(bpy.data.objects["Armature"], "swordsman_all", rows); sc = bpy.context.scene; sc.frame_start, sc.frame_end = 0, f - gap
    aim(root, f - gap); sc.timeline_markers.clear()
    for name, at in starts.items(): sc.timeline_markers.new(name, frame=at)
    return starts
