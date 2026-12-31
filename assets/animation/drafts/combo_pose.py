"""Poses for the four-hit combo (issue #50), from where things must be instead of joint angles.
Space: x left, y up from the floor, z forward, in studs; the root is at x = z = 0. Yaw is positive to the left.
The sword turns in the fist on its own joint (SwordJoint), so the hand block never rotates."""
import bpy, math, sys
from mathutils import Matrix, Quaternion, Vector
import numpy as np
import make_sword_attack1_v3 as base, sword
from make_sword_attack1_v3 import arm, rest, parent, rot, FOOT, FLOOR
V = Vector
INV = arm.matrix_world.inverted()
rest_center = lambda n: INV @ (sum(sword.bounds(bpy.data.objects[n + "_Geo"]), V()) / 2)
HOLD = {s: rest_center(s + "Hand") + V((0, -.15, 0)) for s in ("Left", "Right")}     # where a fist holds, at rest
POMMEL = .52                                                                       # the left fist, below the right one
up = lambda p: V((p[0], p[1] + FLOOR, p[2]))

def frame(y, z):
    """Rotation with this y axis, and z as near as it can be."""
    y = V(y).normalized(); z = V(z); z = (z - y * z.dot(y)).normalized(); x = y.cross(z)
    return Matrix((x, y, z)).transposed()

def turn(v): a = math.sqrt(sum(x * x for x in v)); return Quaternion(V(v), a) if a > 1e-9 else Quaternion()

def reach(side, chest, target, elbow_to, near=None):
    """Shoulder rotation, elbow bend and forearm twist that put the fist on a target, the elbow towards a direction."""
    U, L = side + "UpperArm", side + "LowerArm"; s0, e0, h0 = rest[U].translation, rest[L].translation, HOLD[side]
    q0 = chest.to_quaternion(); S = chest @ (s0 - rest["UpperTorso"].translation)
    want = V(elbow_to).normalized()
    def fk(p):
        q = q0 @ turn(p[:3]); E = S + q @ (e0 - s0); f = q @ Quaternion((1, 0, 0), -p[3]) @ Quaternion((0, 1, 0), p[4]); return q, E, f, E + f @ (h0 - e0)
    def res(p):
        q, E, f, H = fk(p); mid = (S + H) / 2; out = E - mid
        a = H - S; a = a.normalized() if a.length > 1e-6 else a; w = want - a * want.dot(a)
        return np.array([*(12 * (H - target)), *(.35 * (out.normalized() - w.normalized()) if w.length > .05 and out.length > .05 else (0, 0, 0)), 1.5 * p[4], 3 * max(0, .08 - p[3]), 3 * max(0, p[3] - 2.3)])
    best = None
    for seed in ([near[:3]] if near is not None else []) + list(((0, 0, 0), (-1.5, 0, 0), (-1.5, 1, 0), (-1.5, -1, 0), (0, 0, 1.3), (0, 0, -1.3), (-2.4, 0, 0), (.8, 0, 0))):
        p = np.array([*seed, .8, 0.]) if near is None or best else np.array(near); lam = .05; r = res(p)
        for _ in range(60):
            J = np.array([(res(p + d) - r) / 1e-4 for d in np.eye(5) * 1e-4]).T
            step = -np.linalg.solve(J.T @ J + lam * np.eye(5), J.T @ r); n = res(p + step)
            if n @ n < r @ r: p, r, lam = p + step, n, lam * .5
            else: lam *= 4
            if lam > 1e6 or np.abs(step).max() < 1e-6: break
        c = r @ r + .01 * max(0, np.linalg.norm(p[:3]) - 2.6)
        if best is None or c < best[0]: best = (c, p)
        if near is not None and np.linalg.norm(r[:3]) < 12 * .06: break            # stay with the last frame's arm if it still reaches
    p = best[1]; _, _, _, H = fk(p)
    return turn(p[:3]), Quaternion((1, 0, 0), -p[3]) @ Quaternion((0, 1, 0), p[4]), (H - target).length, p

def solve(P, near=None):
    """{bone: local matrix}, the sword's wanted (fist, rotation) and notes on what did not reach."""
    near = {} if near is None else near
    basis, pose, notes = {}, {"HumanoidRootNode": rest["HumanoidRootNode"].copy()}, []
    on = lambda n: pose[parent[n]] @ rest[parent[n]].inverted() @ rest[n]
    def local(n, m): basis[n] = m; pose[n] = on(n) @ m
    def world(n, m): local(n, on(n).inverted() @ m)
    (x, y, z), (pitch, yaw, roll) = P["hips"]
    local("LowerTorso", Matrix.Translation((x, y, z)) @ rot(pitch=0, yaw=yaw) @ rot(pitch, 0, roll))
    pitch, cyaw, roll = P["chest"]; local("UpperTorso", rot(yaw=cyaw) @ rot(pitch, 0, roll))
    pitch, hyaw, roll = P["head"]                                                 # where the head faces, in the world
    m = rot(pitch, hyaw, roll); m.translation = on("Head").translation; world("Head", m)
    for s in ("Left", "Right"):
        U, L, F = s + "UpperLeg", s + "LowerLeg", s + "Foot"; fx, fz, lift, heel, fyaw = P["foot" + s[0]]
        t3 = (rot(yaw=fyaw) @ rot(heel)).to_3x3(); ankle = V((fx, FLOOR + lift - min((t3 @ p).y for p in FOOT[F]), fz))
        l1 = (rest[L].translation - rest[U].translation).length; l2 = (rest[F].translation - rest[L].translation).length
        hip = on(U).translation; d = ankle - hip; dist = d.length
        if dist > (l1 + l2) * .998: notes.append(f"{s} leg short by {dist - (l1 + l2):.2f}"); dist = (l1 + l2) * .998; ankle = hip + d.normalized() * dist
        d.normalize(); f = rot(yaw=fyaw).to_3x3() @ V((0, 0, 1)); f = (f - d * f.dot(d)).normalized()
        a = math.acos((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)); knee = hip + d * (l1 * math.cos(a)) + f * (l1 * math.sin(a))
        for n, h, e in ((U, hip, knee), (L, knee, ankle)): m = frame(h - e, f).to_4x4(); m.translation = h; world(n, m)
        m = (t3 @ rest[F].to_3x3()).to_4x4(); m.translation = ankle; world(F, m)
    blade, edge = V(P["blade"]).normalized(), V(P["edge"]); fists, arms = {}, {}
    shoulder = {n: pose["UpperTorso"] @ (rest[n + "UpperArm"].translation - rest["UpperTorso"].translation) for n in ("Left", "Right")}
    full = (HOLD["Right"] - rest["RightUpperArm"].translation).length
    aim = lambda n, spec: shoulder[n] + V(spec[0]).normalized() * spec[1] * full    # a direction from the shoulder, and a share of its reach
    fists["Right"] = aim("Right", P["arm"]) if "arm" in P else up(P["fist"])
    hold, along = P.get("hold", (0, POMMEL) if not P.get("both") else (1, POMMEL if P["both"] is True else P["both"]))
    free = aim("Left", P["armL"]) if "armL" in P else up(P["left"]) if "left" in P else V()
    grip = fists["Right"] - blade * along
    if 0 < hold < 1:                                                              # around the front of the body, not through it
        a, b = free - shoulder["Left"], grip - shoulder["Left"]; far = a.length + (b.length - a.length) * hold; a, b = a.normalized(), b.normalized()
        g = V((.35, -.05, 1)).normalized() if P.get("round") else (a + b).normalized()
        fists["Left"] = shoulder["Left"] + a.lerp(g, hold).lerp(g.lerp(b, hold), hold).normalized() * far
    else: fists["Left"] = grip if hold else free
    for s in ("Right", "Left"):
        q, e, miss, p = reach(s, pose["UpperTorso"], fists[s], P["elbow" + s[0]], near.get(s)); near[s] = p
        arms[s] = (fists[s] - shoulder[s]).normalized(), (fists[s] - shoulder[s]).length / full
        solve.arms[s] = (q, e); q, e = P.get("joints", {}).get(s, (q, e))         # joints: turned by hand instead of reaching
        if s in P.get("joints", {}): miss = 0; near.pop(s, None)
        local(s + "UpperArm", q.to_matrix().to_4x4()); local(s + "LowerArm", e.to_matrix().to_4x4()); local(s + "Hand", Matrix())
        if miss > .03: notes.append(f"{s} fist misses by {miss:.2f}")
    solve.last = dict(arm=arms["Right"], armL=arms["Left"], hold=(hold, along))
    return basis, (blade, edge), notes

solve.arms = {}

class Sword:
    """The preview sword, turned about the point the right fist holds."""
    def __init__(self):
        self.o = sword.attach("hand"); self.rest = self.o.matrix_basis.copy(); self.grip = arm.matrix_world @ HOLD["Right"]
        far = max((self.o.matrix_basis @ self.o.data.vertices[i].co for i in self.o["blade"]), key=lambda p: (p - self.grip).length)
        w = INV.to_3x3(); long = w @ sum((self.o.matrix_basis @ self.o.data.vertices[i].co - self.grip for i in self.o["blade"]), V())
        self.frame = frame(long, w @ V((0, 0, -1)))                              # blade, and the edge: down at rest
    def set(self, blade, edge):
        """Aim it, given the body is posed. Returns how far it turned in the fist, in degrees."""
        hand = arm.pose.bones["RightHand"]; h = (hand.matrix @ rest["RightHand"].inverted()).to_3x3().normalized()
        t = h.inverted() @ frame(blade, edge) @ self.frame.inverted(); a = arm.matrix_world.to_3x3()
        t4 = (a @ t @ a.inverted()).to_4x4(); g = Matrix.Translation(self.grip)
        self.o.matrix_basis = g @ t4 @ g.inverted() @ self.rest; bpy.context.view_layer.update()
        self.turn = (a @ t @ a.inverted()).to_quaternion()
        return math.degrees(t.to_quaternion().angle)

def apply(P, blade=None, near=None):
    import check_style
    basis, aim, notes = solve(P, near)
    for n, m in basis.items(): b = arm.pose.bones[n]; b.location, b.rotation_quaternion, _ = m.decompose()
    bpy.context.view_layer.update(); torso = check_style.Part("UpperTorso")
    for s in ("Left", "Right"): base.close_shoulder(s, torso)
    bpy.context.view_layer.update()
    if blade: notes.append(f"sword turned {blade.set(*aim):.0f}")
    return notes
