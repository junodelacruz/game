"""Build the in-place run loop. The values below are the approved run (v7, restored in place of v9 for less forward lean, issue #70). Refuses to overwrite unless "--force" is given.
Run: blender --background --factory-startup rig_working.blend --python make_run.py -- <folder>/run_v10.blend [--force]

Timing: Roblox's Animate script plays the run at speed / 16 * 1.25, so at WalkSpeed 20 the clip runs 1.5625x faster
than authored. The feet are therefore built for 12.8 studs/s, which matches the ground at any WalkSpeed above that.
Left foot is planted on frames 0..CONTACT, the right foot half a cycle later. Frame N repeats frame 0.

Armature space: +X = character's left, +Y = up, +Z = forward. Rotations are in degrees:
  pitch (X): + leans the top forward, swings a hanging limb back, points toes down
  yaw   (Y): + turns to the character's left      roll (Z): + raises the left side
"""
import bpy, math, os, sys
from mathutils import Matrix, Quaternion, Vector

# ============================== TUNING VALUES ==============================
FPS = 30
CYCLE = 30              # frames for two steps (must be even). More = longer, floatier strides
CONTACT = 6             # frames each foot is planted
GROUND_SPEED = 12.8     # studs/s in the clip = 16 / 1.25, whatever WalkSpeed is

SNAP = 1.0              # 0.1 = even swing, higher = holds the wide split longer, then switches faster

# --- Body ---
HIP_DROP = 0.18         # average hip height below rest: more = softer knees
BOUNCE = 0.50           # total up/down travel, lowest mid-contact, highest in the air
HIP_SHIFT = 0.0         # side-to-side travel
HIP_ROLL = 0.0          # side-to-side tilt
HIP_LEAN = 16.0          # forward lean of the hips
HIP_TWIST = 3.0         # hips turn with the leading leg
CHEST_LEAN = 19.0        # forward lean added by the chest
CHEST_TWIST = 25.0       # chest turns against the hips
CHEST_NOD = 5.0         # chest dips forward on each landing
CHEST_LAG = 1.5         # frames behind the hips
HEAD_LEVEL = 0.85       # 1 = head stays level, 0 = rides the chest
HEAD_NOD = 1.5          # chin dips after each landing and lifts in the air
HEAD_TURN = 6.0         # head turns a little with the chest
HEAD_BOB = 0.01         # studs the head sinks into and rises off the neck
HEAD_LAG = 2.5          # frames the head trails the body: higher = looser, springier

# --- Feet and legs ---
FOOT_LAND = 0.94        # studs in front of the hips where the foot lands
STANCE_WIDEN = 0.03     # studs each foot is moved outward
LAND_TOE_UP = 20.0      # heel strikes first
PUSH_HEEL_UP = 65.0     # rolls off the toe
# Leg swing through the air: (part of the swing 0..1, studs forward of hips, ankle height, foot pitch)
SWING = [(0.125, -1.37, 0.94, 90.0),   # back leg kicks out
         (0.340, -1.53, 1.28, 102.0),  # held behind, still rising
         (0.520, -0.35, 0.92, 58.0),   # swings through under the body
         (0.705,  1.05, 0.88, -3.0),   # front leg out
         (0.868,  1.22, 0.76, -15.0)]  # reaches for the landing

# --- Arms ---
ARM_SWING = 70.0        # upper arm forward and back
ARM_FORWARD = 25.0       # moves the middle of the swing forward
ARM_OUT = 10.0          # angle away from the body (keeps arms out of the torso)
ARM_ROUND = 0.94        # 1 = the swing turns around instantly, lower = rounder turnarounds (constant speed in between)
ELBOW_BEND = 24.0
ELBOW_PUMP = 14.0      # extra bend in front, less behind
FOREARM_LAG = 2.0       # frames the forearm trails the upper arm
SHOULDER_BOB = 0.07     # shoulders lift late in the bounce
SHOULDER_OUT = 0.03     # studs the arms sit out from the torso sides, so they never graze it
# ===========================================================================

N = CYCLE; HALF = N / 2
ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(ARGS[0])
NAME = os.path.splitext(os.path.basename(OUT))[0]      # also the action's name
FOOT_HALF, ANKLE_H = 0.5, 0.2405      # half the foot's length, ankle height above the sole
STEP = GROUND_SPEED / FPS             # studs the ground moves per frame
wave = lambda f, period=N: math.cos(2 * math.pi * f / period)


def swing(f):
    """+1 = left leg held in front, -1 = held behind. Switches over at mid-contact."""
    return math.tanh(SNAP * wave(f - CONTACT / 2 + N / 4)) / math.tanh(SNAP)


def even_swing(f):
    """Same timing as swing(), but at one constant speed from end to end: no hold and no snap, only rounded turnarounds."""
    return math.asin(ARM_ROUND * wave(f - CONTACT / 2 + N / 4)) / math.asin(ARM_ROUND)


def rot(pitch=0., yaw=0., roll=0.):
    r = math.radians
    return Matrix.Rotation(r(yaw), 4, "Y") @ Matrix.Rotation(r(roll), 4, "Z") @ Matrix.Rotation(r(pitch), 4, "X")


def smooth(t):
    t = min(max(t, 0), 1); return t * t * (3 - 2 * t)


def planted(f):
    """Foot rolling heel -> flat -> toe on ground moving backwards. Returns (forward, ankle height, pitch)."""
    t = f / CONTACT
    pitch = -LAND_TOE_UP * (1 - smooth(t / .3)) if t < .3 else PUSH_HEEL_UP * max(0, (t - .45) / .55) ** 1.5
    flat = FOOT_LAND - STEP * f
    edge = -FOOT_HALF if pitch < 0 else FOOT_HALF           # the edge touching the ground
    a = math.radians(pitch); z, y = -edge, ANKLE_H          # ankle measured from that edge
    return (flat + edge + z * math.cos(a) + y * math.sin(a), y * math.cos(a) - z * math.sin(a), pitch)


def swinging(f):
    """Smooth curve from toe-off to landing that keeps the foot's speed at both ends."""
    e = .02; span = N - CONTACT
    a0, a1, b0, b1 = planted(CONTACT - e), planted(CONTACT), planted(0), planted(e)
    pts = [(CONTACT, a1)] + [(CONTACT + k[0] * span, k[1:]) for k in SWING] + [(N, b0)]
    tan = [[(q - p) / e for p, q in zip(a0, a1)]]
    for i in range(1, len(pts) - 1):
        tan.append([(q - p) / (pts[i + 1][0] - pts[i - 1][0]) for p, q in zip(pts[i - 1][1], pts[i + 1][1])])
    end = [(q - p) / e for p, q in zip(b0, b1)]
    end[1], end[2] = -.09, -2.0                              # arrives moving down, toes still lifting
    tan.append(end)
    i = next(i for i in range(len(pts) - 1) if f <= pts[i + 1][0])
    h = pts[i + 1][0] - pts[i][0]; t = (f - pts[i][0]) / h
    return tuple((2*t**3 - 3*t**2 + 1) * p + (t**3 - 2*t**2 + t) * h * m + (3*t**2 - 2*t**3) * q + (t**3 - t**2) * h * n
                 for p, q, m, n in zip(pts[i][1], pts[i + 1][1], tan[i], tan[i + 1]))


def foot(f):
    f %= N
    return planted(f) if f <= CONTACT else swinging(f)


arm = bpy.data.objects["Armature"]
rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
parent = {b.name: b.parent.name for b in arm.data.bones if b.parent}


def solve(f):
    """Return {bone: local pose matrix} for frame f."""
    basis, pose = {}, {"HumanoidRootNode": rest["HumanoidRootNode"].copy()}

    def rest_on_parent(name):
        p = parent[name]
        return pose[p] @ rest[p].inverted() @ rest[name]

    def local(name, m):
        basis[name] = m; pose[name] = rest_on_parent(name) @ m

    def world(name, m):
        local(name, rest_on_parent(name).inverted() @ m)

    # Hips. bounce: -1 at mid-contact, +1 in the air
    bounce = lambda g: -wave(g - CONTACT / 2, HALF)
    side = wave(f - CONTACT / 2)                             # +1 over the left foot
    local("LowerTorso", Matrix.Translation((HIP_SHIFT * side, -HIP_DROP + BOUNCE / 2 * bounce(f), 0))
          @ rot(HIP_LEAN, -HIP_TWIST * swing(f), HIP_ROLL * side))

    # Chest and head
    c = f - CHEST_LAG
    # Twist first, then lean: the chest turns around the leaned spine, so the head stays centred
    local("UpperTorso", rot(CHEST_LEAN - CHEST_NOD * bounce(c)) @ rot(yaw=CHEST_TWIST * swing(c) + HIP_TWIST * swing(f)))
    chest_world = (pose["UpperTorso"] @ rest["UpperTorso"].inverted()).to_quaternion()
    h = f - HEAD_LAG
    local("Head", Matrix.Translation((0, HEAD_BOB * bounce(h), 0))
          @ Quaternion().slerp(chest_world.inverted(), HEAD_LEVEL).to_matrix().to_4x4()
          @ rot(-HEAD_NOD * bounce(h), HEAD_TURN * swing(h)))

    for name, sgn, shift in (("Left", 1, 0), ("Right", -1, HALF)):
        g = f - shift
        # Arm: back when the same side's leg is forward
        local(name + "UpperArm", Matrix.Translation((sgn * SHOULDER_OUT, SHOULDER_BOB * bounce(f - 1.5), 0))
              @ rot(ARM_SWING * even_swing(g) - ARM_FORWARD) @ rot(roll=sgn * ARM_OUT))
        local(name + "LowerArm", rot(-ELBOW_BEND + ELBOW_PUMP * even_swing(g - FOREARM_LAG)))
        local(name + "Hand", rot())                                     # the hand has no joint: never rotate it

        # Leg: two-bone IK to the foot path
        U, L, F = name + "UpperLeg", name + "LowerLeg", name + "Foot"
        z, h, pitch = foot(g)
        ankle = Vector((rest[F].translation.x + sgn * STANCE_WIDEN, rest[F].translation.y - ANKLE_H + h, z))
        l1 = (rest[L].translation - rest[U].translation).length
        l2 = (rest[F].translation - rest[L].translation).length
        hip = rest_on_parent(U).translation
        d = ankle - hip; dist = d.length
        if g % N > CONTACT and dist > .95 * (l1 + l2):                  # in the air: ease off before the knee locks
            full = l1 + l2; dist = full * (.95 + .035 * (1 - math.exp(-(dist / full - .95) / .035)))
            ankle = hip + d.normalized() * dist
        assert dist < (l1 + l2) * .995, f"{name} leg overstretched at frame {f}: {dist:.3f} of {l1 + l2:.3f}"
        d.normalize()
        fwd = Vector((0, 0, 1)); up = Vector((0, 1, 0))
        fwd = (fwd - d * fwd.dot(d) + up * 1e-6).normalized()          # knee points forward
        a = math.acos((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist))
        knee = hip + d * (l1 * math.cos(a)) + fwd * (l1 * math.sin(a))

        def limb(head, tail):
            y = (head - tail).normalized()
            zz = Vector((1, 0, 0)).cross(y).normalized(); x = y.cross(zz)
            m = Matrix((x, y, zz)).transposed().to_4x4(); m.translation = head
            return m
        world(U, limb(hip, knee)); world(L, limb(knee, ankle))
        t = rot(pitch); t.translation = ankle
        world(F, t @ rest[F].to_3x3().to_4x4())
    return basis


def main():
    if os.path.exists(OUT) and "--force" not in ARGS:
        raise SystemExit(f"{OUT} exists: use the next version number instead of overwriting")
    sc = bpy.context.scene
    for o in bpy.data.objects:
        if o.animation_data: o.animation_data_clear()
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix(); pb.rotation_mode = "QUATERNION"
    sc.render.fps, sc.render.fps_base = FPS, 1.0
    sc.frame_start, sc.frame_end = 0, N
    arm.animation_data_create().action = bpy.data.actions.new(NAME)
    prev = {}
    for f in range(N + 1):
        for name, m in solve(f % N).items():
            pb = arm.pose.bones[name]
            loc, q, _ = m.decompose()
            if name in prev: q.make_compatible(prev[name])
            prev[name] = q.copy()
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=f, group=name)
            if name in ("LowerTorso", "Head", "LeftUpperArm", "RightUpperArm"):
                pb.location = loc
                pb.keyframe_insert("location", frame=f, group=name)
    # Straight lines between keys, so the last and first frames get no special easing at the seam
    act = arm.animation_data.action
    for c in (c for l in act.layers for s in l.strips for b in s.channelbags for c in b.fcurves):
        for k in c.keyframe_points: k.interpolation = "LINEAR"
    sc["run_cycle"], sc["run_contact"], sc["run_ground_speed"] = CYCLE, CONTACT, GROUND_SPEED
    sc.frame_set(0)
    sc["loose_feet"] = True                                 # approved before feet had to stay fixed to the leg
    bpy.ops.wm.save_as_mainfile(filepath=OUT)


main()
