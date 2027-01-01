"""Only for looking: raise, hold, a blocked blow, a parry and a guard break, one after the other. Not exported."""
import importlib
import poses, guard_raise, block_hit, parry, guard_break
for m in (guard_raise, block_hit, parry, guard_break): importlib.reload(m)
PARTS = ((0, guard_raise), (20, block_hit), (42, parry), (72, guard_break))
END, LOOP = 72 + guard_break.END + 6, False
rows = [(f + at, P) for at, m in PARTS for f, P in m.rows] + [(at + m.END, poses.GUARD) for at, m in PARTS[:-1]] + [(END, guard_break.rows[-1][1])]
