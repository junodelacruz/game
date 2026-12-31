"""Draft overhaul of the four combo attacks (issue #115). Not approved, not published.
blender -b --factory-startup rig_working.blend --python make_attack_v2.py -- <skill scripts> <out.blend> <1-4> <B|A>
B "drop-in": the hit, end, chain, stop and step frames of v1, so Config/Attack.luau stays as it is.
A "weighty": the wind-up is 4 frames longer and eases in slowly; the config's times would have to change too.
Both: a deeper crouch and coil, a cut that crosses in 2 frames, and a held pose that the next wind-up starts from."""
import os, sys
ARGS = sys.argv[sys.argv.index("--") + 1:]; sys.dont_write_bytecode = True
sys.path[:0] = [ARGS[0], os.path.dirname(os.path.abspath(__file__))]
import make_combo_v1 as mc

# ============================== TUNING VALUES ==============================
# Added to the v1 key poses: hips up and forward (studs), hips yaw and chest yaw (times), chest pitch (degrees)
DEEPER = {
    "wind-up": dict(up=-.32, fwd=-.22, hipyaw=1.15, chestyaw=1.35, pitch=-10, arm=(-.2, .2, -.1)),
    "hit": dict(up=-.30, fwd=.18, hipyaw=1.0, chestyaw=1.0, pitch=12),
    "end": dict(up=-.28, fwd=.14, hipyaw=1.10, chestyaw=1.15, pitch=10),
}
# The two-handed attacks have less room: the left arm has to reach the handle, and the back leg is already straight
TWO_HANDS = {
    3: {"wind-up": dict(up=-.08, fwd=0, hipyaw=1.0, chestyaw=1.0, pitch=0), "hit": dict(up=-.14, fwd=.05, hipyaw=1.0, chestyaw=1.0, pitch=2),
        "end": dict(up=-.10, fwd=0, hipyaw=1.05, chestyaw=1.05, pitch=0)},
    4: {"wind-up": dict(up=-.08, fwd=0, hipyaw=1.0, chestyaw=1.0, pitch=2), "hit": dict(up=-.08, fwd=0, hipyaw=1.0, chestyaw=1.0, pitch=0),
        "end": dict(up=-.04, fwd=-.05, hipyaw=1.0, chestyaw=1.0, pitch=2)},
}
CUTS = {3: 3}                       # attack 3 spins the arm too far in 2 frames
EXTRA = 4                           # A: frames added to the wind-up, so everything after it is this much later
FINISHER_EXTRA = 6                  # A: the finisher winds up even longer
CUT = 2                             # frames from the strike starting to the hit
# ===========================================================================

def later(t, n):
    """A: the same attack with a longer wind-up."""
    k = FINISHER_EXTRA if n == 4 else EXTRA
    move = lambda a: tuple(x + k for x in a)
    return dict(t, wind=t["wind"] + k, hit=t["hit"] + k, end=t["end"] + k, chain=t["chain"] + k, stop=t["stop"] + k,
                step=[(f + k, d) for f, d in t["step"]], R=(*move(t["R"][:2]), t["R"][2]), L=(*move(t["L"][:2]), t["L"][2]),
                back=tuple(move(b) for b in t["back"]))

def main(out, n, variant):
    for i in mc.T:
        t = later(mc.T[i], i) if variant == "A" else dict(mc.T[i])
        t["strike"] = t["hit"] - CUTS.get(i, CUT); t["wind"] = min(t["wind"], t["strike"] - 1)
        mc.T[i] = t
    base_terms = mc.terms
    named = {id(v): k.split()[1] for k, v in mc.K.items()}
    def which(P): return next((int(k.split()[0]) for k, v in mc.K.items() if v is P), 0)
    def terms(P):
        Q = base_terms(P); kind = named.get(id(P))
        if kind:
            d = TWO_HANDS.get(which(P), DEEPER)[kind]; (x, y, z), (pitch, yaw, roll) = Q["hips"]
            Q["hips"] = ((x, y + d["up"], z + d["fwd"]), (pitch, yaw * d["hipyaw"], roll))
            pitch, yaw, roll = Q["chest"]; Q["chest"] = (pitch + d["pitch"], yaw * d["chestyaw"], roll)
            if "arm" in d:                              # the sword hand higher and further back
                way, share = Q["arm"]; Q["arm"] = (tuple((mc.V(way).normalized() + mc.V(d["arm"])).normalized()), share)
        return Q
    mc.terms = terms
    if variant == "A":
        base_where = mc.where
        def where(t, f, drift):
            """A slow start and a slow end to the wind-up, instead of jumping into it."""
            if f < t["wind"]: return 0, 1, mc.smooth(max(0, f) / t["wind"])
            return base_where(t, f, drift)
        mc.where = where
    mc.build(out, n)

main(os.path.abspath(ARGS[1]), int(ARGS[2]), ARGS[3])
