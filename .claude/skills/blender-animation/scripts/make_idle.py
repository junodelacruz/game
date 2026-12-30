"""Build the idle loop. The values below are the approved idle (v3). Refuses to overwrite unless "--force" is given.
Run: blender --background --factory-startup rig_working.blend --python make_idle.py -- <folder>/idle_v4.blend [--force]

Every motion is a function of time that repeats exactly every 4 s, so the loop has no seam.
Feet are fixed targets; the legs are solved to reach them (two-bone IK) and then keyed as plain
rotations on every frame, so nothing depends on constraints at export.

Armature space: +X = character's left, +Y = up, +Z = forward. Rotations below are in degrees:
  pitch (X): + leans the top forward   yaw (Y): + turns to the character's left
  roll  (Z): + raises the left side
"""
import bpy, math, os, sys
from mathutils import Matrix, Quaternion, Vector

# ============================== TUNING VALUES ==============================
FPS, SECONDS = 30, 4

# --- Weight shift (hips) ---
HIP_SHIFT = 0.0        # studs the hips travel to each side
SHIFT_HOLD = 1.4        # 0.1 = constant sway, higher = settles longer on each leg
HIP_ROLL = 0.0          # weighted hip rides up, free hip drops
HIP_YAW = 0.0           # hips turn as the weight moves
HIP_DROP = 0.04        # how far hips sit below rest: sets the soft knee bend
HIP_DIP = 0.0          # extra drop while passing between the legs

# --- Stance (fixed foot targets, never move) ---
STANCE_WIDEN = 0.08     # studs each foot is moved outward
STANCE_STAGGER = 0.12   # left foot forward / right foot back by this much
TOE_OUT = 6.0

# --- Chest ---
CHEST_COUNTER_ROLL = 0.0   # chest tilts against the hips (above HIP_ROLL = shoulders tilt the other way)
CHEST_COUNTER_YAW = 3.0    # chest turns against the hips
CHEST_LEAN = 2.0           # constant slight forward lean: alert, not slouched
CHEST_LAG = 4              # frames behind the hips

# --- Breathing ---
BREATHS = 2             # whole breaths per loop (must be a whole number)
INHALE_PART = 0.45      # fraction of each breath spent inhaling
BREATH_PITCH = 6.0      # chest opens up and back
BREATH_LIFT = 0.04      # studs the chest rises
SHOULDER_LIFT = 0.05    # studs the shoulders rise on top of the chest
BREATH_ARM_FLARE = 3.0  # arms pushed outward by the ribs

# --- Arms ---
ARM_OUT = 9.0           # resting angle away from the body (keeps arms out of the torso)
ARM_FORWARD = 3.0       # resting swing forward
ELBOW_BEND = 14.0
ARM_LAG = 5             # frames the upper arm trails the CHEST
FOREARM_LAG = 9         # frames the forearm trails the chest
HAND_LAG = 12           # frames the hand trails the chest
ARM_DRAG = 0.0          # sideways trailing as the body moves
ARM_SWING = 1.5         # forward/back swing from the chest turning
FOREARM_SWING = 2.0
HAND_DRAG = 0.0

# --- Head ---
HEAD_LEVEL = 0.8        # 1 = head stays level while the chest moves, 0 = rides the chest
HEAD_LOOK = 9.0         # slow look from side to side
HEAD_LOOK_LAG = -8      # negative = eyes lead the weight shift
HEAD_CHIN = 0.0         # + = chin down
# ===========================================================================

N = FPS * SECONDS
ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = os.path.abspath(ARGS[0])
NAME = os.path.splitext(os.path.basename(OUT))[0]      # also the action's name
BONES = ["LowerTorso", "UpperTorso", "Head",
         "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
         "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"]


# ---- periodic curves (f = frame, may be fractional or negative) ----
def side(f):
    """+1 = weight fully on the left leg, -1 = on the right."""
    return math.tanh(SHIFT_HOLD * math.cos(2 * math.pi * f / N)) / math.tanh(SHIFT_HOLD)

def side_speed(f):
    """Sideways speed of the body, roughly -1..1."""
    return (side(f + 1) - side(f - 1)) / 2 * N / (2 * math.pi) / SHIFT_HOLD * math.tanh(SHIFT_HOLD)

def breath(f):
    """0 = empty, 1 = full."""
    p = (f * BREATHS / N) % 1.0
    p = p / INHALE_PART * .5 if p < INHALE_PART else .5 + (p - INHALE_PART) / (1 - INHALE_PART) * .5
    return .5 - .5 * math.cos(2 * math.pi * p)


def rot(pitch=0., yaw=0., roll=0.):
    r = math.radians
    return Matrix.Rotation(r(yaw), 4, "Y") @ Matrix.Rotation(r(roll), 4, "Z") @ Matrix.Rotation(r(pitch), 4, "X")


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

    # Hips
    s = side(f)
    local("LowerTorso", Matrix.Translation((HIP_SHIFT * s, -HIP_DROP - HIP_DIP * (1 - s * s), 0))
          @ rot(yaw=HIP_YAW * s, roll=HIP_ROLL * s))

    # Chest: late, against the hips, plus breathing
    c, b = side(f - CHEST_LAG), breath(f)
    chest_pitch = CHEST_LEAN - BREATH_PITCH * b
    local("UpperTorso", Matrix.Translation((0, BREATH_LIFT * b, 0))
          @ rot(chest_pitch, -CHEST_COUNTER_YAW * c, -CHEST_COUNTER_ROLL * c))

    # Head: mostly cancels the chest, then adds the look
    chest_world = (pose["UpperTorso"] @ rest["UpperTorso"].inverted()).to_quaternion()
    level = Quaternion().slerp(chest_world.inverted(), HEAD_LEVEL).to_matrix().to_4x4()
    local("Head", level @ rot(HEAD_CHIN, HEAD_LOOK * side(f - HEAD_LOOK_LAG)))

    # Arms: driven by the chest's own (already late) timing, later again down the arm
    ua, fa, ha = (CHEST_LAG + k for k in (ARM_LAG, FOREARM_LAG, HAND_LAG))
    flare = BREATH_ARM_FLARE * breath(f - ARM_LAG)
    for name, sgn in (("Left", 1), ("Right", -1)):
        # moving right turns the chest left: the left shoulder goes back, so that arm trails forward
        swing = -ARM_SWING * side_speed(f - ua) * sgn
        local(name + "UpperArm", Matrix.Translation((0, SHOULDER_LIFT * b, 0))
              @ rot(-ARM_FORWARD - swing, 0, sgn * (ARM_OUT + flare) - ARM_DRAG * side_speed(f - ua)))
        local(name + "LowerArm", rot(-ELBOW_BEND + FOREARM_SWING * side_speed(f - fa) * sgn))
        local(name + "Hand", rot(roll=-HAND_DRAG * side_speed(f - ha)))

    # Legs: reach the fixed feet
    for name, sgn in (("Left", 1), ("Right", -1)):
        U, L, F = name + "UpperLeg", name + "LowerLeg", name + "Foot"
        turn = rot(yaw=sgn * TOE_OUT)
        ankle = rest[F].translation + Vector((sgn * STANCE_WIDEN, 0, sgn * STANCE_STAGGER))
        l1 = (rest[L].translation - rest[U].translation).length
        l2 = (rest[F].translation - rest[L].translation).length
        hip = rest_on_parent(U).translation
        d = ankle - hip; dist = d.length
        assert dist < (l1 + l2) * .9999, f"{name} leg cannot reach its foot at frame {f}: raise HIP_DROP"
        d.normalize()
        fwd = turn.to_3x3() @ Vector((0, 0, 1))
        fwd = (fwd - d * fwd.dot(d)).normalized()                       # knee points along the toes
        a = math.acos((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist))
        knee = hip + d * (l1 * math.cos(a)) + fwd * (l1 * math.sin(a))

        def limb(head, tail):
            y = (head - tail).normalized()                              # bones point up at rest
            x = y.cross(fwd).normalized(); z = x.cross(y)
            m = Matrix((x, y, z)).transposed().to_4x4(); m.translation = head
            return m
        world(U, limb(hip, knee)); world(L, limb(knee, ankle))
        t = turn.copy(); t.translation = ankle
        world(F, t @ rest[F].to_3x3().to_4x4())
    return basis


def main():
    if os.path.exists(OUT) and "--force" not in ARGS:
        raise SystemExit(f"{OUT} exists: use the next version number instead of overwriting")
    sc = bpy.context.scene
    # The FBX's facial/cage actions stay in rig_working.blend; this file holds only the idle.
    for o in bpy.data.objects:
        if o.animation_data: o.animation_data_clear()
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix(); pb.rotation_mode = "QUATERNION"

    sc.render.fps, sc.render.fps_base = FPS, 1.0
    sc.frame_start, sc.frame_end = 0, N          # frame 120 repeats frame 0 so the clip is exactly 4 s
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
            if name in ("LowerTorso", "UpperTorso", "LeftUpperArm", "RightUpperArm"):
                pb.location = loc
                pb.keyframe_insert("location", frame=f, group=name)
    sc.frame_set(0)
    sc["loose_feet"] = True                                 # approved before feet had to stay fixed to the leg
    bpy.ops.wm.save_as_mainfile(filepath=OUT)


main()
