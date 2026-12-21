#!/usr/bin/env python3
"""Generate the Music Room's puzzle textures in assets/textures/generated/ (re-run to tweak them).

bird_silhouettes.png - three bird silhouettes side by side (lark, owl, nightingale), carved over
                       the piano bench's dials. The bench knows its birds only by their shapes.
bird_print.png       - the framed natural-history print on the south wall (the bench's huddle
                       hint): the same three birds, painted and named, in a different order.

harp_song.png        - Whitlock's painting in the parlour (the harp's song): birds on five wires that
                       lengthen toward the bottom, like the harp's strings laid on their side. The
                       brown songbirds, left to right, are the tune; the crows are traps.

The birds are drawn by the same code on both, so the shapes match exactly.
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

# Left to right over the bench dials. Keep in step with the bench code in tools/gen_music_room.py
# (the programme's verses: Lark 3, Owl 1, Nightingale 4).
BENCH = ["lark", "owl", "nightingale"]
PRINT = ["owl", "nightingale", "lark"]


def bird(d, kind, cx, cy, s, body, dark=None, eye=None):
    """A bird facing right, centred on (cx, cy), about 2s wide."""
    dark = dark or body

    def P(pts):
        return [(cx + x * s, cy + y * s) for x, y in pts]

    if kind == "owl":
        d.ellipse(P([(-0.55, -0.35), (0.55, 0.95)]), fill=body)            # body
        d.ellipse(P([(-0.5, -0.95), (0.5, -0.05)]), fill=body)             # head
        d.polygon(P([(-0.48, -0.7), (-0.42, -1.2), (-0.2, -0.85)]), fill=body)  # ear tufts
        d.polygon(P([(0.48, -0.7), (0.42, -1.2), (0.2, -0.85)]), fill=body)
        d.polygon(P([(-0.2, 0.9), (0.2, 0.9), (0.0, 1.15)]), fill=dark)   # tail
        if eye:
            for ex in (-0.2, 0.2):
                d.ellipse(P([(ex - 0.15, -0.65), (ex + 0.15, -0.35)]), fill=(240, 200, 90))
                d.ellipse(P([(ex - 0.06, -0.56), (ex + 0.06, -0.44)]), fill=eye)
            d.polygon(P([(-0.06, -0.38), (0.06, -0.38), (0.0, -0.22)]), fill=(70, 50, 30))
    elif kind == "lark":
        d.ellipse(P([(-0.7, -0.25), (0.45, 0.3)]), fill=body)              # slim body
        d.ellipse(P([(0.25, -0.45), (0.65, -0.05)]), fill=body)            # head
        d.polygon(P([(0.3, -0.38), (0.36, -0.75), (0.5, -0.4)]), fill=dark)   # crest
        d.polygon(P([(0.62, -0.3), (0.92, -0.22), (0.62, -0.17)]), fill=dark)  # beak
        d.polygon(P([(-0.6, -0.05), (-1.25, 0.0), (-1.2, 0.2), (-0.6, 0.18)]), fill=dark)  # long tail
        d.line(P([(0.0, 0.25), (0.05, 0.6)]), fill=dark, width=max(1, int(s * 0.05)))
        d.line(P([(-0.15, 0.25), (-0.15, 0.6)]), fill=dark, width=max(1, int(s * 0.05)))
        if eye:
            d.ellipse(P([(0.47, -0.32), (0.55, -0.24)]), fill=eye)
    elif kind == "crow":
        d.ellipse(P([(-0.75, -0.28), (0.5, 0.42)]), fill=body)             # long heavy body
        d.ellipse(P([(0.2, -0.55), (0.72, -0.05)]), fill=body)             # flat smooth head
        d.polygon(P([(0.62, -0.44), (1.08, -0.2), (0.62, -0.12)]), fill=(70, 70, 78))  # stout beak
        d.polygon(P([(-0.5, -0.05), (-1.25, 0.2), (-1.15, 0.45), (-0.45, 0.3)]), fill=dark)  # tail
        for lx in (-0.1, 0.1):
            d.line(P([(lx, 0.38), (lx, 0.72)]), fill=dark, width=max(1, int(s * 0.06)))
        if eye:
            d.ellipse(P([(0.46, -0.38), (0.56, -0.28)]), fill=eye)
    else:  # nightingale: plump, round head, tail cocked up
        d.ellipse(P([(-0.55, -0.3), (0.45, 0.45)]), fill=body)             # plump body
        d.ellipse(P([(0.2, -0.6), (0.7, -0.1)]), fill=body)                # round head
        d.polygon(P([(0.68, -0.38), (0.95, -0.34), (0.68, -0.28)]), fill=dark)  # fine beak
        d.polygon(P([(-0.4, 0.0), (-1.0, -0.65), (-1.15, -0.5), (-0.5, 0.2)]), fill=dark)  # cocked tail
        d.line(P([(0.05, 0.4), (0.1, 0.75)]), fill=dark, width=max(1, int(s * 0.05)))
        d.line(P([(-0.1, 0.4), (-0.1, 0.75)]), fill=dark, width=max(1, int(s * 0.05)))
        if eye:
            d.ellipse(P([(0.47, -0.42), (0.57, -0.32)]), fill=eye)


def silhouettes(cell=256):
    img = Image.new("RGBA", (cell * 3, cell), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i, kind in enumerate(BENCH):
        bird(d, kind, cell * i + cell / 2, cell * 0.5, cell * 0.33, (226, 186, 110, 255))
    img.save(os.path.join(OUT, "bird_silhouettes.png"))


COLOURS = {
    "owl": ((150, 110, 70), (95, 68, 40)),
    "lark": ((170, 140, 100), (110, 85, 55)),
    "nightingale": ((150, 105, 75), (175, 90, 50)),
}


def plate(w=1280, h=768):
    img = aged(w, (228, 214, 180), 23).crop((0, 0, w, h))
    d = ImageDraw.Draw(img)
    ink = (60, 42, 26)
    d.rectangle([24, 24, w - 25, h - 25], outline=ink, width=3)
    title = ImageFont.truetype(SERIF, 54)
    name = ImageFont.truetype(SERIF, 40)
    small = ImageFont.truetype(SERIF, 26)

    def centred(xy, text, font):
        l, t, r, b = d.textbbox((0, 0), text, font=font)
        d.text((xy[0] - (r - l) / 2 - l, xy[1] - (b - t) / 2 - t), text, font=font, fill=ink)

    centred((w / 2, 85), "BIRDS OF THE GARDEN AT DUSK", title)
    for i, kind in enumerate(PRINT):
        cx = w * (i + 0.5) / 3
        # A twig for each to perch on.
        ty = 500 if kind == "owl" else 466
        d.line([cx - 150, ty + 8, cx + 150, ty - 4], fill=(90, 62, 36), width=9)
        d.line([cx + 60, ty - 2, cx + 120, ty - 40], fill=(90, 62, 36), width=5)
        body, dark = COLOURS[kind]
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        bird(ImageDraw.Draw(layer), kind, cx, 380, 120, body + (255,), dark + (255,), (25, 18, 10))
        img.paste(layer, (0, 0), layer)
        centred((cx, 600), kind.upper(), name)
    centred((w / 2, h - 70), "Plate VII.  After a study by Lord Whitlock.", small)
    img = img.filter(ImageFilter.SMOOTH)
    img.save(os.path.join(OUT, "bird_print.png"))


# The harp's song: (string/wire, x, is it a crow?), left to right. Wire 0 is the longest, at the
# bottom, as string 0 is the harp's longest. tools/convert_harp_song.py takes the tune from here.
WIRES = [(90, 1190), (170, 1110), (260, 1020), (360, 920), (470, 810)]
PERCH = [(0, 180, False), (2, 325, True), (3, 435, False), (1, 555, False), (4, 665, False),
         (3, 800, True), (1, 960, False)]
SONG = [w for w, _x, crow in PERCH if not crow]


# A treble clef as one bent iron rod, in stave spaces around its G line (y down).
CLEF = [(0.1, 0.5), (-0.42, 0.2), (-0.32, -0.5), (0.25, -0.78), (0.95, -0.3), (0.92, 0.6), (0.2, 1.08), (-0.8, 0.85),
        (-1.3, 0.0), (-1.05, -1.1), (-0.2, -2.2), (0.5, -3.1), (0.62, -4.0), (0.3, -4.6), (-0.15, -4.0), (-0.22, -2.9),
        (0.05, -1.0), (0.35, 1.2), (0.42, 2.2), (0.05, 2.85), (-0.5, 2.75), (-0.6, 2.35)]


def clef(d, x, y, unit, fill):
    """The clef's G line at (x, y): thick on its long strokes, thin where it turns."""
    pts = [CLEF[0]] + CLEF + [CLEF[-1]]
    for i in range(1, len(pts) - 2):
        p0, p1, p2, p3 = pts[i - 1:i + 3]
        for step in range(40):
            t = step / 40.0
            px, py = (0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)
                      for a, b, c, e in zip(p0, p1, p2, p3))
            r = unit * (0.11 + 0.05 * abs(p2[1] - p1[1]) / math.hypot(p2[0] - p1[0], p2[1] - p1[1]))
            d.ellipse([x + px * unit - r, y + py * unit - r, x + px * unit + r, y + py * unit + r], fill=fill)
    ex, ey, r = x + CLEF[-1][0] * unit, y + CLEF[-1][1] * unit, 0.3 * unit
    d.ellipse([ex - r, ey - r, ex + r, ey + r], fill=fill)


def harp_song(w=1280, h=768):
    assert [x for _w, x, _c in PERCH] == sorted(x for _w, x, _c in PERCH)
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    top, low = (150, 190, 205), (250, 214, 160)  # a dawn sky
    for y in range(h):
        k = min(1.0, y / 620.0)
        d.line([0, y, w, y], fill=tuple(int(a + (b - a) * k) for a, b in zip(top, low)))
    d.ellipse([-300, 610, 760, 1100], fill=(134, 156, 104))
    d.ellipse([480, 630, 1650, 1150], fill=(112, 138, 90))
    img = img.filter(ImageFilter.GaussianBlur(3))
    d = ImageDraw.Draw(img)

    def wire_y(i):
        return 610 - i * 105

    wood, line = (92, 62, 40), (48, 38, 34)
    for side in (0, 1):  # two masts leaning in, so each wire up is shorter than the one below
        a, b = WIRES[0][side], WIRES[4][side]
        slope = (b - a) / float(wire_y(4) - wire_y(0))
        y0, y1 = 690, 140
        d.line([a + slope * (y0 - wire_y(0)), y0, a + slope * (y1 - wire_y(0)), y1], fill=wood, width=20)
    for i, (x0, x1) in enumerate(WIRES):
        d.line([x0, wire_y(i), x1, wire_y(i)], fill=line, width=6)
    # wrought iron on the left mast: these wires are a stave, and this is the end it starts from
    for y in (418, 462):
        mast_x = WIRES[0][0] + (WIRES[4][0] - WIRES[0][0]) * (wire_y(0) - y) / float(wire_y(0) - wire_y(4))
        d.line([142, y, mast_x, y], fill=line, width=9)
    clef(d, 135, 345, 48, line)
    s = 52
    for i, x, crow in PERCH:
        layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        cy = wire_y(i) - 0.72 * s
        if crow:
            bird(ld, "crow", x, wire_y(i) - 0.72 * s * 1.15, s * 1.15, (22, 22, 28, 255), (10, 10, 14, 255), (235, 235, 220))
        else:
            bird(ld, "nightingale", x, cy, s, (164, 98, 52, 255), (104, 58, 30, 255), (20, 14, 10))
            ld.ellipse([x + 0.05 * s, cy - 0.1 * s, x + 0.42 * s, cy + 0.36 * s], fill=(238, 206, 160, 255))
        img.paste(layer, (0, 0), layer)
    font = ImageFont.truetype(SERIF, 38)
    text = "Her Song, One Morning  \u2014  W."
    l, t, r, b = d.textbbox((0, 0), text, font=font)
    d.text(((w - (r - l)) / 2, 706), text, font=font, fill=(40, 34, 22))
    img.filter(ImageFilter.SMOOTH).save(os.path.join(OUT, "harp_song.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    silhouettes()
    plate()
    harp_song()
    print("ok")
