#!/usr/bin/env python3
"""Generate the Dining Hall's textures in assets/textures/generated/ (re-run to tweak them).

morse_chart.png  - the framed Morse code chart on the dining room's west wall. The telegraph in
                   the pantry taps a word; whoever stands here decodes it.
bell_plaques.png - four enamel plaques in a row, one over each of the bell engine's bells: the
                   owl (the Study), the cog (the Gadget Room), the lyre (the Music Wing) and the
                   orchid (the Greenhouse). Order left to right = BELL_SYMBOLS below.
photograph.png   - the old photograph of the dining room. A placeholder until the real one is
                   rendered from the scene: tools/capture.sh dining_photo, then
                   `python3 tools/gen_dining_textures.py --photo captures/dining_photo.png`.
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

sys.path.insert(0, os.path.dirname(__file__))
from gen_textures import aged  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "textures", "generated")
SERIF = os.path.join(ROOT, "assets", "fonts", "LibreBaskerville-Regular.ttf")

# Bells 0..3 as the engine numbers them (gate B left/right, gate C left/right). Keep in step with
# BELLS in tools/gen_dining_hall.py.
BELL_SYMBOLS = ["cog", "orchid", "owl", "lyre"]

MORSE = {
    "A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.", "G": "--.", "H": "....",
    "I": "..", "J": ".---", "K": "-.-", "L": ".-..", "M": "--", "N": "-.", "O": "---", "P": ".--.",
    "Q": "--.-", "R": ".-.", "S": "...", "T": "-", "U": "..-", "V": "...-", "W": ".--", "X": "-..-",
    "Y": "-.--", "Z": "--..",
}


def morse_chart(w=1024, h=1400):
    img = aged(max(w, h), (232, 220, 190), 31, edge=0.25, spots=30).resize((w, h))
    d = ImageDraw.Draw(img)
    ink = (40, 28, 20)
    title = ImageFont.truetype(SERIF, 70)
    font = ImageFont.truetype(SERIF, 64)
    small = ImageFont.truetype(SERIF, 30)
    d.text((w / 2, 80), "THE MORSE CODE", font=title, fill=ink, anchor="mm")
    d.text((w / 2, 150), "short  •      long  —", font=small, fill=ink, anchor="mm")
    d.line([(80, 190), (w - 80, 190)], fill=ink, width=3)
    letters = sorted(MORSE)
    rows = 13
    for i, ch in enumerate(letters):
        col, row = divmod(i, rows)
        x0 = 110 + col * (w / 2)
        y = 250 + row * 86
        d.text((x0, y), ch, font=font, fill=ink, anchor="lm")
        x = x0 + 80
        for s in MORSE[ch]:
            if s == ".":
                d.ellipse([x, y - 9, x + 18, y + 9], fill=ink)
                x += 34
            else:
                d.rounded_rectangle([x, y - 8, x + 58, y + 8], 5, fill=ink)
                x += 74
    d.line([(w / 2, 220), (w / 2, h - 60)], fill=(120, 95, 70), width=2)
    img.save(os.path.join(OUT, "morse_chart.png"))


def symbol(d, kind, cx, cy, s, fill):
    def P(pts):
        return [(cx + x * s, cy + y * s) for x, y in pts]

    if kind == "owl":
        d.ellipse(P([(-0.5, -0.3), (0.5, 0.9)]), fill=fill)
        d.ellipse(P([(-0.45, -0.9), (0.45, -0.05)]), fill=fill)
        d.polygon(P([(-0.42, -0.65), (-0.38, -1.1), (-0.15, -0.8)]), fill=fill)
        d.polygon(P([(0.42, -0.65), (0.38, -1.1), (0.15, -0.8)]), fill=fill)
        for ex in (-0.2, 0.2):
            d.ellipse(P([(ex - 0.14, -0.62), (ex + 0.14, -0.34)]), fill=(245, 235, 210))
            d.ellipse(P([(ex - 0.05, -0.53), (ex + 0.05, -0.43)]), fill=fill)
    elif kind == "cog":
        teeth = 10
        pts = []
        for i in range(teeth * 4):
            a = math.tau * i / (teeth * 4)
            r = 0.95 if (i % 4) in (1, 2) else 0.72
            pts.append((math.cos(a) * r, math.sin(a) * r))
        d.polygon(P(pts), fill=fill)
        d.ellipse(P([(-0.28, -0.28), (0.28, 0.28)]), fill=(245, 235, 210))
    elif kind == "lyre":
        w = max(2, int(s * 0.14))
        d.arc(P([(-0.85, -0.95), (0.05, 0.75)]), 120, 300, fill=fill, width=w)
        d.arc(P([(-0.05, -0.95), (0.85, 0.75)]), 240, 60, fill=fill, width=w)
        d.line(P([(-0.6, -0.55), (0.6, -0.55)]), fill=fill, width=w)
        d.rounded_rectangle(P([(-0.45, 0.65), (0.45, 0.9)]), int(s * 0.06), fill=fill)
        for x in (-0.25, 0.0, 0.25):
            d.line(P([(x, -0.55), (x, 0.66)]), fill=fill, width=max(1, w // 3))
    else:  # orchid: five petals and a lip
        for i in range(5):
            a = -math.pi / 2 + math.tau * i / 5
            px, py = math.cos(a) * 0.5, math.sin(a) * 0.5
            d.ellipse(P([(px - 0.32, py - 0.32), (px + 0.32, py + 0.32)]), fill=fill)
        d.ellipse(P([(-0.22, -0.1), (0.22, 0.45)]), fill=(245, 235, 210))
        d.ellipse(P([(-0.12, 0.0), (0.12, 0.3)]), fill=fill)


def bell_plaques(tile=256):
    img = Image.new("RGB", (tile * 4, tile), (0, 0, 0))
    d = ImageDraw.Draw(img)
    for i, kind in enumerate(BELL_SYMBOLS):
        x0 = i * tile
        d.rounded_rectangle([x0 + 6, 6, x0 + tile - 6, tile - 6], 30, fill=(28, 52, 92))
        d.rounded_rectangle([x0 + 18, 18, x0 + tile - 18, tile - 18], 22, fill=(245, 235, 210))
        symbol(d, kind, x0 + tile / 2, tile / 2 + 6, tile * 0.3, (28, 52, 92))
    img.save(os.path.join(OUT, "bell_plaques.png"))


def photograph_placeholder(w=1024, h=640):
    img = aged(w, (190, 160, 120), 41, edge=0.5, spots=20).resize((w, h))
    d = ImageDraw.Draw(img)
    d.text((w / 2, h / 2), "photograph", font=ImageFont.truetype(SERIF, 60), fill=(90, 62, 32), anchor="mm")
    img.save(os.path.join(OUT, "photograph.png"))


def photograph_from(path, w=1024, h=640):
    """Sepia-tone a render of the room into an old photograph with a white border."""
    src = Image.open(path).convert("RGB")
    sw, sh = src.size
    # Crop to the photo's aspect, centred.
    want = w / h
    if sw / sh > want:
        cw = int(sh * want)
        src = src.crop(((sw - cw) // 2, 0, (sw - cw) // 2 + cw, sh))
    else:
        ch = int(sw / want)
        src = src.crop((0, (sh - ch) // 2, sw, (sh - ch) // 2 + ch))
    src = src.resize((w - 60, h - 60), Image.LANCZOS)
    g = ImageOps.grayscale(src)
    g = ImageEnhance.Contrast(g).enhance(1.25)
    g = ImageEnhance.Brightness(g).enhance(1.25)
    sepia = ImageOps.colorize(g, black=(40, 24, 12), mid=(150, 110, 70), white=(245, 225, 190))
    grain = aged(w - 60, (128, 128, 128), 43, edge=0.0, spots=0).resize(sepia.size).convert("L")
    sepia = Image.blend(sepia, Image.merge("RGB", [grain] * 3), 0.08)
    # Darker corners, like an old print.
    mask = Image.new("L", sepia.size, 0)
    ImageDraw.Draw(mask).ellipse([-sepia.width * 0.15, -sepia.height * 0.2, sepia.width * 1.15, sepia.height * 1.2], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(60))
    sepia = Image.composite(sepia, Image.blend(sepia, Image.new("RGB", sepia.size, (50, 30, 15)), 0.5), mask)
    out = Image.new("RGB", (w, h), (236, 226, 204))
    out.paste(sepia, (30, 30))
    img = aged(w, (236, 226, 204), 44, edge=0.15, spots=12).resize((w, h))
    img.paste(sepia, (30, 30))
    img.save(os.path.join(OUT, "photograph.png"))


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--photo":
        photograph_from(sys.argv[2])
    else:
        morse_chart()
        bell_plaques()
        if not os.path.exists(os.path.join(OUT, "photograph.png")):
            photograph_placeholder()
    print("ok")
