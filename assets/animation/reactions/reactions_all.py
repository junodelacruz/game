"""Only for looking: the reactions one after the other. Not exported."""
import importlib
import flinch_front, flinch_left, flinch_right, stagger, parried
PARTS = ((6, flinch_front), (27, flinch_left), (48, flinch_right), (69, stagger), (141, parried))
for _, m in PARTS: importlib.reload(m)
from hits import IDLE, REST
END, LOOP = 180, False
rows = [(0, IDLE), (0, REST), (END, IDLE), (END, REST), (138, IDLE), (138, REST)] + [(f + at, P) for at, m in PARTS for f, P in m.rows]
