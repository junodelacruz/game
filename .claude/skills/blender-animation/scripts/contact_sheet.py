"""Contact sheet and GIFs (in-game speed and 4x slower) from the frames render.py made.
Run: python contact_sheet.py <folder>/run_v6.blend"""
import json, os, sys
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import gate
V = os.path.splitext(os.path.basename(sys.argv[1]))[0]
R = os.path.join(os.path.dirname(os.path.abspath(sys.argv[1])), "renders"); F = os.path.join(R, "frames_" + V)
M = json.load(open(os.path.join(F, "meta.json"))); N, STEP, C = M["frames"], M["step"], M["contact"]
WALK_SPEED = M["speed"]                # studs/s in game: sc["walk_speed"], or 20; HipHeight is 2
PLAYBACK = WALK_SPEED / 16 * 1.25 if C else 1.0      # Animate plays the run faster than authored
def font(s):
    try: return ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", s)
    except OSError: return ImageFont.load_default(s)
LAND, LEAVE = ("{} ball lands", "{} heel leaves") if M["backward"] else ("{} heel lands", "{} toe pushes off")
VIEWS = ("front", "side", "game"); S, T = 300, 54
if C:
    H = N // 2
    KEYS = [(o + f, t.format(n)) for o, n in ((0, "Left"), (H, "Right")) for f, t in
            ((0, LAND), (C // 2, "{} foot flat, lowest"), (C, LEAVE), ((C + H) // 2, "In the air, highest"))]
else:
    KEYS = [(f, f"{f / M['fps']:.2f} s") for f in (i * N // 8 // STEP * STEP for i in range(8))]
im = lambda v, f: Image.open(os.path.join(F, f"{v}_{f:03d}.png")).convert("RGB")
sheet = Image.new("RGB", (S * 8, T + S * 3), (28, 30, 34)); d = ImageDraw.Draw(sheet)
for i, (f, txt) in enumerate(KEYS):
    d.text((i*S+8, 2), f"Frame {f}", font=font(20), fill="white"); d.text((i*S+8, 27), txt, font=font(16), fill=(255, 205, 110))
    for r, v in enumerate(VIEWS): sheet.paste(im(v, f).resize((S, S)), (i*S, T+r*S))
    d.line([(i*S, 0), (i*S, T+3*S)], fill=(28, 30, 34), width=3)
sheet.save(os.path.join(R, V + "_contact_sheet.png"))
gate.require(os.path.abspath(sys.argv[1]))              # the sheet above is for finding faults; a GIF is for showing
g = []
for f in range(0, N, STEP):
    c = Image.new("RGB", (1200, 400))
    for i, v in enumerate(VIEWS): c.paste(im(v, f), (i*400, 0))
    g.append(c)
# GIF delays are whole 10 ms, so spread the rounding to keep the total time right
def delays(slower):
    t = [round(i * STEP * 100 * slower / M["fps"] / PLAYBACK) * 10 for i in range(len(g) + 1)]
    return [b - a for a, b in zip(t, t[1:])]
for name, slower in (("preview", 1), ("slow", 4)):
    g[0].save(os.path.join(R, f"{V}_{name}.gif"), save_all=True, append_images=g[1:], duration=delays(slower), loop=0)
