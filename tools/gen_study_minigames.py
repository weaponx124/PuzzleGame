#!/usr/bin/env python3
"""Textures for the Study's mini-games, in assets/textures/generated/ (re-run to tweak them).

workshop_original.png  - "Whitlock in his Workshop": the painting by the desk
workshop_copy.png      - the forger's copy, with the DIFFS below changed
note_piece_<0..3>.png  - the torn note, in four corners (TL, TR, BL, BR), transparent where torn
count_plate.png        - the owl / hourglass / teacup icons for the lockbox lid
mouseways.png          - "The Mouse-ways": a plan of the tunnels in the walls, its junctions and levers
switchboard.png        - Whitlock's Exchange: patch cords tangled from picture plates to numbered jacks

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
    "the town house. Dial",
    "her by name: P-E-L-L,",
    "and ask her for the",
    "hour of my great idea.",
    "The cuckoo tells it.",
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


    elif kind == "cog":
        teeth = 8
        pts = []
        for k in range(teeth * 2):
            a = math.pi * k / teeth
            r = s * (0.48 if k % 2 == 0 else 0.36)
            for da in (-0.17, 0.17):
                pts.append((cx + math.cos(a + da) * r, cy + math.sin(a + da) * r))
        d.polygon(pts, fill=fill)
        d.ellipse([cx - s * 0.13, cy - s * 0.13, cx + s * 0.13, cy + s * 0.13], fill=(30, 22, 16))
    elif kind == "bulb":
        d.ellipse([cx - s * 0.3, cy - s * 0.52, cx + s * 0.3, cy + s * 0.1], fill=fill)
        d.polygon([(cx - s * 0.2, cy), (cx + s * 0.2, cy), (cx + s * 0.13, cy + s * 0.24),
                   (cx - s * 0.13, cy + s * 0.24)], fill=fill)
        for k in range(3):
            y = cy + s * (0.27 + k * 0.08)
            d.rectangle([cx - s * 0.13, y, cx + s * 0.13, y + s * 0.05], fill=fill)
        d.line([cx - s * 0.08, cy - s * 0.1, cx, cy - s * 0.24, cx + s * 0.08, cy - s * 0.1], fill=(30, 22, 16),
               width=max(2, int(s * 0.04)))
    elif kind == "kettle":
        d.chord([cx - s * 0.4, cy - s * 0.3, cx + s * 0.4, cy + s * 0.62], 180, 360, fill=fill)
        d.rectangle([cx - s * 0.4, cy + s * 0.15, cx + s * 0.4, cy + s * 0.4], fill=fill)
        d.polygon([(cx + s * 0.32, cy + s * 0.2), (cx + s * 0.62, cy - s * 0.12), (cx + s * 0.66, cy - s * 0.06),
                   (cx + s * 0.4, cy + s * 0.34)], fill=fill)
        d.arc([cx - s * 0.28, cy - s * 0.62, cx + s * 0.28, cy - s * 0.02], 180, 360, fill=fill,
              width=max(3, int(s * 0.07)))
        d.ellipse([cx - s * 0.07, cy - s * 0.22, cx + s * 0.07, cy - s * 0.1], fill=fill)


# The lockbox lid asks for these three, in this order; the switchboard connects each to a digit.
COUNT_ICONS = ["owl", "hourglass", "teacup"]
# Switchboard: picture plates along the top (left to right), numbered jacks along the bottom, and
# which jack each picture's cord runs to. Owl 6, hourglass 2, teacup 9: the lockbox code 6-2-9
# (on purpose not the number of owls, hourglasses and teacups round the room).
SB_TOP = ["cog", "owl", "kettle", "teacup", "bulb", "hourglass"]
SB_BOTTOM = [5, 9, 1, 6, 2, 8]
SB_LINKS = {"cog": 1, "owl": 6, "kettle": 8, "teacup": 9, "bulb": 5, "hourglass": 2}
SB_W, SB_H = 1600, 1066


def count_plate():
    img = Image.new("RGB", (768, 366), (34, 26, 22))
    d = ImageDraw.Draw(img)
    d.rectangle([8, 8, 759, 357], outline=(222, 178, 74), width=8)
    small = ImageFont.truetype(SERIF, 26)
    for i, k in enumerate(COUNT_ICONS):
        cx = 128 + i * 256
        gold = (232, 196, 100)
        icon(d, k, cx, 128, 140, gold)
        # A patch cord hangs from each picture down to its plug, like the switchboard's.
        cord = [(cx + 9 * math.sin(2 * math.pi * t / 24), 204 + t * 2.2) for t in range(25)]
        d.line(cord, fill=gold, width=6, joint="curve")
        d.rounded_rectangle([cx - 11, 256, cx + 11, 278], radius=4, fill=gold)
        d.rectangle([cx - 4, 278, cx + 4, 290], fill=gold)
        d.text((cx, 322), "Put me through", font=small, fill=(200, 160, 80), anchor="mm")
        if i:
            d.line([i * 256, 40, i * 256, 326], fill=(150, 116, 60), width=4)
    return img


def _bezier(p0, p1, p2, p3, n=90):
    pts = []
    for k in range(n + 1):
        t = k / n
        u = 1 - t
        pts.append((u ** 3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0],
                    u ** 3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1]))
    return pts


SB_SEED = 267


def sb_layout():
    face = [60, 150, SB_W - 60, SB_H - 50]
    n = len(SB_TOP)
    gap = (face[2] - face[0]) / n
    top_y, bot_y = 360, SB_H - 190
    tops = [(face[0] + gap * (i + 0.5), top_y) for i in range(n)]
    bots = [(face[0] + gap * (i + 0.5), bot_y) for i in range(n)]
    return face, tops, bots


def _catmull(pts, first, last, per=24):
    """A Catmull-Rom spline through pts; `first`/`last` are phantom points that set the end tangents."""
    q = [first] + list(pts) + [last]
    out = []
    for k in range(1, len(q) - 2):
        p0, p1, p2, p3 = q[k - 1], q[k], q[k + 1], q[k + 2]
        for n in range(per):
            t = n / per
            out.append(tuple(0.5 * ((2 * p1[c]) + (-p0[c] + p2[c]) * t + (2 * p0[c] - 5 * p1[c] + 4 * p2[c] - p3[c]) * t * t
                                    + (-p0[c] + 3 * p1[c] - 3 * p2[c] + p3[c]) * t ** 3) for c in (0, 1)))
    out.append(pts[-1])
    return out


def _resample(pts, step=8.0):
    out = [pts[0]]
    carry = 0.0
    for a, b in zip(pts, pts[1:]):
        seg = math.dist(a, b)
        pos = step - carry
        while pos <= seg:
            t = pos / seg
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
            pos += step
        carry = (carry + seg) % step
    out.append(pts[-1])
    return out


def sb_cords(seed, face, tops, bots):
    """One point list per picture plate: a smooth cord down from its plug, wandering across the
    board through a random waypoint, and up into its jack."""
    rng = random.Random(seed)
    top_y, bot_y = tops[0][1], bots[0][1]
    span = bot_y - top_y
    cords = []
    for i, kind in enumerate(SB_TOP):
        a, b = tops[i], bots[SB_BOTTOM.index(SB_LINKS[kind])]
        way = [(a[0], a[1] + 30)]
        way.append((rng.uniform(face[0] + 120, face[2] - 120), top_y + span * 0.5 + rng.uniform(-90, 90)))
        way.append((b[0], b[1] - 30))
        # Phantoms straight above the plug and below the jack: the cord leaves and arrives vertically.
        cords.append(_resample(_catmull(way, (a[0], a[1] - 260), (b[0], b[1] + 260))))
    return cords


def _segs_cross(p1, p2, p3, p4):
    def ccw(a, b, c):
        return (c[1] - a[1]) * (b[0] - a[0]) > (b[1] - a[1]) * (c[0] - a[0])
    return ccw(p1, p3, p4) != ccw(p2, p3, p4) and ccw(p1, p2, p3) != ccw(p1, p2, p4)


def sb_cords_ok(cords):
    """Returns the number of crossings, or -1 if the tangle is unfair: two cords closer than a cord's
    width for a stretch, a cord crossing itself, or a hairpin turn."""
    for c in cords:
        for k in range(5, len(c) - 5):
            # Turn radius through three points 40 px apart along the cord: under 30 px is a kink.
            p, q, r = c[k - 5], c[k], c[k + 5]
            area2 = abs((q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0]))
            if area2 > 1e-6 and math.dist(p, q) * math.dist(q, r) * math.dist(p, r) / (2 * area2) < 30:
                return -1
        for k in range(1, len(c)):
            for m in range(k + 3, len(c)):
                if _segs_cross(c[k - 1], c[k], c[m - 1], c[m]):
                    return -1
    crossings = 0
    for i in range(len(cords)):
        for j in range(i + 1, len(cords)):
            a, b = cords[i], cords[j]
            close = 0  # samples of a within 45 px of b while running the same way as it
            for k in range(1, len(a), 2):
                m = min(range(1, len(b)), key=lambda m: math.dist(a[k], b[m]))
                if math.dist(a[k], b[m]) < 45:
                    da = (a[k][0] - a[k - 1][0], a[k][1] - a[k - 1][1])
                    db = (b[m][0] - b[m - 1][0], b[m][1] - b[m - 1][1])
                    cosv = abs(da[0] * db[0] + da[1] * db[1]) / (math.hypot(*da) * math.hypot(*db) + 1e-9)
                    if cosv > 0.8:
                        close += 1
            if close > 7:  # a shallow crossing is fine; running alongside for ~100 px is not
                return -1
            for k in range(1, len(a)):
                for m in range(1, len(b)):
                    if _segs_cross(a[k - 1], a[k], b[m - 1], b[m]):
                        crossings += 1
    return crossings


def switchboard():
    """A wall-mounted switchboard: six picture plates on top, six numbered jacks below, and six
    identical cloth patch cords tangled between them. Follow each cord by eye."""
    rng = random.Random(7)
    img = aged(Image.new("RGB", (SB_W, SB_H), (92, 54, 34)), seed=11, strength=0.25) if False else \
        Image.new("RGB", (SB_W, SB_H), (92, 54, 34))
    d = ImageDraw.Draw(img)
    # Panel: polished mahogany with a black enamel face.
    d.rectangle([0, 0, SB_W, SB_H], fill=(86, 46, 28))
    for y in range(0, SB_H, 6):
        d.line([0, y, SB_W, y + rng.randint(-3, 3)], fill=(96 + rng.randint(-8, 8), 54, 32), width=3)
    face, tops, bots = sb_layout()
    d.rounded_rectangle(face, radius=26, fill=(30, 26, 24), outline=(214, 170, 82), width=10)
    head = ImageFont.truetype(SERIF, 62)
    d.text((SB_W / 2, 80), "WHITLOCK EXCHANGE", font=head, fill=(236, 200, 112), anchor="mm")
    num = ImageFont.truetype(SERIF, 78)
    n = len(SB_TOP)
    # Picture plates and jacks.
    for (x, y), kind in zip(tops, SB_TOP):
        d.rounded_rectangle([x - 92, 180, x + 92, 300], radius=14, fill=(236, 214, 160), outline=(150, 110, 52), width=5)
        icon(d, kind, x, 240, 104, (70, 44, 26))
    for (x, y), digit in zip(bots, SB_BOTTOM):
        d.rounded_rectangle([x - 70, y + 50, x + 70, y + 160], radius=14, fill=(236, 214, 160), outline=(150, 110, 52),
                            width=5)
        d.text((x, y + 106), str(digit), font=num, fill=(70, 44, 26), anchor="mm")
    for x, y in tops + bots:
        d.ellipse([x - 30, y - 30, x + 30, y + 30], fill=(214, 170, 82), outline=(120, 86, 36), width=4)
        d.ellipse([x - 15, y - 15, x + 15, y + 15], fill=(16, 12, 10))
    # Cords: all the same faded cloth, so only tracing tells them apart. SB_SEED was picked (by
    # sb_cords_ok) for lots of crossings but no stretch where two cords run along each other and no
    # cord doubling back: tricky to follow, never ambiguous.
    cords = sb_cords(SB_SEED, face, tops, bots)
    order = list(range(n))
    random.Random(SB_SEED).shuffle(order)
    for i in order:
        pts = cords[i]
        d.line(pts, fill=(20, 14, 10), width=30, joint="curve")
        d.line(pts, fill=(150, 112, 74), width=20, joint="curve")
        d.line([(x - 3, y - 4) for x, y in pts], fill=(196, 160, 112), width=6, joint="curve")
        for end in (pts[0], pts[-1]):  # the brass plug
            d.ellipse([end[0] - 20, end[1] - 20, end[0] + 20, end[1] + 20], fill=(196, 152, 66),
                      outline=(90, 62, 24), width=4)
    return img


# The mouse-ways, in room coordinates (x east, z south; metres). Kept in step with the MouseWays
# markers and MouseRun graph in tools/gen_study.py.
MW_POINTS = {
    "Nest": (-1.6, -2.5), "A": (0.0, -2.5), "Trap": (1.2, -2.5), "B": (0.0, 0.0), "Fire": (-1.3, 2.25),
    "C": (2.0, 0.3), "Pinboard": (3.0, -0.55), "Vent": (3.0, 0.95),
}
# Junction -> (lever up, lever down). Solution: A down, B up, C down.
MW_GRAPH = {"A": ("Trap", "B"), "B": ("C", "Fire"), "C": ("Pinboard", "Vent")}


def mouseways():
    """Whitlock's blueprint of the tunnels in the study walls: where the mouse goes from its nest,
    and which way each junction's lever sends it. Blue paper, white ink."""
    w, h = 1200, 900
    img = Image.new("RGB", (w, h), (34, 78, 140))
    d = ImageDraw.Draw(img)
    for x in range(0, w, 40):
        d.line([x, 0, x, h], fill=(44, 90, 152), width=1)
    for y in range(0, h, 40):
        d.line([0, y, w, y], fill=(44, 90, 152), width=1)
    ink = (236, 242, 250)
    faint = (150, 184, 222)
    title = ImageFont.truetype(SERIF, 52)
    small = ImageFont.truetype(SERIF, 30)
    hand = ImageFont.truetype(HAND, 40)
    d.text((w / 2, 52), "THE MOUSE-WAYS OF THE STUDY", font=title, fill=ink, anchor="mm")
    ox, oy, sc = 210, 140, 130  # room x=-3..3 -> 210..990, z=-2.5..2.5 -> 140..790
    def P(name_or_xz):
        x, z = MW_POINTS[name_or_xz] if isinstance(name_or_xz, str) else name_or_xz
        return (ox + (x + 3.0) * sc, oy + (z + 2.5) * sc)
    # The room's walls (double lines) and its furniture, faintly, to find your way.
    x0, y0 = P((-3.0, -2.5))
    x1, y1 = P((3.0, 2.5))
    for k in (0, 14):
        d.rectangle([x0 - k, y0 - k, x1 + k, y1 + k], outline=ink, width=3)
    d.text(((x0 + x1) / 2, y0 - 34), "north wall", font=small, fill=faint, anchor="mm")
    d.rectangle([*P((-0.83, -2.32)), *P((0.83, -1.48))], outline=faint, width=3)
    d.text(P((0.45, -1.9)), "desk", font=small, fill=faint, anchor="mm")
    d.rectangle([*P((-2.0, 2.1)), *P((-0.6, 2.5))], outline=faint, width=3)
    fx_, fy_ = P((-1.3, 1.95))
    d.text((fx_ - 16, fy_), "fireplace", font=small, fill=faint, anchor="rm")
    gx, gy = P((2.4, -1.5))
    d.ellipse([gx - 45, gy - 45, gx + 45, gy + 45], outline=faint, width=3)
    d.text((gx - 58, gy), "globe", font=small, fill=faint, anchor="rm")
    # The tunnels: thick dashed ink, along walls and under the floor.
    def tunnel(a, b, via=None):
        pts = [P(a)] + ([P(v) for v in via] if via else []) + [P(b)]
        for p0, p1 in zip(pts, pts[1:]):
            length = math.dist(p0, p1)
            n = max(1, int(length / 26))
            for k in range(0, n, 2):
                t0, t1 = k / n, min(1.0, (k + 1.2) / n)
                d.line([p0[0] + (p1[0] - p0[0]) * t0, p0[1] + (p1[1] - p0[1]) * t0,
                        p0[0] + (p1[0] - p0[0]) * t1, p0[1] + (p1[1] - p0[1]) * t1], fill=ink, width=9)
    tunnel("Nest", "A")
    tunnel("A", "Trap")
    tunnel("A", "B")
    tunnel("B", "Fire", via=[(-1.3, 0.0)])
    tunnel("B", "C", via=[(2.0, 0.0)])
    tunnel("C", "Pinboard", via=[(2.0, -0.55)])
    tunnel("C", "Vent", via=[(2.0, 0.95)])
    # Ends, with little pictures and names.
    def end(name, label, pos):
        x, y = P(name)
        d.ellipse([x - 16, y - 16, x + 16, y + 16], fill=ink)
        d.text(pos, label, font=hand, fill=ink, anchor="mm")
    nx, ny = P("Nest")
    d.ellipse([nx - 24, ny - 24, nx + 24, ny + 24], outline=ink, width=6)
    d.text((nx - 20, ny + 52), "the nest", font=hand, fill=ink, anchor="mm")
    end("Trap", "mousetrap!", (P("Trap")[0] + 45, P("Trap")[1] + 46))
    end("Fire", "the grate (hot!)", (P("Fire")[0] + 140, P("Fire")[1] - 30))
    end("Pinboard", "pinboard", (P("Pinboard")[0] - 80, P("Pinboard")[1] - 34))
    end("Vent", "vent", (P("Vent")[0] - 60, P("Vent")[1] + 40))
    # Junctions: a lettered ring, and UP / DOWN on the branch each lever position takes.
    lab = ImageFont.truetype(SERIF, 34)
    for j, (up, down) in MW_GRAPH.items():
        x, y = P(j)
        d.ellipse([x - 28, y - 28, x + 28, y + 28], fill=(34, 78, 140), outline=ink, width=6)
        d.text((x, y), j, font=lab, fill=ink, anchor="mm")
        for target, word in ((up, "UP"), (down, "DOWN")):
            # The first bend of that branch from the junction.
            nxt = {"Trap": "Trap", "B": "B", "C": (2.0, 0.0), "Fire": (-1.3, 0.0), "Pinboard": (2.0, -0.55),
                   "Vent": (2.0, 0.95)}[target]
            tx, ty = P(nxt)
            ux, uy = tx - x, ty - y
            ln = math.hypot(ux, uy)
            lx, ly = x + ux / ln * 70, y + uy / ln * 70
            # Sit the word beside the line, not on it.
            if abs(uy) > abs(ux):  # an up/down branch: the word to its side, clear of the line
                side = -uy / ln
                d.text((x + side * 22, ly), word, font=small, fill=(255, 220, 120),
                       anchor="lm" if side > 0 else "rm")
            else:
                px_, py_ = -uy / ln * 30, ux / ln * 30
                d.text((lx + px_, ly + py_), word, font=small, fill=(255, 220, 120), anchor="mm")
    d.text((w - 40, h - 26), "Set the levers by the nest, then wind her up.  — W.", font=hand, fill=ink,
           anchor="rs")
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    painting(False).save(os.path.join(OUT, "workshop_original.png"))
    painting(True).save(os.path.join(OUT, "workshop_copy.png"))
    for i, p in enumerate(note_pieces()):
        p.save(os.path.join(OUT, f"note_piece_{i}.png"))
    count_plate().save(os.path.join(OUT, "count_plate.png"))
    switchboard().save(os.path.join(OUT, "switchboard.png"))
    mouseways().save(os.path.join(OUT, "mouseways.png"))
    print("ok")


if __name__ == "__main__":
    main()
