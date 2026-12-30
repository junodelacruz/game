"""Does the sword cut into the character or the floor anywhere in the loop? Changes nothing.
Run: blender --background --factory-startup run_sword_v1.blend --python check_sword.py"""
import bpy, os, sys
from mathutils.bvhtree import BVHTree
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import sword

FLOOR = -2.0035
SUB = 4                                       # samples per frame: a fast blade is thin
SIDES = ("Left", "Right")
# Everything but the right hand, which holds the grip. The right forearm is checked against the blade only:
# the crossguard sits 0.12 studs inside it at rest, in the game too.
WRIST = "RightLowerArm"
PARTS = ["Head", "UpperTorso", "LowerTorso"] + [s + p for s in SIDES
         for p in ("UpperLeg", "LowerLeg", "Foot", "UpperArm", "LowerArm")] + ["LeftHand"]


def verts(obj):
    o = obj.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = o.to_mesh()
    v = [o.matrix_world @ x.co for x in me.vertices]; p = [tuple(q.vertices) for q in me.polygons]
    o.to_mesh_clear(); return v, p


def measure(blade, first, last, detail=None):
    """Returns ({part: [frames it cuts]}, [frames below the floor], lowest point above the floor).
    Pass a dict as detail to also get {(part or "floor", frame): face pairs or studs below}."""
    detail = {} if detail is None else detail
    sc = bpy.context.scene
    cuts, under, low = {}, [], None
    for i in range(first * SUB, last * SUB + 1):
        f = i / SUB; sc.frame_set(i // SUB, subframe=f - i // SUB); bpy.context.view_layer.update()
        v, p = verts(blade); tree = BVHTree.FromPolygons(v, p)
        edge = set(blade["blade"]); edge = BVHTree.FromPolygons(v, [q for q in p if edge.issuperset(q)])
        z = min(x.z for x in v) - FLOOR; low = z if low is None else min(low, z)
        if z < 0: under.append(f); detail["floor", f] = -z
        both = sc.get("two_hands")              # the left hand holds the handle too, so it is treated as the right one
        for n in PARTS:
            if both and n == "LeftHand": continue
            hit = (edge if n == WRIST or both and n == "LeftLowerArm" else tree).overlap(BVHTree.FromPolygons(*verts(bpy.data.objects[n + "_Geo"])))
            if hit:
                cuts.setdefault(n, []).append(f); detail[n, f] = len(hit)
    return cuts, under, low


def spans(frames):
    """[0, .25, .5, 3] -> '0-0.5, 3'"""
    out = []
    for f in frames:
        if out and f - out[-1][1] <= 1 / SUB: out[-1][1] = f
        else: out.append([f, f])
    return ", ".join(f"{a:g}" if a == b else f"{a:g}-{b:g}" for a, b in out)


if __name__ == "__main__":
    sc = bpy.context.scene
    if not sc.get("sword"): raise SystemExit('this file does not ask for the sword: sc["sword"] = True')
    cuts, under, low = measure(sword.attach(), *sword.held(sc))
    print("SWORD INTERSECTIONS", {n: "frames " + spans(f) for n, f in cuts.items()} or "none")
    print("SWORD FLOOR", "below on frames " + spans(under) if under else "clear", "| lowest point %.4f studs" % low)
