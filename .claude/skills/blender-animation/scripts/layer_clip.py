"""Show a clip that moves only some bones as the game plays it: over one body animation fading into another.
Bakes a full-body .blend, so the normal checks and renders work on it. For looking and checking, never for export.
Run: blender --background --factory-startup draw_v1.blend --python layer_clip.py -- <out>.blend <from>.blend <to>.blend [stride 0..1] [rate]
stride = where in its loop the first body animation is when the clip starts; both bodies keep the same point of their loops.
rate = how much faster than authored the bodies play (runs: 1.5625)."""
import bpy, os, sys
from mathutils import Matrix
LEAD, TAIL = 6, 10                  # frames of plain body before and after the clip
BODY_FADE = 12                      # frames for one body to become the other: 0.4 s
FADE_IN, FADE_OUT = 3, 4            # frames for the clip itself to take over and let go

args = sys.argv[sys.argv.index("--") + 1:]
OUT, FROM, TO = (os.path.abspath(a) for a in args[:3])
STRIDE, RATE = float(args[3]) if len(args) > 3 else 0.0, float(args[4]) if len(args) > 4 else 1.0
if os.path.exists(OUT): os.remove(OUT)       # always rebuilt from its sources
sc = bpy.context.scene; arm = bpy.data.objects["Armature"]
clip = arm.animation_data.action; bones = list(sc["clip_bones"]); length = sc.frame_end


def load(path):
    name = os.path.splitext(os.path.basename(path))[0]
    with bpy.data.libraries.load(path) as (_, d): d.actions = [name]
    return d.actions[0]


def sample(action, frame):
    arm.animation_data.action = action
    if action.slots: arm.animation_data.action_slot = action.slots[0]
    sc.frame_set(int(frame), subframe=frame - int(frame)); bpy.context.view_layer.update()
    return {p.name: (p.location.copy(), p.rotation_quaternion.copy()) for p in arm.pose.bones}


def mix(a, b, w):
    return a[0].lerp(b[0], w), a[1].slerp(b[1], w)


ramp = lambda x: max(0.0, min(1.0, x))
bodies = [load(p) for p in (FROM, TO)]; poses = []
for f in range(-LEAD, length + TAIL + 1):
    a, b = (sample(x, (STRIDE + f * RATE / bodies[0].frame_range[1]) % 1 * x.frame_range[1]) for x in bodies)
    pose = {n: mix(a[n], b[n], ramp(f / BODY_FADE)) for n in a}
    w = min(ramp(f / FADE_IN), ramp((length - f) / FADE_OUT))
    if w > 0:
        c = sample(clip, f)
        for n in bones: pose[n] = mix(pose[n], c[n], w)
    poses.append(pose)

action = bpy.data.actions.new(os.path.splitext(os.path.basename(OUT))[0]); arm.animation_data.action = action
last = {}
for i, pose in enumerate(poses):
    for p in arm.pose.bones:
        loc, q = pose[p.name]
        if p.name in last: q.make_compatible(last[p.name])
        last[p.name] = q
        p.location, p.rotation_quaternion = loc, q
        p.keyframe_insert("location", frame=i); p.keyframe_insert("rotation_quaternion", frame=i)
sc.frame_start, sc.frame_end = 0, len(poses) - 1
if "sword_swap" in sc: sc["sword_swap"] += LEAD
sc["layered_run"] = RATE != 1            # only runs play faster than authored; check_style.py accepts more over them
sc.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=OUT)
