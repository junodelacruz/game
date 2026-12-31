"""Side-by-side GIFs (game speed and quarter speed) and contact sheets from render_frames.py's folders.
python sheets.py <out name without extension> [--sheet-only] "label=<frames folder>[,<folder> ...][@cut,...]" ...
Folders after a comma play one after another; @16,16,17 cuts each but the last off at that frame, as a chain does."""
import glob, os, sys
from PIL import Image, ImageDraw, ImageFont
OUT, rows = sys.argv[1], sys.argv[2:]
VIEWS = ("game", "side", "front"); S, L, H = 320, 190, 28
def font(n):
    try: return ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", n)
    except OSError: return ImageFont.load_default(n)
def row(spec):
    label, rest = spec.split("=", 1); rest, _, cuts = rest.partition("@"); cuts = [int(x) for x in cuts.split(",")] if cuts else []
    frames = []
    for i, d in enumerate(rest.split(",")):
        n = len(glob.glob(d + "/game_*.png")); assert n, f"no frames in {d}"
        frames += [(d, f) for f in range(cuts[i] if i < len(cuts) else n)]
    return label.replace("\\n", "\n"), frames
rows = [row(r) for r in rows]; longest = max(len(f) for _, f in rows); cache = {}
def img(d, v, f):
    k = d, v, f
    if k not in cache: cache[k] = Image.open(f"{d}/{v}_{f:03d}.png").convert("RGB")
    return cache[k]
def picture(i):
    o = Image.new("RGB", (L + S * 3, H + S * len(rows)), (28, 30, 34)); q = ImageDraw.Draw(o)
    q.text((8, 2), f"frame {i}  ({i / 30:.2f} s)", font=font(18), fill="white")
    for r, (label, frames) in enumerate(rows):
        d, f = frames[min(i, len(frames) - 1)]; y = H + S * r
        q.text((8, y + 8), f"{label}\n{len(frames) / 30:.2f} s", font=font(18), fill="white")
        for c, v in enumerate(VIEWS): o.paste(img(d, v, f), (L + S * c, y))
    return o
g = [picture(i).resize(((L + S * 3) * 3 // 4, (H + S * len(rows)) * 3 // 4)) for i in list(range(longest)) + [longest - 1] * 15]
for name, k in (("", 1), ("_slow", 4)):
    t = [round(i * 10 / 3 * k) * 10 for i in range(len(g) + 1)]
    g[0].save(f"{OUT}{name}.gif", save_all=True, append_images=g[1:], duration=[b - a for a, b in zip(t, t[1:])], loop=0)
# contact sheet: the side view, every second frame, a row for each
step = 2; cols = (longest + step - 1) // step
o = Image.new("RGB", (L + 200 * cols, H + 200 * len(rows)), (28, 30, 34)); q = ImageDraw.Draw(o)
for c in range(cols): q.text((L + 200 * c + 4, 2), f"{c * step}", font=font(18), fill="white")
for r, (label, frames) in enumerate(rows):
    q.text((8, H + 200 * r + 8), label, font=font(18), fill="white")
    for c in range(cols):
        if c * step < len(frames):
            d, f = frames[c * step]; o.paste(img(d, "side", f).resize((200, 200)), (L + 200 * c, H + 200 * r))
o.save(f"{OUT}_sheet.png"); print("wrote", OUT)
