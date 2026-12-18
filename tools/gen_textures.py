#!/usr/bin/env python3
"""Generate the procedural textures in assets/textures/generated/ (re-run to tweak them).

clock_dial.png  - aged enamel dial, Roman numerals, minute track (LibreBaskerville, OFL)
paper.jpg       - aged paper with fibres, foxing and darker edges, for notes and books
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "textures", "generated")
SERIF = os.path.join(ROOT, "assets", "fonts", "LibreBaskerville-Regular.ttf")


def noise(size, scale, seed):
    random.seed(seed)
    small = Image.new("L", (max(2, size // scale), max(2, size // scale)))
    small.putdata([random.randint(0, 255) for _ in range(small.width * small.height)])
    return small.resize((size, size), Image.BICUBIC)


def aged(size, base, seed, edge=0.35, spots=40):
    """A paper-like base: colour, soft blotches, fibres, foxing, darker towards the edges."""
    img = Image.new("RGB", (size, size), base)
    blot = noise(size, 24, seed).filter(ImageFilter.GaussianBlur(size / 40))
    img = Image.blend(img, Image.composite(img, Image.new("RGB", img.size, (120, 95, 60)), blot), 0.25)
    fine = noise(size, 2, seed + 1).filter(ImageFilter.GaussianBlur(0.6))
    img = Image.blend(img, Image.merge("RGB", [fine] * 3), 0.06)
    d = ImageDraw.Draw(img, "RGBA")
    random.seed(seed + 2)
    for _ in range(spots):  # foxing
        x, y, r = random.random() * size, random.random() * size, random.uniform(1, size / 90)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(130, 90, 45, random.randint(18, 50)))
    # vignette towards the edges
    mask = Image.new("L", (size, size), 0)
    md = ImageDraw.Draw(mask)
    for i in range(40):
        t = i / 40
        md.rectangle([t * size * 0.12, t * size * 0.12, size - t * size * 0.12, size - t * size * 0.12],
                     fill=int(255 * t))
    mask = mask.filter(ImageFilter.GaussianBlur(size / 30))
    dark = Image.blend(img, Image.new("RGB", img.size, (90, 62, 32)), edge)
    return Image.composite(img, dark, mask)


def clock_dial(size=1024):
    img = aged(size, (226, 212, 180), 7, edge=0.25, spots=25)
    d = ImageDraw.Draw(img, "RGBA")
    c = size / 2
    ink = (28, 22, 18, 255)
    # outer rings
    for r, w in [(0.485, 5), (0.465, 2), (0.40, 2)]:
        d.ellipse([c - r * size, c - r * size, c + r * size, c + r * size], outline=ink, width=w)
    # minute track
    for i in range(60):
        a = math.radians(i * 6)
        r0, r1 = (0.41, 0.462) if i % 5 == 0 else (0.43, 0.462)
        w = 5 if i % 5 == 0 else 2
        d.line([c + math.sin(a) * r0 * size, c - math.cos(a) * r0 * size,
                c + math.sin(a) * r1 * size, c - math.cos(a) * r1 * size], fill=ink, width=w)
    font = ImageFont.truetype(SERIF, int(size * 0.085))
    numerals = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
    for i, n in enumerate(numerals):
        a = math.radians(i * 30)
        r = 0.325 * size
        x, y = c + math.sin(a) * r, c - math.cos(a) * r
        # numerals radiate from the centre, as on a real dial
        tw = d.textbbox((0, 0), n, font=font)
        glyph = Image.new("RGBA", (tw[2] + 20, tw[3] + 20), (0, 0, 0, 0))
        ImageDraw.Draw(glyph).text((10, 10 - tw[1] / 2), n, font=font, fill=ink)
        glyph = glyph.rotate(-i * 30, resample=Image.BICUBIC, expand=True)
        img.paste(glyph, (int(x - glyph.width / 2), int(y - glyph.height / 2)), glyph)
    small = ImageFont.truetype(SERIF, int(size * 0.032))
    for text, y in [("A. VALE", 0.62), ("LONDON", 0.66)]:
        tw = d.textlength(text, font=small)
        d.text((c - tw / 2, y * size), text, font=small, fill=(40, 30, 24, 220))
    # round alpha so the square texture works on a disc or a quad
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse([4, 4, size - 4, size - 4], fill=255)
    img = img.convert("RGBA")
    img.putalpha(mask)
    img.save(os.path.join(OUT, "clock_dial.png"))


def paper(size=1024):
    aged(size, (222, 206, 170), 3, edge=0.3, spots=60).save(os.path.join(OUT, "paper.jpg"), quality=90)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    clock_dial()
    paper()
    print("wrote", OUT)
