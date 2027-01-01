"""Pass/fail rules for the style in references/style-feedback.md. Plain Python: check_style.py measures, this judges.
Also the parts of the measuring that need no Blender.

Measurements are {(check, body parts): [(frame, value), ...]}. The limits were set from the approved
animations (idle v3, run v9, sword idle v9, sword run v10), which must all pass."""

import math

# check: (limit, unit). A value over the limit fails.
LIMITS = {
    "hand rotation": (0.1, "deg"),          # the hand has no joint
    "spin": (90, "deg in one frame"),       # a part flipping round, which box limbs hide until clips are blended
    # An arm flipping. Set from the approved swings: one frame turns 70 at most, and 6 frames wander 101 (attack 3's left arm)
    "arm whip": (72, "deg in one frame"),   # how far the upper arm or forearm points elsewhere
    "arm wander": (105, "deg there and back"),  # upper arm, over WANDER frames: the path minus the straight way
    "elbow wrong way": (100, "deg turned outward"),  # the forearm folding where a shoulder cannot take it
    "pose intent": (0, "studs short"),      # a pose the make script says it reaches, see INTENTS in check_style.py
    "edge trails": (20, "deg off the way it moves"),  # the sharp edge of a swinging blade, on "edge leads" frames
    "body flip": (100, "deg turned in 6 frames"),  # the whole body turning round, as a tracker mistaking front for back
    "hip shift": (0.02, "studs"),           # sideways travel over the clip
    "hip tilt": (0.5, "deg"),               # change in side tilt over the clip
    "head nod": (8.0, "deg"),               # change in face pitch over the clip
    "head bob": (0.40, "studs"),            # change in head height above the hips
    "gap": (0.05, "studs"),                 # between the two parts of a joint
    "arm in body": (0.20, "of its volume"),
    "arm in arm": (0.15, "of its volume"),
    "leg in torso": (0.75, "of its volume"),  # leaning runs bury 63% of a thigh, and look fine
    "leg in leg": (0.15, "of its volume"),
    "head in torso": (0.20, "of its volume"),
    "arm through body": (15, "deg in one frame"),  # an arm still turning while over the "arm in body" limit: a flip
    "sword clipping": (0, "intersecting face pairs"),
    "sword below floor": (0, "studs"),
    "below floor": (0.30, "studs"),          # a body part sunk into the floor; approved lunges reach 0.24
}
# Body clipping is tolerated up to here: over its LIMITS value is a WARN, which blocks nothing; over this it FAILs.
# The worst approved arm overlap is 0.47 (combo attack 3's hands). Legs keep their one limit, 0.75
HEAVY = {"arm in body": 0.50, "arm in arm": 0.50, "leg in leg": 0.50, "head in torso": 0.50}
# These are judged on how much they change, so a constant lean or head tilt passes
CHANGE = {"hip shift", "hip tilt", "head nod", "head bob"}
# While running, the sheathed sword already sits inside these parts (issue #58), so the blade has to cross them
# as it comes off or goes onto the back. Only near the swap, and only over a run
# A fall is declared with "a-b:falls", a hit reaction or stagger with "a-b:reacts". Over those frames the stance checks,
# which are for idles, runs and attacks, are not asked. A fall may also not come back up
FALL_EXEMPT = {"hip shift", "hip tilt", "head nod", "head bob"}
FALL_BOUNCE = 0.15                          # studs the hips or head may rise again
SWAP_PARTS = {"Head", "LowerTorso", "LeftUpperLeg", "LeftLowerLeg"}
SWAP_FRAMES = 3


WANDER = 6                       # frames
ELBOW_BENT = 25                  # degrees: a straighter elbow folds no way that shows
# The combat camera (Config/Camera combat), as Blender coordinates: the character faces -Y, the floor is at FLOOR
FLOOR = -2.0035
PITCH, DISTANCE, SHOULDER, FOCUS = 12.0, 12.0, 1.75, 4.5


def angle(a, b):
    """Degrees between two directions."""
    d = sum(x * y for x, y in zip(a, b)) / math.sqrt(sum(x * x for x in a) * sum(y * y for y in b))
    return math.degrees(math.acos(max(-1.0, min(1.0, d))))


def whips(directions):
    """[(frame, deg turned since the frame before)] for a direction on each whole frame."""
    return [(f, angle(a, b)) for (_, a), (f, b) in zip(directions, directions[1:])]


def flips(facings, window=WANDER):
    """[(frame, deg the facing has turned over the last `window` frames)] from [(frame, facing in deg)]."""
    at = dict(facings)
    return [(f, abs((a - at[f - window] + 180) % 360 - 180)) for f, a in facings if f - window in at]


def wanders(directions, window=WANDER):
    """[(last frame, deg of path beyond the straight way)] over each window: an arm going one way and back."""
    steps = [v for _, v in whips(directions)]
    return [(directions[i + window][0], sum(steps[i:i + window]) - angle(directions[i][1], directions[i + window][1]))
            for i in range(len(directions) - window)]


def elbow(upper, fore, left):
    """Degrees the forearm folds away from the natural way, outward being positive: 0 forward, 90 out to the side,
    180 backward. Directions are against the chest (x = the character's left, -y = forward, z = up). The natural way
    is where forward ends up when the hanging arm is swung the shortest way to the upper arm's direction. A nearly
    straight elbow has no way."""
    if angle(upper, fore) < ELBOW_BENT: return 0.0
    unit = lambda v: tuple(x / math.sqrt(sum(y * y for y in v)) for x in v)
    dot = lambda a, b: sum(x * y for x, y in zip(a, b))
    cross = lambda a, b: (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
    u, down, forward = unit(upper), (0.0, 0.0, -1.0), (0.0, -1.0, 0.0)
    axis, cos = cross(down, u), dot(down, u)
    if cos < -0.98: return 0.0                                   # straight up: no shortest way to swing there
    n = tuple(f * cos + c + a * dot(axis, forward) / (1 + cos)    # Rodrigues' rotation of forward
              for f, c, a in zip(forward, cross(axis, forward), axis))
    n = unit(tuple(x - y * dot(n, u) for x, y in zip(n, u)))
    fold = tuple(x - y * dot(fore, u) for x, y in zip(fore, u))
    turned = math.degrees(math.atan2(dot(cross(n, fold), u), dot(n, fold)))
    outward = -turned if left else turned
    return -outward if outward < -150 else max(0.0, outward)      # near 180 either way round is straight back


def on_screen(point):
    """(right, up) of a point as the combat camera sees it: bigger is further right and higher."""
    p = math.radians(PITCH)
    eye = (-SHOULDER, DISTANCE * math.cos(p), FLOOR + FOCUS + DISTANCE * math.sin(p))
    x, y, z = (a - b for a, b in zip(point, eye))
    depth = -y * math.cos(p) - z * math.sin(p)
    return -x / depth * DISTANCE, (-y * math.sin(p) + z * math.cos(p)) / depth * DISTANCE


EDGE_SPEED = 0.5                 # studs a frame across the blade: slower than this, the edge cuts nothing


def edge_off(before, after, axis, edge):
    """Degrees between the sharp edge and the way the blade moves, 0 for a blade that hardly moves across itself.
    before, after: the middle of the blade one frame either side; axis: along the blade; edge: out of the sharp side."""
    unit = lambda v: tuple(x / math.sqrt(sum(y * y for y in v)) for x in v)
    axis = unit(axis)
    across = lambda v: tuple(x - a * sum(p * q for p, q in zip(v, axis)) for x, a in zip(v, axis))
    move = across(tuple((b - a) / 2 for a, b in zip(before, after)))
    if math.sqrt(sum(x * x for x in move)) < EDGE_SPEED: return 0.0
    return angle(move, across(edge))


def straight_down(samples):
    """Studs short of a cut straight down. samples: (hand x, blade x, blade height) on each frame of the cut.
    The blade must drop at least 1.5 studs, and neither it nor the hand may travel more than 0.6 sideways."""
    hands, blades, heights = zip(*samples)
    sideways = max(max(hands) - min(hands), max(blades) - min(blades))
    return max(0.0, sideways - 0.6, 1.5 - (heights[0] - heights[-1]))


def only_down(samples):
    """Studs a fall comes back up beyond FALL_BOUNCE. samples: (hips height, head height) on each frame. A body that
    rises again reads as dancing."""
    risen = 0.0
    for heights in zip(*samples):
        low = heights[0]
        for h in heights:
            low = min(low, h); risen = max(risen, h - low)
    return max(0.0, risen - FALL_BOUNCE)


def skip_falls(measurements, falls):
    """The stance checks without the samples inside a fall. falls: [(first, last frame)]."""
    return {k: [s for s in v if not (k[0] in FALL_EXEMPT and any(a <= s[0] <= b for a, b in falls))]
            for k, v in measurements.items()}


def split_swap(measurements, swap):
    """(measurements still judged, the accepted sword cuts near the swap frame)."""
    judged, accepted = {}, {}
    for (check, parts), samples in measurements.items():
        if check == "sword clipping" and parts.split("/")[-1] in SWAP_PARTS:
            accepted[check, parts] = [s for s in samples if abs(s[0] - swap) <= SWAP_FRAMES]
            samples = [s for s in samples if abs(s[0] - swap) > SWAP_FRAMES]
        judged[check, parts] = samples
    return judged, accepted


def through(shares, turns):
    """[(frame, deg)]: how far the arm turned on each sample where it is further inside the body than slight."""
    turned = dict(turns)
    return [(f, turned.get(math.ceil(f), 0) if share > LIMITS["arm in body"][0] else 0) for f, share in shares]


def failed(lines):
    return [line for line in lines if line.startswith("FAIL")]


def judge(measurements):
    """One FAIL or WARN line for each check and body part over its limit, naming the worst frame."""
    failures = []
    for (check, parts), samples in measurements.items():
        limit, unit = LIMITS[check]
        if not samples: continue
        if check in CHANGE:
            low, high = min(samples, key=lambda s: s[1]), max(samples, key=lambda s: s[1])
            value = high[1] - low[1]
            if value > limit:
                first, second = sorted((low[0], high[0]))
                failures.append(f"FAIL {check}: frames {first:g} and {second:g}, {parts}, "
                                f"changes {value:.3f} {unit} (limit {limit:g})")
        else:
            frame, value = max(samples, key=lambda s: s[1])
            if value > limit:
                word, bound = "FAIL", limit
                if check in HEAVY:
                    if value > HEAVY[check]: bound = HEAVY[check]
                    else: word = "WARN"
                over = sum(1 for s in samples if s[1] > bound)
                failures.append(f"{word} {check}: frame {frame:g}, {parts}, {value:.3f} {unit} "
                                f"(limit {bound:g}, over it in {over} samples)")
    return failures


def concerns(key, bones):
    """Does a measurement involve one of these bones, or the sword they carry?"""
    return any(part in bones or part == "Sword" for part in key[1].split("/"))
