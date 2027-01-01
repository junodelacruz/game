"""Builds the finisher's scene in the open Blender: attacker, enemy, both swords, floor, lights and the combat camera."""
import bpy, math, sys, os
from mathutils import Matrix, Vector
import controls as c

WALK, WALK_END, DISTANCE, ASIDE = 3.0, 28, 4.8, 1.0    # Config/Finisher walk, distance, aside


def give_sword(arm, scripts):
    """The sword in the right fist, turned by CTRL_Sword. arm must still be called Armature."""
    sys.path.insert(0, scripts) if scripts not in sys.path else None
    import sword
    o = sword.attach("hand"); inv = arm.matrix_world.inverted()
    pts = [inv @ (o.matrix_basis @ o.data.vertices[i].co) for i in o["blade"]]
    long = sum((p - c.HAND["R"] for p in pts), Vector())
    F = c.frame(long, (0, -1, 0)); arm["sword_rest"] = [x for row in F for x in row]
    k = o.constraints[0]; k.subtarget = "CTRL_Sword"
    k.inverse_matrix = (arm.matrix_world @ arm.data.bones["CTRL_Sword"].matrix_local).inverted()
    arm["sword_tip"] = max((p - c.HAND["R"]).length for p in pts)
    return o


def copy(arm, parts, name, tint):
    """Another character with the same controls."""
    coll = bpy.data.collections.new(name); bpy.context.scene.collection.children.link(coll)
    new = {o: o.copy() for o in [arm] + parts}; mats = {}
    for o, n in new.items():
        coll.objects.link(n); n.animation_data_clear()
        if n.parent in new: n.parent = new[n.parent]
        for m in n.modifiers:
            if m.type == "ARMATURE": m.object = new[arm]
        for k in n.constraints:
            if getattr(k, "target", None) == arm: k.target = new[arm]
        if n.type == "MESH" and "Sword" not in n.name:
            n.data = n.data.copy()
            for s in n.material_slots:
                if s.material not in mats:
                    t = bpy.data.materials.new(name + "Skin"); t.use_nodes = True; t.diffuse_color = tint
                    next(x for x in t.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Base Color"].default_value = tint
                    mats[s.material] = t
                s.material = mats[s.material]
    a = new[arm]; a.name = name; a.data = arm.data.copy()
    for b in a.pose.bones:
        for k in b.constraints:
            if hasattr(k, "targets"):
                for t in k.targets: t.target = a
            if getattr(k, "target", None) == arm: k.target = a
            if getattr(k, "pole_target", None) == arm: k.pole_target = a
    for k in c.SIDES: c.hinge(a, k)                                     # drivers are not copied
    return a


def advance(f):
    t = max(0.0, min(1.0, f / WALK_END)); return WALK * t * t * (3 - 2 * t)


def ride_chest(arm):
    """The hands follow the chest instead of staying in the world: for the one who staggers and falls."""
    for o in bpy.context.selected_objects: o.select_set(False)
    bpy.context.view_layer.objects.active = arm; arm.select_set(True); bpy.ops.object.mode_set(mode="EDIT")
    for k in c.SIDES:
        for n in ("CTRL_Hand", "POLE_Elbow"): arm.data.edit_bones[n + k].parent = arm.data.edit_bones["UpperTorso"]
    bpy.ops.object.mode_set(mode="OBJECT")
