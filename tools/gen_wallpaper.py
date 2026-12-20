#!/usr/bin/env python3
"""Draws the rooms' wallpapers (tileable, 512 px):
    python3 tools/gen_wallpaper.py  ->  assets/textures/generated/wallpaper_<room>.png

  study     soft olive stripes with a small gold diamond motif
  workshop  deep teal with a thin brass lattice and rivets (the optics workshop)
  music     burgundy stripes with gold notes and a lyre-ish scroll (the music room)
  dining    deep blue with a gold trellis and a little four-petal flower in each diamond"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

S = 512
DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "textures", "generated")


def study():
    BASE, STRIPE, PIN, GOLD = (150, 160, 118), (136, 148, 106), (122, 134, 94), (196, 176, 112)
    img = Image.new("RGB", (S, S), BASE)
    d = ImageDraw.Draw(img)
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

    for i, x in enumerate((128, 384)):
        for y in range(0, S + 1, 128):
            yy = (y + (64 if i else 0)) % S
            for oy in (-S, 0, S):
                motif(x, yy + oy)
    return img


def workshop():
    BASE, LINE, RIVET, DARK = (58, 96, 98), (176, 140, 78), (206, 172, 100), (48, 82, 84)
    img = Image.new("RGB", (S, S), BASE)
    d = ImageDraw.Draw(img)
    step = 128
    # Darker diamonds inside a brass lattice.
    for cx in range(0, S + step, step):
        for cy in range(0, S + step, step):
            d.polygon([(cx, cy - 46), (cx + 46, cy), (cx, cy + 46), (cx - 46, cy)], fill=DARK)
    for k in range(-S, 2 * S, step):
        d.line([(k, 0), (k + S, S)], fill=LINE, width=4)
        d.line([(k, S), (k + S, 0)], fill=LINE, width=4)
    for cx in range(0, S + step, step // 2):
        for cy in range(0, S + step, step // 2):
            if (cx // (step // 2) + cy // (step // 2)) % 2 == 1:
                d.ellipse([cx - 6, cy - 6, cx + 6, cy + 6], fill=RIVET)
    return img


def music():
    BASE, STRIPE, GOLD = (122, 44, 50), (108, 36, 44), (196, 160, 92)
    img = Image.new("RGB", (S, S), BASE)
    d = ImageDraw.Draw(img)
    for x0 in (0, S // 2):
        d.rectangle([x0 + 60, 0, x0 + 196, S], fill=STRIPE)
        d.rectangle([x0 + 54, 0, x0 + 56, S], fill=GOLD)
        d.rectangle([x0 + 200, 0, x0 + 202, S], fill=GOLD)

    def note(cx, cy, double):
        d.ellipse([cx - 11, cy + 14, cx + 7, cy + 26], fill=GOLD)
        d.rectangle([cx + 4, cy - 22, cx + 7, cy + 20], fill=GOLD)
        if double:
            d.ellipse([cx + 17, cy + 8, cx + 35, cy + 20], fill=GOLD)
            d.rectangle([cx + 32, cy - 28, cx + 35, cy + 14], fill=GOLD)
            d.polygon([(cx + 4, cy - 22), (cx + 35, cy - 28), (cx + 35, cy - 21), (cx + 4, cy - 15)], fill=GOLD)
        else:
            d.arc([cx + 4, cy - 24, cx + 24, cy - 4], 270, 60, fill=GOLD, width=3)

    def scroll(cx, cy):
        for a in range(0, 360, 8):
            r = 4 + a / 40
            x, y = cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))
            d.ellipse([x - 1.5, y - 1.5, x + 1.5, y + 1.5], fill=GOLD)

    for i, x in enumerate((128, 384)):
        for j, y in enumerate(range(0, S, 128)):
            yy = (y + (64 if i else 0)) % S
            for oy in (-S, 0, S):
                if (i + j) % 2:
                    note(x - 10, yy + oy, double=bool(j % 2))
                else:
                    scroll(x, yy + oy)
    return img


def dining():
    BASE, DARK, GOLD = (46, 66, 108), (38, 56, 94), (200, 168, 96)
    img = Image.new("RGB", (S, S), BASE)
    d = ImageDraw.Draw(img)
    step = 128
    for cx in range(0, S + step, step):
        for cy in range(0, S + step, step):
            d.polygon([(cx, cy - 52), (cx + 52, cy), (cx, cy + 52), (cx - 52, cy)], fill=DARK)
    for k in range(-S, 2 * S, step):  # the trellis: thin gold diagonals
        d.line([(k, 0), (k + S, S)], fill=GOLD, width=2)
        d.line([(k, S), (k + S, 0)], fill=GOLD, width=2)
    for cx in range(0, S + step, step):
        for cy in range(0, S + step, step):
            for ox, oy in ((cx, cy), (cx + 64, cy + 64)):
                for a in range(4):
                    ang = math.pi / 2 * a
                    px, py = ox + math.cos(ang) * 9, oy + math.sin(ang) * 9
                    d.ellipse([px - 6, py - 6, px + 6, py + 6], fill=GOLD)
                d.ellipse([ox - 4, oy - 4, ox + 4, oy + 4], fill=BASE)
    return img


for name, fn in (("study", study), ("workshop", workshop), ("music", music), ("dining", dining)):
    out = os.path.join(DIR, f"wallpaper_{name}.png")
    fn().filter(ImageFilter.GaussianBlur(0.6)).save(out)
    print("wrote", out)
