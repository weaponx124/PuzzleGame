#!/usr/bin/env python3
"""Textures for the Study's mini-games, in assets/textures/generated/ (re-run to tweak them).

workshop_original.png  - "Whitlock in his Workshop": the painting by the desk
workshop_copy.png      - the forger's copy, with the DIFFS below changed
note_piece_<0..3>.png  - the torn note, in four corners (TL, TR, BL, BR), transparent where torn
count_plate.png        - the owl / hourglass / teacup icons for the lockbox lid

DIFFS (u, v in 0..1 from the picture's top left, and a radius in u) is imported by
tools/gen_study.py to put the Spot parts on the copy, so keep the two in step by re-running both.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
from gen_textures import aged  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "textures", "generated")
HAND = os.path.join(ROOT, "assets", "fonts", "NothingYouCouldDo-Regular.ttf")
SERIF = os.path.join(ROOT, "assets", "fonts", "LibreBaskerville-Regular.ttf")

W, H = 1024, 768
INK = (52, 30, 22)

# What the forger got wrong: name -> (u, v, radius in u).
DIFFS = {
    "Moon": (0.17, 0.17, 0.07),
    "LampShade": (0.66, 0.52, 0.07),
    "CatTail": (0.31, 0.6, 0.065),
    "ClockHands": (0.84, 0.25, 0.075),
}

# The note, read across the four pieces once they're the right way up.
NOTE_LINES = [
    "My housekeeper keeps",
    "the town house. Ring",
    "4 2 7 1 and ask her",
    "for the hour of my",
    "great idea. The",
    "cuckoo always tells it.",
    "Set my door to that",
    "hour.          — W.",
]


def o(d, shape, box, fill, width=6, **kw):
    """A flat cartoon shape with a dark ink outline."""
    getattr(d, shape)(box, fill=fill, outline=INK, width=width, **kw)


def painting(copy):
    img = Image.new("RGB", (W, H), (236, 196, 132))
    d = ImageDraw.Draw(img)
    # Wall and floorboards.
    d.rectangle([0, 0, W, int(H * 0.62)], fill=(214, 150, 96))
    for x in range(0, W, 128):
        d.line([x, 0, x, int(H * 0.62)], fill=(196, 132, 82), width=4)
    d.rectangle([0, int(H * 0.62), W, H], fill=(150, 92, 52))
    for y in range(int(H * 0.62), H, 34):
        d.line([0, y, W, y], fill=(122, 72, 38), width=3)
    # Window with night sky (top left).
    o(d, "rectangle", [60, 50, 300, 290], (40, 52, 110), 10)
    for sx, sy in [(110, 230), (250, 90), (220, 220), (90, 90), (270, 170)]:
        d.ellipse([sx - 5, sy - 5, sx + 5, sy + 5], fill=(255, 240, 170))
    if not copy:  # the moon
        mx, my = int(DIFFS["Moon"][0] * W), int(DIFFS["Moon"][1] * H)
        d.ellipse([mx - 46, my - 46, mx + 46, my + 46], fill=(255, 236, 150))
        d.ellipse([mx - 20, my - 58, mx + 66, my + 30], fill=(40, 52, 110))
    d.line([180, 50, 180, 290], fill=INK, width=10)
    d.line([60, 170, 300, 170], fill=INK, width=10)
    # Shelf with books.
    o(d, "rectangle", [380, 140, 640, 158], (120, 70, 36), 5)
    bx = 392
    for i, c in enumerate([(170, 40, 40), (40, 90, 150), (60, 130, 70), (200, 150, 40), (110, 50, 120)]):
        h = 70 + (i * 13) % 30
        o(d, "rectangle", [bx, 140 - h, bx + 34, 140], c, 4)
        bx += 40
    # Gears on the wall.
    for gx, gy, r, c in [(480, 270, 52, (200, 160, 60)), (560, 320, 34, (170, 130, 50))]:
        pts = []
        for k in range(24):
            a = k * math.tau / 24
            rr = r if k % 2 == 0 else r * 0.8
            pts.append((gx + math.cos(a) * rr, gy + math.sin(a) * rr))
        o(d, "polygon", pts, c, 5)
        o(d, "ellipse", [gx - r * 0.3, gy - r * 0.3, gx + r * 0.3, gy + r * 0.3], (214, 150, 96), 4)
    # Wall clock (top right).
    cx, cy = int(DIFFS["ClockHands"][0] * W), int(DIFFS["ClockHands"][1] * H)
    o(d, "ellipse", [cx - 84, cy - 84, cx + 84, cy + 84], (120, 70, 36), 8)
    o(d, "ellipse", [cx - 66, cy - 66, cx + 66, cy + 66], (250, 240, 214), 5)
    for k in range(12):
        a = k * math.tau / 12
        d.line([cx + math.cos(a) * 52, cy + math.sin(a) * 52, cx + math.cos(a) * 60, cy + math.sin(a) * 60],
               fill=INK, width=5)
    hour, minute = (4, 0) if copy else (10, 10)
    ah = math.radians((hour % 12) * 30 + minute * 0.5 - 90)
    am = math.radians(minute * 6 - 90)
    d.line([cx, cy, cx + math.cos(ah) * 34, cy + math.sin(ah) * 34], fill=INK, width=9)
    d.line([cx, cy, cx + math.cos(am) * 52, cy + math.sin(am) * 52], fill=INK, width=6)
    d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=INK)
    # Workbench.
    o(d, "rectangle", [120, 520, 960, 560], (110, 62, 30), 7)
    for lx in (150, 900):
        o(d, "rectangle", [lx, 560, lx + 40, 740], (96, 54, 26), 6)
    # Desk lamp on the bench.
    lx, ly = int(DIFFS["LampShade"][0] * W), int(DIFFS["LampShade"][1] * H)
    o(d, "rectangle", [lx - 8, ly + 20, lx + 8, 520], (200, 160, 60), 4)
    o(d, "ellipse", [lx - 40, 506, lx + 40, 524], (200, 160, 60), 4)
    shade = (200, 50, 46) if copy else (50, 140, 80)
    o(d, "polygon", [(lx - 70, ly + 30), (lx + 70, ly + 30), (lx + 34, ly - 40), (lx - 34, ly - 40)], shade, 6)
    d.polygon([(lx - 60, ly + 34), (lx + 60, ly + 34), (lx + 140, 516), (lx - 140, 516)], fill=(255, 240, 160))
    # Inventor (a cheery figure in a waistcoat) at the right of the bench.
    fx = 800
    o(d, "rectangle", [fx - 60, 380, fx + 60, 520], (90, 50, 110), 6)  # coat
    o(d, "polygon", [(fx - 26, 380), (fx + 26, 380), (fx, 450)], (250, 240, 214), 4)  # shirt
    o(d, "ellipse", [fx - 50, 280, fx + 50, 380], (240, 200, 160), 6)  # head
    o(d, "ellipse", [fx - 40, 318, fx - 8, 342], (220, 230, 240), 4)  # goggles
    o(d, "ellipse", [fx + 8, 318, fx + 40, 342], (220, 230, 240), 4)
    o(d, "chord", [fx - 56, 258, fx + 56, 330], (230, 230, 230), 5, start=180, end=360)  # white hair
    d.arc([fx - 20, 346, fx + 20, 368], 10, 170, fill=INK, width=5)  # smile
    # Cat sitting on the bench, tail curling (left).
    kx = 260
    o(d, "ellipse", [kx - 50, 430, kx + 50, 520], (70, 70, 80), 6)  # body
    o(d, "ellipse", [kx - 36, 370, kx + 36, 438], (70, 70, 80), 6)  # head
    o(d, "polygon", [(kx - 32, 392), (kx - 26, 350), (kx - 6, 378)], (70, 70, 80), 5)
    o(d, "polygon", [(kx + 32, 392), (kx + 26, 350), (kx + 6, 378)], (70, 70, 80), 5)
    d.ellipse([kx - 20, 394, kx - 8, 408], fill=(240, 220, 80))
    d.ellipse([kx + 8, 394, kx + 20, 408], fill=(240, 220, 80))
    if not copy:
        tx, ty = int(DIFFS["CatTail"][0] * W), int(DIFFS["CatTail"][1] * H)
        d.arc([tx - 30, ty - 50, tx + 50, ty + 40], 200, 90, fill=INK, width=20)
        d.arc([tx - 30, ty - 50, tx + 50, ty + 40], 200, 90, fill=(70, 70, 80), width=10)
    # A little gadget on the bench between them.
    o(d, "rectangle", [430, 460, 560, 520], (180, 120, 60), 6)
    o(d, "ellipse", [460, 420, 530, 470], (200, 160, 60), 6)
    d.line([495, 420, 495, 380], fill=INK, width=6)
    o(d, "ellipse", [482, 366, 508, 392], (230, 80, 60), 4)
    # Painterly softening and a varnish tint.
    img = img.filter(ImageFilter.GaussianBlur(1.0))
    tint = Image.new("RGB", img.size, (255, 226, 170))
    img = Image.blend(img, tint, 0.08)
    return img


def note_pieces():
    size = 1024
    base = aged(size, (232, 218, 182), 77, edge=0.3, spots=30)
    d = ImageDraw.Draw(base)
    font = ImageFont.truetype(HAND, 62)
    y = 90
    for line in NOTE_LINES:
        d.text((90, y), line, font=font, fill=(40, 26, 20))
        y += 104
    rng = random.Random(9)
    # Jagged tear lines through the middle, plus a ragged outer edge.
    def jag(n, amp):
        return [rng.uniform(-amp, amp) for _ in range(n + 1)]
    vx = jag(32, 18)
    hy = jag(32, 18)
    mask_full = Image.new("L", (size, size), 0)
    md = ImageDraw.Draw(mask_full)
    edge = [(i / 32 * size, 14 + rng.uniform(0, 16)) for i in range(33)]
    edge += [(size - 14 - rng.uniform(0, 16), i / 32 * size) for i in range(33)]
    edge += [((32 - i) / 32 * size, size - 14 - rng.uniform(0, 16)) for i in range(33)]
    edge += [(14 + rng.uniform(0, 16), (32 - i) / 32 * size) for i in range(33)]
    md.polygon(edge, fill=255)
    half = size // 2
    pieces = []
    for py in range(2):
        for px in range(2):
            m = Image.new("L", (size, size), 0)
            mdd = ImageDraw.Draw(m)
            # Region bounded by the jagged centre lines.
            xs = [half + vx[i] for i in range(33)]
            ys = [half + hy[i] for i in range(33)]
            pts = []
            if px == 0:
                left = [(0, i / 32 * size) for i in range(33)]
                right = [(xs[i] - 3, i / 32 * size) for i in range(33)]
            else:
                left = [(xs[i] + 3, i / 32 * size) for i in range(33)]
                right = [(size, i / 32 * size) for i in range(33)]
            pts = left + list(reversed(right))
            mdd.polygon(pts, fill=255)
            hm = Image.new("L", (size, size), 0)
            hd = ImageDraw.Draw(hm)
            if py == 0:
                hpts = [(i / 32 * size, 0) for i in range(33)] + [((32 - i) / 32 * size, ys[32 - i] - 3) for i in range(33)]
            else:
                hpts = [(i / 32 * size, ys[i] + 3) for i in range(33)] + [((32 - i) / 32 * size, size) for i in range(33)]
            hd.polygon(hpts, fill=255)
            from PIL import ImageChops
            m = ImageChops.multiply(ImageChops.multiply(m, hm), mask_full)
            rgba = base.convert("RGBA")
            rgba.putalpha(m)
            crop = rgba.crop((px * half, py * half, px * half + half, py * half + half))
            pieces.append(crop)
    return pieces


def icon(d, kind, cx, cy, s, fill):
    if kind == "owl":
        d.ellipse([cx - s * 0.32, cy - s * 0.2, cx + s * 0.32, cy + s * 0.5], fill=fill)
        d.ellipse([cx - s * 0.3, cy - s * 0.5, cx + s * 0.3, cy + s * 0.05], fill=fill)
        d.polygon([(cx - s * 0.3, cy - s * 0.3), (cx - s * 0.26, cy - s * 0.6), (cx - s * 0.1, cy - s * 0.42)], fill=fill)
        d.polygon([(cx + s * 0.3, cy - s * 0.3), (cx + s * 0.26, cy - s * 0.6), (cx + s * 0.1, cy - s * 0.42)], fill=fill)
        for ex in (-0.13, 0.13):
            d.ellipse([cx + s * (ex - 0.1), cy - s * 0.32, cx + s * (ex + 0.1), cy - s * 0.12], fill=(30, 22, 16))
            d.ellipse([cx + s * (ex - 0.04), cy - s * 0.26, cx + s * (ex + 0.04), cy - s * 0.18], fill=fill)
    elif kind == "hourglass":
        d.rectangle([cx - s * 0.32, cy - s * 0.5, cx + s * 0.32, cy - s * 0.42], fill=fill)
        d.rectangle([cx - s * 0.32, cy + s * 0.42, cx + s * 0.32, cy + s * 0.5], fill=fill)
        d.polygon([(cx - s * 0.24, cy - s * 0.42), (cx + s * 0.24, cy - s * 0.42), (cx, cy)], fill=fill)
        d.polygon([(cx - s * 0.24, cy + s * 0.42), (cx + s * 0.24, cy + s * 0.42), (cx, cy)], fill=fill)
    elif kind == "teacup":
        d.chord([cx - s * 0.36, cy - s * 0.5, cx + s * 0.28, cy + s * 0.25], 0, 180, fill=fill)
        d.arc([cx + s * 0.12, cy - s * 0.2, cx + s * 0.46, cy + s * 0.08], 270, 90, fill=fill, width=max(3, int(s * 0.08)))
        d.ellipse([cx - s * 0.48, cy + s * 0.22, cx + s * 0.4, cy + s * 0.36], fill=fill)
        for k in range(3):
            x = cx - s * 0.16 + k * s * 0.14
            d.arc([x - s * 0.06, cy - s * 0.62, x + s * 0.06, cy - s * 0.34], 90, 270, fill=fill, width=max(2, int(s * 0.04)))


COUNT_ICONS = ["owl", "hourglass", "teacup"]


def count_plate():
    img = Image.new("RGB", (768, 366), (34, 26, 22))
    d = ImageDraw.Draw(img)
    d.rectangle([8, 8, 759, 357], outline=(222, 178, 74), width=8)
    font = ImageFont.truetype(SERIF, 34)
    for i, k in enumerate(COUNT_ICONS):
        cx = 128 + i * 256
        icon(d, k, cx, 160, 200, (232, 196, 100))
        d.text((cx, 310), "How many?", font=font, fill=(200, 160, 80), anchor="mm")
        if i:
            d.line([i * 256, 40, i * 256, 326], fill=(150, 116, 60), width=4)
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    painting(False).save(os.path.join(OUT, "workshop_original.png"))
    painting(True).save(os.path.join(OUT, "workshop_copy.png"))
    for i, p in enumerate(note_pieces()):
        p.save(os.path.join(OUT, f"note_piece_{i}.png"))
    count_plate().save(os.path.join(OUT, "count_plate.png"))
    print("ok")


if __name__ == "__main__":
    main()
