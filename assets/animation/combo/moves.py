"""Shared by the combo's clips: poses moved forward, the root's own travel, and blades that cut edge first."""
import math


def shift(P, z):
    """The same pose, z studs further forward."""
    Q = dict(P)
    for k in ("hips", "R", "L"):
        if k in Q: v = list(Q[k]); v[2] += z; Q[k] = tuple(v)
    for k in ("fR", "fL"):
        if k in Q: v = list(Q[k]); v[1] += z; Q[k] = tuple(v)
    return Q


def travel(step):
    """How far the game has moved the root by a frame, as AttackLogic eases it between the config's step keys."""
    def at(f):
        if f <= step[0][0]: return step[0][1]
        for (a, p), (b, q) in zip(step, step[1:]):
            if f < b: t = (f - a) / (b - a); return p + (q - p) * t * t * (3 - 2 * t)
        return step[-1][1]
    return at


def grip(R, blade, along=.5):
    """Where the left fist holds: on the same handle, behind the right one."""
    size = sum(v * v for v in blade) ** .5; return tuple(p - v / size * along for p, v in zip(R, blade))


def both(R, blade, edge, eR, eL, along=.5):
    """Two hands on the sword."""
    return dict(R=R, L=grip(R, blade, along), eR=eR, eL=eL, sword=(blade, edge))


def sample(rows, f, part):
    """A part's value at any time, straight between the rows that name it."""
    seen = sorted((r for r in rows if part in r[1]), key=lambda r: r[0])
    for (a, P), (b, Q) in zip(seen, seen[1:]):
        if a <= f <= b: w = (f - a) / max(b - a, 1e-6); return mix(P[part], Q[part], w)
    return (seen[0] if f < seen[0][0] else seen[-1])[1][part]


def mix(p, q, w):
    return tuple(mix(a, b, w) if isinstance(a, tuple) else a + (b - a) * w for a, b in zip(p, q))


def turn(v, degrees, z=0):
    """A place or a direction turned about the upright line through (0, z). Positive is to the left, as in a yaw."""
    r = math.radians(degrees); x, y, d = v[0], v[1], v[2] - z
    return (x * math.cos(r) + d * math.sin(r), y, z - x * math.sin(r) + d * math.cos(r))
