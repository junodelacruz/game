"""Pass/fail rules for the style in references/style-feedback.md. Plain Python: check_style.py measures, this judges.

Measurements are {(check, body parts): [(frame, value), ...]}. The limits were set from the approved
animations (idle v3, run v9, sword idle v9, sword run v10), which must all pass."""

# check: (limit, unit). A value over the limit fails.
LIMITS = {
    "hand rotation": (0.1, "deg"),          # the hand has no joint
    "foot rotation": (0.1, "deg"),          # nor the foot, except in clips approved before that rule
    "spin": (90, "deg in one frame"),       # a part flipping round, which box limbs hide until clips are blended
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
    "sword clipping": (0, "intersecting face pairs"),
    "sword below floor": (0, "studs"),
}
# These are judged on how much they change, so a constant lean or head tilt passes
CHANGE = {"hip shift", "hip tilt", "head nod", "head bob"}
# While running, the sheathed sword already sits inside these parts (issue #58), so the blade has to cross them
# as it comes off or goes onto the back. Only near the swap, and only over a run
SWAP_PARTS = {"Head", "LowerTorso", "LeftUpperLeg", "LeftLowerLeg"}
SWAP_FRAMES = 3


def split_swap(measurements, swap):
    """(measurements still judged, the accepted sword cuts near the swap frame)."""
    judged, accepted = {}, {}
    for (check, parts), samples in measurements.items():
        if check == "sword clipping" and parts.split("/")[-1] in SWAP_PARTS:
            accepted[check, parts] = [s for s in samples if abs(s[0] - swap) <= SWAP_FRAMES]
            samples = [s for s in samples if abs(s[0] - swap) > SWAP_FRAMES]
        judged[check, parts] = samples
    return judged, accepted


def judge(measurements):
    """One line for each check and body part that fails, naming the worst frame."""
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
                over = sum(1 for s in samples if s[1] > limit)
                failures.append(f"FAIL {check}: frame {frame:g}, {parts}, {value:.3f} {unit} "
                                f"(limit {limit:g}, over it in {over} samples)")
    return failures


def concerns(key, bones):
    """Does a measurement involve one of these bones, or the sword they carry?"""
    return any(part in bones or part == "Sword" for part in key[1].split("/"))
