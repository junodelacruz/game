"""Reads positions and colors from a reference sheet. Needs Python with Pillow.

List the drawings on the sheet, with their pixel boxes (left top right bottom):
    python measure_reference.py assets/<weapon>/reference.png
Trace one of them, row by row, and save an enlarged crop to look at:
    python measure_reference.py <image> --box 128 24 292 886 --step 14 \\
        --colors steel=#C9CDD5 shade=#798394 leather=#57433F --crop <scratch>/crop.png

Each traced row lists "color start-end"; runs under 3 pixels are left out. Use colors as painted: they can differ from
the hex labels on the sheet, and `ink` (the drawn outline) is added automatically.
"""

import argparse

from PIL import Image

PAPER = 235  # a pixel is background when every channel is at least this
INK = (18, 20, 32)
CELL = 2  # the drawing search looks at every second pixel


def is_paper(pixel):
    return min(pixel) >= PAPER


def find_drawings(image):
    """Boxes of connected non-paper areas, leaving out text and rules."""
    pixels = image.load()
    columns, rows = image.width // CELL, image.height // CELL
    seen, boxes = set(), []
    for start in ((c, r) for r in range(rows) for c in range(columns)):
        if start in seen or is_paper(pixels[start[0] * CELL, start[1] * CELL]):
            continue
        seen.add(start)
        stack, cells = [start], []
        while stack:
            c, r = stack.pop()
            cells.append((c, r))
            for near in ((c + 1, r), (c - 1, r), (c, r + 1), (c, r - 1)):
                inside = 0 <= near[0] < columns and 0 <= near[1] < rows
                if inside and near not in seen:
                    if not is_paper(pixels[near[0] * CELL, near[1] * CELL]):
                        seen.add(near)
                        stack.append(near)
        xs, ys = [c for c, _ in cells], [r for _, r in cells]
        box = [v * CELL for v in (min(xs), min(ys), max(xs) + 1, max(ys) + 1)]
        if min(box[2] - box[0], box[3] - box[1]) > image.height * 0.03:
            boxes.append(box)
    return sorted(boxes)


def trace(image, box, step, colors):
    pixels = image.load()
    left, top, right, bottom = box
    for y in range(top, bottom, step):
        runs = []
        for x in range(left, right):
            pixel = pixels[x, y]
            name = "" if is_paper(pixel) else min(
                colors, key=lambda n: sum((a - b) ** 2 for a, b in zip(pixel, colors[n]))
            )
            if runs and runs[-1][0] == name:
                runs[-1][2] = x
            else:
                runs.append([name, x, x])
        print(y, "  ".join(f"{n} {a}-{b}" for n, a, b in runs if n and b - a > 1))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("image")
    parser.add_argument("--box", type=int, nargs=4)
    parser.add_argument("--step", type=int, default=14)
    parser.add_argument("--colors", nargs="+", default=[], metavar="NAME=#RRGGBB")
    parser.add_argument("--crop", help="save the box at 4x to this file")
    args = parser.parse_args()

    image = Image.open(args.image).convert("RGB")
    if not args.box:
        print(f"Sheet: {image.width} x {image.height}")
        for box in find_drawings(image):
            middle = ((box[0] + box[2]) // 2, (box[1] + box[3]) // 2)
            print(box, "color at center: #%02X%02X%02X" % image.getpixel(middle))
        return
    colors = {"ink": INK}
    for entry in args.colors:
        name, value = entry.split("=")
        colors[name] = tuple(int(value[i : i + 2], 16) for i in (1, 3, 5))
    if args.crop:
        crop = image.crop(args.box)
        crop.resize((crop.width * 4, crop.height * 4)).save(args.crop)
    trace(image, args.box, args.step, colors)


if __name__ == "__main__":
    main()
