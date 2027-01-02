"""Key the locomotion clips in the open Blender, measure them and take review pictures."""
import bpy, importlib, math, os
import checks, clips, controls as c, poses, stageview as sv

ORDER = (c, sv, checks, poses, clips)
CAMS = ("REV_side", "REV_front", "REV_game")


def reload():
    for m in ORDER: importlib.reload(m)


def cameras():
    from mathutils import Vector
    sv.cameras(lambda f: 0, middle=(0, 0, .2))
    for name, at, scale in (("front", (-9, -30, 7), 8.5), ("side", (-40, 0, 3), 8.5), ("quarter", (-28, -16, 14), 8.5)):
        o = bpy.data.objects["REV_" + name]; o.data.ortho_scale = scale; o.location = at
        o.rotation_euler = (Vector((0, 0, .1)) - o.location).to_track_quat("-Z", "Y").to_euler()


def show_sword(on):
    for o in bpy.data.objects:
        if o.type == "MESH" and "Sword_Preview" in o.name:              # sv.shoot shows it again, so it is made tiny as well
            if "full_scale" not in o: o["full_scale"] = list(o.scale)
            o.scale = [s * (1 if on else .0001) for s in o["full_scale"]]; o.hide_set(not on)


def keyposes(name, folder, cams=CAMS, size=(300, 260)):
    """Every key pose of a clip held on a frame of its own, 0, 1, 2..."""
    reload(); keys = poses.ALL[name]; arm, sc = bpy.data.objects["Armature"], bpy.context.scene
    short = c.clip(arm, "KEY_" + name, [(i, keys[f]) for i, f in enumerate(sorted(keys))]); last = len(keys) - 1
    sc.frame_start, sc.frame_end = 0, last; cameras(); show_sword("sword" in next(iter(keys.values())))
    if folder: sv.shoot(range(last + 1), os.path.join(folder, name), cams, size)
    return dict(short=short, checks={k: v for k, v in checks.run(arm, 0, last).items() if not k.startswith(("turn", "slide"))})


def board(folder=None, cams=("REV_side", "REV_front"), size=(240, 220)):
    """Every key pose of every clip on one timeline, a frame each, with a marker where a clip starts."""
    reload(); arm, sc = bpy.data.objects["Armature"], bpy.context.scene; rows, starts, i = [], {}, 0
    for name, keys in poses.ALL.items():
        starts[name] = i
        for f in sorted(keys): rows.append((i, {"sword": poses.SWORD_OUT["sword"], **keys[f]})); i += 1
    show_sword(True); short = c.clip(arm, "KEY_POSES", rows); sc.frame_start, sc.frame_end = 0, i - 1; cameras(); sc.timeline_markers.clear()
    for name, at in starts.items(): sc.timeline_markers.new(name, frame=at)
    for name, at in starts.items() if folder else ():
        keys = poses.ALL[name]; show_sword("sword" in keys[0]); sv.shoot(range(at, at + len(keys)), folder, cams, size)
    show_sword(True); sc.frame_set(0); return dict(starts=starts, short=short, last=i - 1)


def go(name, folder=None, frames=None, cams=CAMS, size=(300, 260)):
    """Key a clip, measure it and take pictures."""
    reload(); k = clips.CLIPS[name]; arm, sc = bpy.data.objects["Armature"], bpy.context.scene
    show_sword(k.sword); short = c.clip(arm, name, k.rows); sc.frame_start, sc.frame_end = 0, k.END; cameras(); show_sword(True)
    found = {n: v for n, v in checks.run(arm, 0, k.END).items() if not (n.startswith("slide") and (k.ground or k.parts or hasattr(k, "root"))) and (k.sword or "sword" not in n)}
    show_sword(k.sword); out = dict(short=short, reach=c.reach(arm, 0, k.END), checks=found, turns=turns(k.END), slip=slip(k), seam=seam(k))
    if folder: sv.shoot(range(k.END + 1) if frames is None else frames, os.path.join(folder, name), cams, size)
    show_sword(True); return out


def turns(last, parts=("RightUpperArm", "RightLowerArm", "LeftUpperArm", "LeftLowerArm")):
    """The most degrees each part turns on its parent in one frame, and where, to find a flip."""
    arm = bpy.data.objects["Armature"]; was, out = {}, {n: (0, 0) for n in parts}
    for f in range(last + 1):
        bpy.context.scene.frame_set(f)
        for n in parts:
            b = arm.pose.bones[n]; q = (b.parent.matrix.inverted() @ b.matrix).to_quaternion()
            if f: a = math.degrees(was[n].rotation_difference(q).angle); out[n] = max(out[n], (round(min(a, 360 - a)), f))
            was[n] = q
    return out


def slip(k):
    """Studs a planted foot moves over the ground in a frame at the most, with the ground going by as in the game."""
    way, root = getattr(k, "turn", None), getattr(k, "root", None)
    if not k.ground and not way and not root: return None
    arm = bpy.data.objects["Armature"]; worst = {}; was = {}
    for f in range(k.END + 1):
        bpy.context.scene.frame_set(f)
        for s in ("Left", "Right"):
            b = arm.pose.bones[s + "Foot"]; m = b.matrix @ b.bone.matrix_local.inverted()
            p = m @ (b.bone.head_local + c.V((0, -.24, .5)))
            if s in was and p.y < c.FLOOR + .02 and was[s].y < c.FLOOR + .02:
                old = c.rot(0, -way) @ was[s] if way else was[s] + (c.V((0, 0, root(f - 1) - root(f))) if root else c.V((k.ground[0], 0, k.ground[1])))
                d = math.hypot(p.x - old.x, p.z - old.z)
                worst.setdefault(s, {})
                if d > .005: worst[s][f] = round(d, 2)
            was[s] = p
    return worst


def seam(k):
    """For a loop: how far the last frame is from the first, and how much the pace changes across the seam, in studs."""
    if not k.loop: return None
    arm = bpy.data.objects["Armature"]; names = [n for n in checks.PARTS]; at = {}
    for f in (0, 1, k.END - 1, k.END):
        bpy.context.scene.frame_set(f); at[f] = {n: arm.pose.bones[n].tail.copy() for n in names}
    gap = max((at[0][n] - at[k.END][n]).length for n in names)
    pace = max(((at[1][n] - at[0][n]) - (at[k.END][n] - at[k.END - 1][n])).length for n in names)
    return dict(gap=round(gap, 4), pace=round(pace, 3))


def everything(repeat=3, gap=10):
    """All clips one after the other on one timeline, loops repeated, to play with Space. Returns where each starts."""
    reload(); rows, starts, f = [], {}, 0
    for name, k in clips.CLIPS.items():
        starts[name] = f; times = repeat if k.loop and k.END < 60 else 1
        for i in range(times):
            last = k.END if i == times - 1 else k.END - 1
            rows += [(f + g, {"sword": poses.SWORD_OUT["sword"], **P} if g == 0 and not k.sword else P) for g, P in k.rows if 0 <= g <= last]
            f += k.END
        f += gap
    sc = bpy.context.scene; show_sword(True); c.clip(bpy.data.objects["Armature"], "ALL_CLIPS", rows); cameras()
    sc.frame_start, sc.frame_end = 0, f - gap; sc.timeline_markers.clear()
    for name, at in starts.items(): sc.timeline_markers.new(name, frame=at)
    sc.frame_set(0); return starts


def travel(names, folder, cams=("REV_side", "REV_quarter"), size=(560, 400), fps=60, gap=2.0):
    """A chain of (clip, first frame, last frame, cycles, rate) with the ground going by as in the game, for a video."""
    from mathutils import Vector
    arm, sc = bpy.data.objects["Armature"], bpy.context.scene; old = bpy.data.objects.get("REV_ground")
    if old: bpy.data.objects.remove(old)
    at = lambda x, z: arm.matrix_world @ Vector((x, c.FLOOR + .012, z)); verts, faces = [], []
    for i in range(-20, 21):
        n = len(verts); verts += [at(x, i * gap + z) for x, z in ((-7, -.07), (7, -.07), (7, .07), (-7, .07))]; faces.append((n, n + 1, n + 2, n + 3))
    mesh = bpy.data.meshes.new("REV_ground"); mesh.from_pydata(verts, [], faces); ground = bpy.data.objects.new("REV_ground", mesh); sc.collection.objects.link(ground)
    m = bpy.data.materials.new("REV_ground"); m.diffuse_color = (.9, .75, .3, 1); mesh.materials.append(m)
    ahead = (arm.matrix_world.to_3x3() @ Vector((0, 0, 1))).normalized(); gone = 0.0; i = 0; os.makedirs(folder, exist_ok=True)
    for name, first, last, cycles, rate in names:
        k = clips.CLIPS[name]; arm.animation_data.action = bpy.data.actions[name]; t = 0.0; total = (last - first) + (cycles - 1) * k.END
        root = getattr(k, "root", None) or ((lambda f, r=rate: f * 12.8 / 30) if k.ground else (lambda f: 0))
        while t < total:
            f = first + t; g = f % k.END if k.loop else f; sc.frame_set(int(g), subframe=g % 1)
            ground.location = -ahead * ((gone + root(f) - root(first)) % gap)
            for cam in cams:
                sc.camera = bpy.data.objects[cam]; r = sc.render; r.resolution_x, r.resolution_y = size
                r.filepath = os.path.join(folder, f"{cam[4:]}_{i:04d}.png"); bpy.ops.render.render(write_still=True)
            i += 1; t += 30 * rate / fps
        gone += root(first + total) - root(first)
    bpy.data.objects.remove(ground); return i
