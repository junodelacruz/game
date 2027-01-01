"""The StarterCharacter's joints, read from Studio. If the character changes, update RIG."""
from mathutils import Vector

# part: (parent, joint seen from the parent's centre, joint seen from the part's centre). Parents come first.
RIG = {
    "LowerTorso": ("HumanoidRootPart", (0, -1, 0), (0, -.199972, 0)),
    "UpperTorso": ("LowerTorso", (0, .200025, 0), (0, -.799986, 0)),
    "Head": ("UpperTorso", (0, .800017, 0), (0, -.586, 0)),
}
for side, x in (("Left", -1), ("Right", 1)):
    RIG |= {
        side + "UpperArm": ("UpperTorso", (x, .563017, 0), (-.5 * x, .394327, 0)),
        side + "LowerArm": (side + "UpperArm", (0, -.334165, 0), (0, .258579, 0)),
        side + "Hand": (side + "LowerArm", (0, -.500929, 0), (0, .125045, 0)),
        side + "UpperLeg": ("LowerTorso", (.5 * x, -.199972, 0), (0, .420782, 0)),
        side + "LowerLeg": (side + "UpperLeg", (0, -.401, 0), (0, .3791, 0)),
        side + "Foot": (side + "LowerLeg", (0, -.547157, 0), (0, .10194, 0)),
    }

REST = {"HumanoidRootPart": Vector()}                           # part centres at rest, seen from the root
for part, (parent, c0, c1) in RIG.items(): REST[part] = REST[parent] + Vector(c0) - Vector(c1)
