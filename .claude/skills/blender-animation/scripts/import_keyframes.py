"""Put a Roblox KeyframeSequence, such as the video converter's, on the rig, so it can be cleaned up and checked.
Dump it in Studio with dump_keyframes.luau, save what it prints as a .json, then:
  blender --background --factory-startup ../assets/rig_working.blend --python-exit-code 1 --python import_keyframes.py -- clip.json clip.blend
Options: --yaw DEG turns the whole clip (the converter faces the character however the camera saw it).
--face turns the clip so its first frame faces forward.
--drift K keeps only that share (0 to 1) of the travel over the floor. --clear-arms swings an arm outward on the
frames where it is buried in the torso. --intent "0-150:reacts;150-245:falls" declares what it shows (check_style.py).
--hold F keeps the pose of frame F to the end, for a body that has landed but still jitters.
--steady A-B turns the body evenly from its facing at frame A to its facing at frame B, where the converter
mistook front for back.
--splice other.json C-D A-B takes the legs from frames C to D of another clip (holding D), over frames A to B of this one
(a kneel the converter lost here but caught there), eased in and out, with the body lowered onto them.
--smooth N averages each pose over N frames each side, against jitter. --ground moves the whole clip up or down
until the lowest point of the first frame stands on the floor. --floor lifts any frame that sinks through the floor,
as a converted fall does. --sword draws the sword. Hands are always kept still:
the hand has no joint. The clip plays once at 30 fps, and export_rbxmx.py exports it."""
import bpy, json, math, os, sys
from mathutils import Matrix, Quaternion, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import check_style, check_sword, style, sword
from rig import REST, RIG

FPS = 30


def sample(keys, t):
    """(position, quaternion) at time t from [(time, position, quaternion)], held past the ends."""
    if t <= keys[0][0]: return keys[0][1], keys[0][2]
    for (a, p, q), (b, r, s) in zip(keys, keys[1:]):
        if t <= b:
            u = (t - a) / (b - a)
            return p.lerp(r, u), q.slerp(s, u)
    return keys[-1][1], keys[-1][2]


def smooth(frames, width):
    """Average each (position, quaternion) with `width` neighbours on each side."""
    out = []
    for i, (_, q) in enumerate(frames):
        near = frames[max(0, i - width):i + width + 1]
        total = [0.0] * 4
        for _, r in near:
            sign = 1 if q.dot(r) >= 0 else -1
            total = [t + sign * c for t, c in zip(total, r)]
        out.append((sum((p for p, _ in near), Vector()) / len(near), Quaternion(total).normalized()))
    return out


def tracks(data, yaw=0.0, width=0):
    """{part: [(position, quaternion) on each frame]} from the dumped keyframes."""
    keys = {}
    rows = sorted(data["rows"])                                 # [time, hips x y z, then x y z w for each part]
    for row in rows:
        for i, part in enumerate(data["parts"]):
            x, y, z, w = row[4 + 4 * i:8 + 4 * i]
            where = Vector(row[1:4]) if part == "LowerTorso" else Vector()     # the other joints only turn
            keys.setdefault(part, []).append((row[0], where, Quaternion((w, x, y, z)).normalized()))
    end = round(rows[-1][0] * FPS)
    out = {p: [sample(v, f / FPS) for f in range(end + 1)] for p, v in keys.items()}
    for p in ("LeftHand", "RightHand"): out.pop(p, None)
    if width: out = {p: smooth(v, width) for p, v in out.items()}
    turn = Quaternion((0, 1, 0), math.radians(yaw))             # about the root's up axis
    root = out.get("HumanoidRootPart", [(Vector(), Quaternion())] * (end + 1))
    out["HumanoidRootPart"] = [(turn @ p, turn @ q) for p, q in root]
    return out, end


def heading(q):
    """Degrees a joint rotation has turned Roblox's forward (-Z) about the up axis."""
    v = q @ Vector((0, 0, -1))
    return math.degrees(math.atan2(-v.x, -v.z))


def drift(clip, share):
    """Keep only a share of the travel over the floor, measured from the first frame."""
    out = dict(clip)
    for part in ("HumanoidRootPart", "LowerTorso"):
        start = clip[part][0][0]
        out[part] = [(Vector((start.x + (p.x - start.x) * share, p.y, start.z + (p.z - start.z) * share)), q)
                     for p, q in clip[part]]
    return out


SINK = 0.2                       # studs --floor lets a part stay sunk; lifting it all out makes a landing bounce
BURIED = 0.4                     # share of a forearm or hand inside the torso that --clear-arms acts on
STEP, MOST = 5, 60               # degrees


def steady(clip, first, last):
    """Turn the whole body about the up axis, so its facing goes evenly from frame `first` to frame `last`."""
    facing = lambda f: heading(clip["HumanoidRootPart"][f][1] @ clip["LowerTorso"][f][1])
    short = lambda deg: (deg + 180) % 360 - 180
    start, change = facing(first), short(facing(last) - facing(first))
    root, hips = list(clip["HumanoidRootPart"]), clip["LowerTorso"]
    for f in range(first + 1, last):
        turn = Quaternion((0, 1, 0), math.radians(short(start + change * (f - first) / (last - first) - facing(f))))
        p, q = root[f]
        pivot = p + q @ hips[f][0]                              # turn about the hips, not the root
        root[f] = (pivot + turn @ (p - pivot), turn @ q)
    return {**clip, "HumanoidRootPart": root}


LEGS = [s + p for s in ("Left", "Right") for p in ("UpperLeg", "LowerLeg", "Foot")]
RAMP_IN, RAMP_OUT = 8, 14                                        # frames


def weight(f, first, last):
    """How much of the spliced clip shows on frame f: eases in from `first`, and out after `last`."""
    w = max(0.0, min(1.0, (f - first) / RAMP_IN, 1 - (f - last) / RAMP_OUT))
    return w * w * (3 - 2 * w)


def splice(arm, clip, other, source, first, last, end):
    """Give `clip` the legs of `other` from its frames `source` (from, to), over frames first..last, and stand it on them."""
    out = {p: list(v) for p, v in clip.items()}
    for f in range(first, min(end, last + RAMP_OUT) + 1):
        w = weight(f, first, last)
        for part in LEGS:
            if part not in other: continue
            p, q = out[part][f]
            r, s = other[part][min(source[0] + f - first, source[1], len(other[part]) - 1)]
            out[part][f] = (p.lerp(r, w), q.slerp(s, w))
        apply(arm, out, f); bpy.context.scene.frame_set(f); bpy.context.view_layer.update()
        p, q = out["HumanoidRootPart"][f]
        out["HumanoidRootPart"][f] = (p + Vector((0, (style.FLOOR - lowest(LEGS)) * w, 0)), q)
    return out


def ease(values, width=4):
    """A per-frame correction that is never less than what each frame needs, and comes and goes gradually."""
    spread = lambda pick, v: [pick(v[max(0, i - width):i + width + 1]) for i in range(len(v))]
    return spread(lambda near: sum(near) / len(near), spread(max, values))


def clear_arms(arm, clip, end):
    """Swing an upper arm outward, about the torso's forward axis, only as far as it takes to get out of the torso.
    The swing is spread over the neighbouring frames, so it never pops."""
    parts = [s + p for s in ("Left", "Right") for p in ("LowerArm", "Hand")]
    volumes = check_style.rest_volumes(arm, parts)

    def buried(side):
        torso = [check_style.Part(n) for n in check_style.TORSO]
        worst = 0
        for n in (side + "LowerArm", side + "Hand"):
            m = check_style.bone(arm, n)
            points = [m @ q for q in volumes[n]]
            worst = max(worst, sum(any(t.contains(p) for t in torso) for p in points) / len(points))
        return worst

    for side, out in (("Left", -1), ("Right", 1)):
        part = side + "UpperArm"
        if part not in clip: continue
        original = list(clip[part])
        swung = lambda f, deg: (original[f][0], Quaternion((0, 0, 1), math.radians(out * deg)) @ original[f][1])
        need = []
        for f in range(end + 1):
            best = 0
            for deg in range(0, MOST + 1, STEP):
                clip[part][f] = swung(f, deg)
                apply(arm, clip, f); bpy.context.scene.frame_set(f); bpy.context.view_layer.update()
                best = deg
                if buried(side) <= BURIED: break
            need.append(best)
        eased = ease(need)
        clip[part] = [swung(f, eased[f]) for f in range(end + 1)]
    for f in range(end + 1): apply(arm, clip, f)


def apply(arm, clip, frame):
    """Pose and key the rig as `clip` is at `frame`: the reverse of export_rbxmx.transforms."""
    torso = sum(sword.bounds(bpy.data.objects["UpperTorso_Geo"]), Vector()) / 2
    to_world = Matrix.Translation(torso) @ sword.TO_BLENDER @ Matrix.Translation(-REST["UpperTorso"])

    def joint(part):
        p, q = clip[part][frame] if part in clip else (Vector(), Quaternion())
        return Matrix.Translation(p) @ q.to_matrix().to_4x4()

    placed = {"HumanoidRootPart": joint("HumanoidRootPart")}
    poses = {}                                                  # armature-space matrix of each bone
    for part, (parent, c0, c1) in RIG.items():
        placed[part] = placed[parent] @ Matrix.Translation(c0) @ joint(part) @ Matrix.Translation(-Vector(c1))
        moved = to_world @ placed[part] @ Matrix.Translation(-REST[part]) @ to_world.inverted()
        bone = arm.data.bones[part]
        poses[part] = arm.matrix_world.inverted() @ moved @ arm.matrix_world @ bone.matrix_local
        above = bone.parent
        rest, now = bone.matrix_local, poses[part]
        if above:
            rest = above.matrix_local.inverted() @ rest
            held = poses.get(above.name, above.matrix_local)    # a bone outside RIG stays at rest
            now = held.inverted() @ now
        pb = arm.pose.bones[part]
        pb.rotation_mode = "QUATERNION"
        pb.matrix_basis = rest.inverted() @ now
        pb.keyframe_insert("location", frame=frame)
        pb.keyframe_insert("rotation_quaternion", frame=frame)


def lowest(names):
    return min(v.z for n in names for v in check_sword.verts(bpy.data.objects[n + "_Geo"])[0])


def main(args):
    src, out = args[0], os.path.abspath(args[1])
    if os.path.exists(out): raise SystemExit(f"{out} exists: not overwriting")
    yaw = float(args[args.index("--yaw") + 1]) if "--yaw" in args else 0.0
    width = int(args[args.index("--smooth") + 1]) if "--smooth" in args else 0
    with open(src, encoding="utf-8") as f: clip, end = tracks(json.load(f), yaw, width)
    if "--face" in args:
        turn = Quaternion((0, 1, 0), math.radians(-heading(clip["HumanoidRootPart"][0][1] @ clip["LowerTorso"][0][1])))
        clip["HumanoidRootPart"] = [(turn @ p, turn @ q) for p, q in clip["HumanoidRootPart"]]
    if "--hold" in args:
        last = int(args[args.index("--hold") + 1])
        clip = {p: v[:last + 1] + [v[last]] * (end - last) for p, v in clip.items()}
    if "--steady" in args:
        first, last = (int(x) for x in args[args.index("--steady") + 1].split("-"))
        clip = steady(clip, first, last)
    if "--drift" in args: clip = drift(clip, float(args[args.index("--drift") + 1]))
    sc = bpy.context.scene; arm = bpy.data.objects["Armature"]
    for o in bpy.data.objects:
        if o.animation_data: o.animation_data_clear()
    sc.render.fps, sc.frame_start, sc.frame_end = FPS, 0, end
    for f in range(end + 1): apply(arm, clip, f)
    if "--splice" in args:
        i = args.index("--splice")
        with open(args[i + 1], encoding="utf-8") as f: other, _ = tracks(json.load(f), 0.0, width)
        first, last = (int(x) for x in args[i + 3].split("-"))
        clip = splice(arm, clip, other, [int(x) for x in args[i + 2].split("-")], first, last, end)
        for f in range(end + 1): apply(arm, clip, f)
    if "--ground" in args:
        sc.frame_set(0); bpy.context.view_layer.update()
        lift = style.FLOOR - lowest(list(RIG))
        clip["HumanoidRootPart"] = [(p + Vector((0, lift, 0)), q) for p, q in clip["HumanoidRootPart"]]
        # the root has no bone, so lifting it means posing every part again
        for f in range(end + 1): apply(arm, clip, f)
    if "--clear-arms" in args: clear_arms(arm, clip, end)
    if "--floor" in args:
        lifts = []
        for f in range(end + 1):
            sc.frame_set(f); bpy.context.view_layer.update()
            lifts.append(max(0.0, style.FLOOR - SINK - lowest(list(RIG))))
        clip["HumanoidRootPart"] = [(p + Vector((0, lift, 0)), q) for (p, q), lift in zip(clip["HumanoidRootPart"], ease(lifts, 2))]
        for f in range(end + 1): apply(arm, clip, f)
    if "--sword" in args: sc["sword"] = True
    if "--intent" in args: sc["intent"] = args[args.index("--intent") + 1]
    bpy.ops.wm.save_as_mainfile(filepath=out)
    print("IMPORTED", out, end + 1, "frames")


if __name__ == "__main__":
    main(sys.argv[sys.argv.index("--") + 1:])
