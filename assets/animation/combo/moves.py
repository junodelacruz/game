"""Shared by the combo's clips: poses moved forward, the root's own travel, and blades that cut edge first."""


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
