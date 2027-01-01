"""Variants or views side by side, one row each, one column for each frame.
Run: python compare_sheet.py <out.png or out.gif> [--views game,side] "label=<frames folder>" ...
A frames folder is what stills.py or render.py wrote (renders/frames_<name>). A .png shows every frame the folders
share; a .gif plays them side by side, to compare speed and timing. A GIF is refused unless every row's .blend passed
check_style.py; --approved names a row that is the animation already in the game, which is not asked."""
import argparse, os, re
from PIL import Image, ImageDraw, ImageFont
import gate

CELL, LABEL, HEADER = 300, 190, 30
BACKGROUND = (28, 30, 34)


def common_frames(folders, views):
    """The frames every folder has for every view."""
    found = None
    for folder in folders:
        for view in views:
            here = {int(m.group(1)) for n in os.listdir(folder) if (m := re.fullmatch(rf"{view}_(\d+)\.png", n))}
            found = here if found is None else found & here
    if not found: raise SystemExit(f"no frame is in every folder for views {', '.join(views)}")
    return sorted(found)


def font(size):
    try: return ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", size)
    except OSError: return ImageFont.load_default(size)


def sheet(rows, frames, header=True):
    """rows = [(label, folder, view)]."""
    top = HEADER if header else 0
    out = Image.new("RGB", (LABEL + CELL * len(frames), top + CELL * len(rows)), BACKGROUND)
    draw = ImageDraw.Draw(out)
    for r, (label, folder, view) in enumerate(rows):
        draw.text((8, top + r * CELL + 8), f"{label}\n{view}", font=font(20), fill="white")
        for c, f in enumerate(frames):
            image = Image.open(os.path.join(folder, f"{view}_{f:03d}.png")).convert("RGB").resize((CELL, CELL))
            out.paste(image, (LABEL + c * CELL, top + r * CELL))
    if header:
        for c, f in enumerate(frames): draw.text((LABEL + c * CELL + 8, 2), f"Frame {f}", font=font(20), fill="white")
    return out


def main(argv=None):
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("out"); a.add_argument("folders", nargs="+", help="label=folder")
    a.add_argument("--views", default="game")
    a.add_argument("--fps", type=float, default=30, help="GIF only: frames a second in the game")
    a.add_argument("--approved", action="append", default=[], help="GIF only: a label that is already in the game")
    args = a.parse_args(argv)
    views = args.views.split(",")
    named = [x.split("=", 1) for x in args.folders]
    rows = [(label, folder, view) for label, folder in named for view in views]
    if args.out.endswith(".gif"): gate.require_frames(*[folder for label, folder in named if label not in args.approved])
    frames = common_frames([folder for _, folder in named], views)
    if args.out.endswith(".gif"):
        images = [sheet(rows, [f], header=False) for f in frames]
        step = frames[1] - frames[0] if len(frames) > 1 else 1
        images[0].save(args.out, save_all=True, append_images=images[1:], loop=0, duration=round(step * 100 / args.fps) * 10)
    else:
        sheet(rows, frames).save(args.out)


if __name__ == "__main__":
    main()
