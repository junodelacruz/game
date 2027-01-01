"""The four attacks as the game chains them, for a preview only."""
from moves import shift, travel
import attack1, attack2, attack3, attack4
rows, at, gone, parts = [], 0, 0, []
for clip in (attack1, attack2, attack3, attack4):
    last = getattr(clip, "CHAIN", None) or clip.END
    rows += [(f + at, shift(P, gone)) for f, P in clip.rows if f < last or last == clip.END]
    parts.append((at, gone, travel(clip.STEP))); at += last; gone += clip.STEP[-1][1]
END = at


def root(f):
    a, z, t = next(p for p in reversed(parts) if f >= p[0]); return z + t(f - a)
