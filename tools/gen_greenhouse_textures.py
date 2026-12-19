#!/usr/bin/env python3
"""Generate the Greenhouse's puzzle textures in assets/textures/generated/ (re-run to tweak them).

planting_plan.png - Lord Whitlock's watercolour plan of the flower clock, pinned over the potting
                    bench (the flower clock's huddle hint). Three rings of flowers, painted, not
                    named: outer morning glory (purple trumpets), middle marigold (orange), inner
                    water lily (white on a pad). Players match the paintings to the plants in the
                    room, whose labels give the opening hours. Keep in step with the clock's code
                    in tools/gen_greenhouse.py (outer V, middle IX, inner VII).
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
from gen_textures import aged  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "textures", "generated")
SERIF = os.path.join(ROOT, "assets", "fonts", "LibreBaskerville-Regular.ttf")
HAND = os.path.join(ROOT, "assets", "fonts", "NothingYouCouldDo-Regular.ttf")
INK = (60, 42, 26)


def glory(d, x, y, s):
    """A morning glory trumpet seen face on: purple disc, pale throat, five star seams."""
    d.ellipse([x - s, y - s, x + s, y + s], fill=(118, 58, 190), outline=(70, 30, 120), width=2)
    for k in range(5):
        a = k * math.tau / 5 - math.pi / 2
        d.line([x, y, x + math.cos(a) * s * 0.95, y + math.sin(a) * s * 0.95], fill=(190, 150, 235), width=2)
    d.ellipse([x - s * 0.32, y - s * 0.32, x + s * 0.32, y + s * 0.32], fill=(250, 245, 215))


def marigold(d, x, y, s):
    """A pot marigold: a ring of orange petals round a darker eye."""
    for k in range(12):
        a = k * math.tau / 12
        px, py = x + math.cos(a) * s * 0.6, y + math.sin(a) * s * 0.6
        d.ellipse([px - s * 0.42, py - s * 0.42, px + s * 0.42, py + s * 0.42], fill=(245, 140, 20),
                  outline=(200, 95, 10))
    d.ellipse([x - s * 0.38, y - s * 0.38, x + s * 0.38, y + s * 0.38], fill=(160, 80, 15))


def lily(d, x, y, s):
    """A white water lily sitting on its green pad."""
    d.pieslice([x - s * 1.15, y - s * 0.75, x + s * 1.15, y + s * 1.05], 300, 240, fill=(60, 120, 50),
               outline=(35, 80, 30))
    for k in range(8):
        a = k * math.tau / 8
        px, py = x + math.cos(a) * s * 0.45, y - s * 0.1 + math.sin(a) * s * 0.3
        d.ellipse([px - s * 0.38, py - s * 0.2, px + s * 0.38, py + s * 0.2], fill=(250, 248, 240),
                  outline=(190, 185, 175))
    d.ellipse([x - s * 0.18, y - s * 0.28, x + s * 0.18, y + 0.08 * s], fill=(240, 200, 60))


def plan(w=1280, h=900):
    img = aged(w, (232, 220, 188), 31).crop((0, 0, w, h))
    d = ImageDraw.Draw(img)
    d.rectangle([22, 22, w - 23, h - 23], outline=INK, width=3)
    title = ImageFont.truetype(SERIF, 52)
    small = ImageFont.truetype(SERIF, 26)
    hand = ImageFont.truetype(HAND, 40)

    def centred(xy, text, font, fill=INK):
        l, t, r, b = d.textbbox((0, 0), text, font=font)
        d.text((xy[0] - (r - l) / 2 - l, xy[1] - (b - t) / 2 - t), text, font=font, fill=fill)

    centred((w / 2, 78), "PLANTING PLAN  ·  THE CLOCK BED", title)
    cx, cy = w / 2, 490
    radii = [330, 235, 140]
    # Soil rings, pencil circles between them.
    for r, col in zip(radii, [(150, 115, 80), (160, 122, 86), (150, 115, 80)]):
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=col, outline=INK, width=3)
    d.ellipse([cx - 45, cy - 45, cx + 45, cy + 45], fill=(120, 120, 115), outline=INK, width=3)  # the dial post
    painters = [glory, marigold, lily]
    for ring, (paint, r_out) in enumerate(zip(painters, radii)):
        r_in = radii[ring + 1] if ring + 1 < len(radii) else 45
        rm = (r_out + r_in) / 2
        n = [16, 11, 6][ring]
        for k in range(n):
            a = k * math.tau / n + ring * 0.3
            paint(d, cx + math.cos(a) * rm, cy + math.sin(a) * rm, [34, 30, 30][ring])
    centred((w / 2, h - 62), "Each ring to the hour its own flower wakes.   — W.", hand)
    img = img.filter(ImageFilter.SMOOTH)
    img.save(os.path.join(OUT, "planting_plan.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    plan()
    print("ok")
