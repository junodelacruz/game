"""Key the approved finisher and death clips again (issues #209, #194), and say what does not reach.
Exported with export_rbxmx: Armature to frame 170 with travel=stage.advance, Enemy to 218, Death to 100."""
import bpy, importlib
import controls as c, stage, setup, stageview as sv, attacker, enemy, death


def go(frames=(), folder=None, cams=("REV_side", "REV_quarter"), which=("a", "e")):
    for m in (c, stage, setup, sv, attacker, enemy, death): importlib.reload(m)
    arm, en = bpy.data.objects["Armature"], bpy.data.objects["Enemy"]; out = {}
    if "a" in which: c.clip(arm, "Finisher_Attacker", attacker.rows, False); c.drag_sword(arm, attacker.END); out["attacker"] = c.reach(arm, 0, attacker.END)
    if "e" in which: c.clip(en, "Finisher_Enemy", enemy.rows, False); c.drag_sword(en, enemy.END); out["enemy"] = c.reach(en, 0, enemy.END)
    if "d" in which: d = bpy.data.objects["Death"]; c.clip(d, "Death", death.rows, False); c.drag_sword(d, death.END); out["death"] = c.reach(d, 0, death.END)
    if folder: sv.shoot(frames, folder, cams)
    bpy.ops.wm.save_mainfile(); return out
