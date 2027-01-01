"""Live controls for a working copy of rig_working.blend open in Blender.
Run through the Blender MCP, one pose at a time; nothing here starts or saves Blender.

Space of every pose value: x to the character's left, y up from the floor, z forward, in studs, where the clip starts.
The character really travels in the scene; the export takes the root's own travel back out.
Hands, feet and the sword are bones that can be dragged: CTRL_HandR/L, CTRL_FootR/L, CTRL_Sword, POLE_*.
Hips, chest and head are keyed on the rig's own bones, as pitch, yaw, roll in degrees."""
import bpy, math
from mathutils import Matrix, Vector, Quaternion

V = Vector
FLOOR = -2.0035
SIDES = {"R": "Right", "L": "Left"}
HAND = {"R": V((-1.515, -.004, 0)), "L": V((1.515, -.004, 0))}      # where a fist holds, at rest
ARM = 1.99
ORDER = "XZY"                                                       # pitch, then roll, then yaw


def rot(pitch=0., yaw=0., roll=0.):
    r = math.radians
    return Matrix.Rotation(r(yaw), 4, "Y") @ Matrix.Rotation(r(roll), 4, "Z") @ Matrix.Rotation(r(pitch), 4, "X")


def frame(y, z):
    """Rotation with this y axis, and z as near as it can be."""
    y = V(y).normalized(); z = V(z); z = (z - y * z.dot(y)).normalized(); x = y.cross(z)
    return Matrix((x, y, z)).transposed()


def build(arm, hands="root"):
    """Add the controls. hands: "root" keeps the hand targets in the world, "chest" lets them ride the chest."""
    bpy.context.view_layer.objects.active = arm
    for o in bpy.context.selected_objects: o.select_set(False)
    arm.select_set(True); bpy.ops.object.mode_set(mode="EDIT")
    eb = arm.data.edit_bones
    def bone(name, head, tail, parent=None, z=(0, 0, 1)):
        b = eb.new(name); b.head, b.tail = head, tail; b.use_deform = False; b.align_roll(V(z))
        if parent: b.parent = eb[parent]
        return b
    up = V((0, .4, 0))
    for k, s in SIDES.items():
        ride = "UpperTorso" if hands == "chest" else None
        sh, el = eb[s + "UpperArm"].head.copy(), eb[s + "LowerArm"].head.copy()
        hip, kn, an = (eb[s + p].head.copy() for p in ("UpperLeg", "LowerLeg", "Foot"))
        bone("MCH_Arm" + k, sh, el, "UpperTorso"); bone("MCH_Fore" + k, el, HAND[k], "MCH_Arm" + k)
        kn = kn + V((0, 0, .03))                                    # a hair of bend, so the knee knows its way
        bone("MCH_Leg" + k, hip, kn, "LowerTorso"); bone("MCH_Shin" + k, kn, an, "MCH_Leg" + k)
        bone("MCH_ArmRoll" + k, sh, el, "MCH_Arm" + k); bone("MCH_ForeRoll" + k, el, HAND[k], "MCH_Fore" + k)
        for part, mch in (("UpperArm", "MCH_ArmRoll"), ("LowerArm", "MCH_ForeRoll"), ("UpperLeg", "MCH_Leg"), ("LowerLeg", "MCH_Shin")):
            e = eb[s + part]; bone("TGT_" + s + part, e.head, e.tail, mch + k)
        bone("CTRL_Hand" + k, HAND[k], HAND[k] + up, ride); bone("CTRL_Foot" + k, an, an + up)
        bone("POLE_Elbow" + k, el + V((0, 0, -2)), el + V((0, .3, -2)), ride); bone("POLE_Knee" + k, kn + V((0, 0, 3)), kn + V((0, .3, 3)))
    bone("MCH_Grip", HAND["R"], HAND["R"] + up, "RightHand"); bone("CTRL_Sword", HAND["R"], HAND["R"] + up)
    bpy.ops.object.mode_set(mode="POSE")
    pb = arm.pose.bones
    for k, s in SIDES.items():
        for part in ("UpperArm", "LowerArm", "UpperLeg", "LowerLeg"):
            c = pb[s + part].constraints.new("COPY_TRANSFORMS"); c.target, c.subtarget = arm, "TGT_" + s + part
        c = pb[s + "Foot"].constraints.new("COPY_ROTATION"); c.target, c.subtarget = arm, "CTRL_Foot" + k
        for end, target, pole in (("MCH_Fore" + k, "CTRL_Hand" + k, "POLE_Elbow" + k), ("MCH_Shin" + k, "CTRL_Foot" + k, "POLE_Knee" + k)):
            c = pb[end].constraints.new("IK"); c.target, c.subtarget = arm, target; c.pole_target, c.pole_subtarget = arm, pole
            c.chain_count = 2; c.iterations = 200; c.use_stretch = False
            if "Shin" in end: pb[end].lock_ik_y = pb[end].lock_ik_z = True     # a knee is a hinge
        hinge(arm, k)
    c = pb["CTRL_Sword"].constraints.new("COPY_LOCATION"); c.target, c.subtarget = arm, "MCH_Grip"
    aim_poles(arm)
    for n in ["LowerTorso", "UpperTorso", "Head"] + ["CTRL_Foot" + k for k in SIDES]: pb[n].rotation_mode = ORDER
    bpy.context.view_layer.update()


def hinge(arm, k):
    """The shoulder pivot is beside the arm, not above it, so an elbow bending like a hinge needs both halves of the arm
    rolled a little against the flat triangle the IK solves. How much depends only on the bend at the elbow."""
    pb = arm.pose.bones; u = (pb["MCH_Fore" + k].bone.head_local - pb["MCH_Arm" + k].bone.head_local).normalized()
    si, co, sign = abs(u.x), abs(u.y), 1 if k == "L" else -1
    phi = "(bend)"; cb = f"min(1,cos{phi}/{co:.6f})"
    for name, angle in (("MCH_ArmRoll", f"{sign}*atan2(sqrt(max(0,1-pow({cb},2))),{si:.6f}*{cb})"),
                        ("MCH_ForeRoll", f"atan2({co:.6f}*sin(arm),{si:.6f}*sin{phi}+{co:.6f}*cos(arm)*cos{phi})")):
        b = pb[name + k]; b.rotation_mode = "XYZ"; d = b.driver_add("rotation_euler", 1).driver
        v = d.variables.new(); v.name = "bend"; v.type = "ROTATION_DIFF"
        for t, n in zip(v.targets, ("MCH_Arm", "MCH_Fore")): t.id, t.bone_target = arm, n + k
        if "Fore" in name:
            v = d.variables.new(); v.name = "arm"; v.targets[0].id = arm
            v.targets[0].data_path = f'pose.bones["MCH_ArmRoll{k}"].rotation_euler[1]'
        d.expression = angle


def aim_poles(arm):
    """Find the pole angle at which each elbow and knee points at its pole."""
    pb = arm.pose.bones
    for k in SIDES:
        for end, hand, lift in (("MCH_Fore", "CTRL_Hand", V((0, .5, .7))), ("MCH_Shin", "CTRL_Foot", V((0, .5, .1)))):
            b = pb[end + k]; ik = b.constraints[0]; t = pb[hand + k]; keep = t.location.copy(); t.location = lift
            pole = pb[ik.pole_subtarget]; best = None
            for d in range(-180, 180, 5):
                ik.pole_angle = math.radians(d); bpy.context.view_layer.update()
                a, e, joint = b.parent.matrix.translation, b.tail, b.matrix.translation
                n = (e - a).normalized(); side = lambda p: (p - a - n * (p - a).dot(n)).normalized()
                off = side(joint).angle(side(pole.matrix.translation)) + 10 * (b.tail - t.matrix.translation).length
                if best is None or off < best[0]: best = (off, d)
            ik.pole_angle = math.radians(best[1]); t.location = keep
            print("POLE", end + k, best)
    bpy.context.view_layer.update()


def key(arm, f, **P):
    """Pose and key only the named parts on frame f. hips (x, y, z, pitch, yaw, roll); chest, head (pitch, yaw, roll);
    R, L a fist's place; eR, eL the way its elbow points, seen from the chest; fR, fL (x, z, lift, heel, yaw);
    kR, kL the way a knee points; sword (blade, edge)."""
    sc = bpy.context.scene; sc.frame_set(f); pb = arm.pose.bones
    def put(n, loc=None, turn=None):
        b = pb[n]
        if loc is not None: b.location = loc; b.keyframe_insert("location", frame=f, group=n)
        if turn is not None: b.rotation_euler = turn; b.keyframe_insert("rotation_euler", frame=f, group=n)
    def place(n, p):                                                # a point in the character's space, onto any control
        b = pb[n]; rest = b.bone.matrix_local
        if b.parent: base = b.parent.matrix @ b.parent.bone.matrix_local.inverted() @ rest
        else: base = rest
        put(n, base.inverted() @ p)
    rad = lambda t: tuple(math.radians(x) for x in t)
    if "hips" in P: x, y, z, *t = P["hips"]; put("LowerTorso", (x, y, z), rad(t))
    for n, b in (("chest", "UpperTorso"), ("head", "Head")):
        if n in P: put(b, None, rad(P[n]))
    bpy.context.view_layer.update()
    for k, s in SIDES.items():
        if "f" + k in P:
            x, z, lift, heel, yaw = P["f" + k]; t = rot(heel, yaw)
            toe = V((x, FLOOR + lift, z)) + rot(0, yaw) @ V((0, 0, .5))
            put("CTRL_Foot" + k, toe + t @ V((0, .2405, -.5)) - pb["CTRL_Foot" + k].bone.head_local, rad((heel, yaw, 0)))
            knee = P.get("k" + k) or rot(0, yaw) @ V((0, 0, 1))
            hip = pb["MCH_Leg" + k].head; ankle = pb["CTRL_Foot" + k].head
            bpy.context.view_layer.update(); ankle = pb["CTRL_Foot" + k].matrix.translation
            place("POLE_Knee" + k, (hip + ankle) / 2 + V(knee).normalized() * 3)
        if k in P or "c" + k in P:                                 # cR, cL: the place as if the chest stood at rest
            chest = pb["UpperTorso"].matrix @ pb["UpperTorso"].bone.matrix_local.inverted()
            p = V(P[k] if k in P else P["c" + k]) + V((0, FLOOR, 0)); p = p if k in P else chest @ p
            joint = pb["MCH_Arm" + k].head; far = p - joint
            if far.length > ARM: p = joint + far.normalized() * ARM    # never further than the arm is long
            place("CTRL_Hand" + k, p)
            away = P.get("e" + k) or ((-.7 if k == "R" else .7), -.6, -.5)
            place("POLE_Elbow" + k, (pb["MCH_Arm" + k].head + p) / 2 + chest.to_3x3() @ V(away).normalized() * 2.5)
    if "sword" in P:
        q = (frame(*P["sword"]) @ Matrix([arm["sword_rest"][i:i + 3] for i in (0, 3, 6)]).inverted()).to_quaternion()
        b = pb["CTRL_Sword"]; b.rotation_mode = "QUATERNION"
        if q.dot(b.rotation_quaternion) < 0: q.negate()
        b.rotation_quaternion = q; b.keyframe_insert("rotation_quaternion", frame=f, group="CTRL_Sword")
    bpy.context.view_layer.update()
    return misses(arm)


def misses(arm):
    """How far each fist and foot is from its control, in studs: a reach that is too long."""
    pb = arm.pose.bones; out = {}
    for k in SIDES:
        for end, c in (("MCH_Fore", "CTRL_Hand"), ("MCH_Shin", "CTRL_Foot")):
            d = (pb[end + k].tail - pb[c + k].matrix.translation).length
            if d > .03: out[c + k] = round(d, 2)
    return out


def smooth(arm):
    """Smooth curves without overshoot between the keys."""
    for fc in curves(arm):
        for p in fc.keyframe_points: p.interpolation = "BEZIER"; p.handle_left_type = p.handle_right_type = "AUTO_CLAMPED"
        fc.update()


def clip(arm, name, rows, body_first=True):
    """A whole clip from rows of (frame, {parts}); a later row wins. The body is keyed before the limbs: elbows, and hands
    placed on the chest (cR, cL), need to know where the chest will really be on their frame. body_first=False is how
    the finisher, the deaths and combo attack 1 were keyed and approved."""
    old = bpy.data.actions.get(name)
    for p in ("location", "rotation_euler", "rotation_quaternion"):
        for b in arm.pose.bones:
            if b.name.startswith(("CTRL", "POLE")) or b.name in ("LowerTorso", "UpperTorso", "Head"): b.matrix_basis.identity()
    drivers = bool(arm.animation_data and arm.animation_data.drivers)
    assert drivers, "the elbows' drivers are gone"
    arm.animation_data.action = None
    if old: bpy.data.actions.remove(old)
    arm.animation_data.action = bpy.data.actions.new(name); arm.animation_data.action.use_fake_user = True
    short = {}; rows = sorted(rows, key=lambda r: r[0])
    if body_first:
        for f, P in rows: key(arm, f, **{n: P[n] for n in ("hips", "chest", "head") if n in P})
        smooth(arm); rows = [(f, {n: v for n, v in P.items() if n not in ("hips", "chest", "head")}) for f, P in rows]
    for f, P in rows:
        m = key(arm, f, **P)
        if m: short[f] = m
    smooth(arm); return short


def curves(arm):
    a, out = arm.animation_data.action, []
    for layer in a.layers:
        for strip in layer.strips:
            for bag in strip.channelbags: out += list(bag.fcurves)
    return out


def reach(arm, first, last):
    """{control: (worst miss, its frame, how many frames)} over a stretch, in-betweens too."""
    out = {}
    for f in range(first, last + 1):
        bpy.context.scene.frame_set(f); 
        for n, d in misses(arm).items():
            worst, at, count = out.get(n, (0, 0, 0)); out[n] = (max(d, worst), f if d > worst else at, count + 1)
    return out


def drag_sword(arm, last, clear=.03):
    """Where the blade would go through the floor, tilt it up in the fist until its tip drags along it instead."""
    sc = bpy.context.scene; pb = arm.pose.bones; b = pb["CTRL_Sword"]; inv = b.bone.matrix_local.inverted()
    o = next(o for o in bpy.data.objects if o.type == "MESH" and "Sword_Preview" in o.name and o.constraints and o.constraints[0].target == arm)
    turns = []
    for f in range(last + 1):
        sc.frame_set(f); M = arm.matrix_world.inverted() @ o.evaluated_get(bpy.context.evaluated_depsgraph_get()).matrix_world
        fist = pb["MCH_Grip"].matrix.translation; pts = [M @ o.data.vertices[i].co - fist for i in o["blade"]]
        q = b.rotation_quaternion.copy(); tip = max(pts, key=lambda p: p.length); flat = V((tip.x, 0, tip.z))
        axis = flat.cross(V((0, 1, 0))).normalized(); tilt = 0
        while tilt < 120 and min((Quaternion(axis, math.radians(tilt)) @ p).y for p in pts) + fist.y < FLOOR + clear: tilt += 1
        turns.append((Quaternion(axis, math.radians(tilt)) @ q, tilt))
    low = [f for f, (_, t) in enumerate(turns) if t]
    for f in sorted({g for f in low for g in (f - 1, f, f + 1) if 0 <= g <= last}):
        q = turns[f][0]; b.rotation_quaternion = q; b.keyframe_insert("rotation_quaternion", frame=f, group="CTRL_Sword")
    for fc in curves(arm):
        if "CTRL_Sword" in fc.data_path:
            for p in fc.keyframe_points: p.interpolation = "BEZIER"; p.handle_left_type = p.handle_right_type = "AUTO_CLAMPED"
            fc.update()
    return len(low)
