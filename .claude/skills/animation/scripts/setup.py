"""Everything from the plain rig file, already open in Blender, to one or two characters with controls and a sword."""
import bpy, math, os
from mathutils import Matrix
import controls as c, stage

IDLE = dict(hips=(-.1, -.13, 0, 0, 0, 2), chest=(12, 0, 4.5), head=(8, -1, -5), fR=(-.8, .38, 0, 0, -6), fL=(.8, -.49, 0, 20, 6),
            R=(-2.113, 1.88, .029), L=(1.713, 2.214, -.111), eR=(-.6, -.2, -.8), eL=(.6, -.2, -.8),
            sword=((-.35, -.3, .89), (0, -.95, -.3)))          # measured from the approved sword_idle_v9


SCRIPTS = os.path.dirname(os.path.abspath(__file__))


def solo(hands="root"):
    """One character, floor, lights and review cameras. hands: "chest" lets the hands ride the chest."""
    import render_common as rc, stageview
    arm = bpy.data.objects["Armature"]; sc = bpy.context.scene; sc.render.fps = 30; sc.frame_set(0)
    c.build(arm, hands); bpy.ops.object.mode_set(mode="OBJECT")
    sw = stage.give_sword(arm, SCRIPTS)
    for o in bpy.data.objects:
        if o.name.endswith(("_Att", "_OuterCage")): o.hide_set(True); o.hide_render = True
    rc.setup(); rc.side_camera(right=True); rc.solid_skin()
    stageview.cameras(lambda f: 0, middle=(0, 0, .4))
    return arm, sw


def pair():
    """The finisher's scene: an attacker, and an enemy whose hands ride the chest."""
    arm, sw = solo()
    import stageview; stageview.cameras(stage.advance)
    parts = [o for o in bpy.data.objects if o.name.endswith("_Geo")] + [sw]
    en = stage.copy(arm, parts, "Enemy", (.35, .09, .07, 1)); en["sword_rest"] = arm["sword_rest"]
    en.matrix_world = Matrix.Translation((-stage.ASIDE, -stage.DISTANCE - stage.WALK, 0)) @ Matrix.Rotation(math.pi, 4, "Z") @ arm.matrix_world
    stage.ride_chest(en)
    return arm, en
