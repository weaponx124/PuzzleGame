#!/usr/bin/env python3
"""Generate the Gadget Room's puzzle textures in assets/textures/generated/ (re-run to tweak them).

owl_plaque.png   - the brass plaque on the clock tower, read through the telescope. The founding
                   year is written in planet signs, not digits: Mercury Neptune Saturn Uranus.
                   Drawn upside down: an astronomical telescope turns what it sees on its head
                   (the plaque is too far off to read without it), so read naively, right way
                   up, the signs give 7 6 8 1.
orrery_chart.png - the framed star chart on the east wall (the safe's huddle hint): the Sun and
                   eight orbits, one planet sign on each. Counting orbits from the Sun turns the
                   plaque's signs into the safe code 1 8 6 7.

Planet signs need a font that has them (DejaVu Sans; apt install fonts-dejavu-core).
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
SYMBOLS = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

# Planets outward from the Sun. Keep the plaque's YEAR in step with the safe's code (1867).
PLANETS = ["☿", "♀", "♁", "♂", "♃", "♄", "♅", "♆"]
YEAR = "1867"


def centred(d, xy, text, font, fill):
    l, t, r, b = d.textbbox((0, 0), text, font=font)
    d.text((xy[0] - (r - l) / 2 - l, xy[1] - (b - t) / 2 - t), text, font=font, fill=fill)


def plaque(w=1300, h=500):
    # Engraved brass: warm metal with dark, slightly recessed letters.
    img = Image.new("RGB", (w, h), (176, 128, 62))
    grain = Image.effect_noise((w, h), 18).filter(ImageFilter.GaussianBlur((6, 0.6)))
    img = Image.blend(img, Image.merge("RGB", [grain] * 3), 0.12)
    d = ImageDraw.Draw(img)
    for i, c in enumerate([(120, 82, 36), (214, 170, 96)]):
        d.rectangle([18 + i * 10, 18 + i * 10, w - 19 - i * 10, h - 19 - i * 10], outline=c, width=5)
    ink = (52, 34, 14)
    centred(d, (w / 2, h * 0.27), "THE OWL CLUB", ImageFont.truetype(SERIF, 120), ink)
    centred(d, (w * 0.2, h * 0.68), "EST.", ImageFont.truetype(SERIF, 96), ink)
    sym = ImageFont.truetype(SYMBOLS, 150)
    for i, digit in enumerate(YEAR):
        centred(d, (w * (0.40 + i * 0.16), h * 0.68), PLANETS[int(digit) - 1], sym, ink)
    img.rotate(180).save(os.path.join(OUT, "owl_plaque.png"))


def chart(w=1024, h=1280):
    img = aged(max(w, h), (226, 210, 172), 41).crop((0, 0, w, h))
    d = ImageDraw.Draw(img)
    ink = (58, 40, 24)
    d.rectangle([28, 28, w - 29, h - 29], outline=ink, width=4)
    d.rectangle([40, 40, w - 41, h - 41], outline=ink, width=1)
    centred(d, (w / 2, 115), "SYSTEMA SOLARE", ImageFont.truetype(SERIF, 70), ink)
    centred(d, (w / 2, 180), "The Wanderers in their Courses", ImageFont.truetype(SERIF, 34), ink)
    cx, cy = w / 2, h * 0.53
    sym = ImageFont.truetype(SYMBOLS, 62)
    small = ImageFont.truetype(SERIF, 24)
    # The Sun: a ringed disc with rays.
    for k in range(16):
        a = k * math.pi / 8
        r0, r1 = 32, 52 if k % 2 == 0 else 44
        d.line([cx + r0 * math.cos(a), cy + r0 * math.sin(a), cx + r1 * math.cos(a), cy + r1 * math.sin(a)], fill=ink, width=3)
    d.ellipse([cx - 26, cy - 26, cx + 26, cy + 26], fill=(196, 140, 52), outline=ink, width=3)
    # Orbits, evenly spaced (a chart, not to scale), each planet at its own angle.
    angles = [-60, 200, 25, 130, -110, 70, 165, -20]
    for i, glyph in enumerate(PLANETS):
        r = 85 + i * 46
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=ink, width=2)
        a = math.radians(angles[i])
        px, py = cx + r * math.cos(a), cy + r * math.sin(a)
        d.ellipse([px - 33, py - 33, px + 33, py + 33], fill=(226, 210, 172), outline=ink, width=2)
        centred(d, (px, py + 1), glyph, sym, ink)
    # Tick marks where each orbit crosses the axis below the Sun, numbering them I-VIII.
    for i in range(8):
        r = 85 + i * 46
        d.line([cx, cy + r - 8, cx, cy + r + 8], fill=ink, width=2)
    centred(d, (w / 2, h - 105), "Each keeps its own ring, counted outward from the Sun.",
            ImageFont.truetype(SERIF, 30), ink)
    centred(d, (w / 2, h - 65), "- W.", small, ink)
    img.save(os.path.join(OUT, "orrery_chart.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    plaque()
    chart()
    print("ok")
