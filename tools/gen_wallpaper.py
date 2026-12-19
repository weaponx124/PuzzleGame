#!/usr/bin/env python3
"""Draws the Study's wallpaper: soft olive stripes with a small gold diamond motif, tileable.
    python3 tools/gen_wallpaper.py  ->  assets/textures/generated/wallpaper_study.png"""
import os

from PIL import Image, ImageDraw, ImageFilter

S = 512
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures", "generated", "wallpaper_study.png")
BASE = (150, 160, 118)
STRIPE = (136, 148, 106)
PIN = (122, 134, 94)
GOLD = (196, 176, 112)

img = Image.new("RGB", (S, S), BASE)
d = ImageDraw.Draw(img)
# Two broad stripes per tile, each edged by a thin pinstripe.
for x0 in (0, S // 2):
    d.rectangle([x0 + 40, 0, x0 + 216, S], fill=STRIPE)
    d.rectangle([x0 + 34, 0, x0 + 37, S], fill=PIN)
    d.rectangle([x0 + 219, 0, x0 + 222, S], fill=PIN)


def motif(cx, cy):
    r = 22
    d.polygon([(cx, cy - r), (cx + r * 0.6, cy), (cx, cy + r), (cx - r * 0.6, cy)], fill=GOLD)
    d.polygon([(cx, cy - 10), (cx + 6, cy), (cx, cy + 10), (cx - 6, cy)], fill=STRIPE)
    for dx, dy in ((0, -34), (0, 34)):
        d.ellipse([cx + dx - 4, cy + dy - 4, cx + dx + 4, cy + dy + 4], fill=GOLD)


# Motifs down the middle of each stripe, staggered, wrapping so the tile repeats.
for i, x in enumerate((128, 384)):
    for y in range(0, S + 1, 128):
        yy = (y + (64 if i else 0)) % S
        for oy in (-S, 0, S):
            motif(x, yy + oy)
img = img.filter(ImageFilter.GaussianBlur(0.6))
img.save(OUT)
print("wrote", OUT)
