#!/usr/bin/env python3
"""Generate the Study's puzzle textures in assets/textures/generated/ (re-run to tweak them).

globe_map.jpg        - antique equirectangular world map for the globe puzzle box, with the cities
                       the globe can be turned to. Land outlines come from the `global-land-mask`
                       package (pip install global-land-mask; its data is public domain).
whitlock_arms.png    - the Whitlock coat of arms painted above the fireplace (bookshelf huddle hint)
book_spines.png      - spines of the eight puzzle books, side by side (see BOOKS)
slide_<0..4>.png     - the magic lantern's projected slide, sharp (0) to badly out of focus (4)

The emblems (key, moon, star, anchor) are drawn by the same code on the arms and the spines, so
they match exactly.
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
from gen_textures import aged, noise  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "textures", "generated")
SERIF = os.path.join(ROOT, "assets", "fonts", "LibreBaskerville-Regular.ttf")

# Cities on the globe: name, latitude, longitude. Their longitudes round to distinct 15° steps
# (the globe turns in 24 steps), so exactly one sits under the brass meridian at a time.
# Keep in step with GlobeBox.cities in scenes/levels/test_room.tscn.
CITIES = [
    ("London", 51.5, -0.1), ("Venice", 45.4, 12.3), ("Cairo", 30.0, 31.2), ("Bombay", 19.0, 72.8),
    ("Peking", 39.9, 116.4), ("Tokyo", 35.7, 139.7), ("Sydney", -33.9, 151.2),
    ("San Francisco", 37.8, -122.4), ("New York", 40.7, -74.0), ("Rio de Janeiro", -22.9, -43.2),
]

# Field colours of the arms (heraldic tinctures) and the books' leather.
TINCT = {
    "red": (150, 28, 24), "blue": (28, 52, 128), "green": (30, 92, 48), "black": (28, 24, 22),
}
GOLD = (222, 178, 74)
SILVER = (214, 214, 206)

# The arms, read like a page: (field, emblem) for quarters I..IV. This is the book order.
ARMS = [("red", "key"), ("blue", "moon"), ("green", "star"), ("black", "anchor")]

# The eight puzzle books, left to right on the shelf: (colour, emblem). Every emblem appears
# twice in different colours, so only the arms say which copy is meant.
# Keep in step with Bookcase.books in scenes/levels/test_room.tscn.
BOOKS = [("blue", "key"), ("green", "star"), ("black", "moon"), ("red", "key"),
         ("black", "anchor"), ("blue", "moon"), ("red", "star"), ("green", "anchor")]


def emblem(d, kind, cx, cy, s, fill):
    """Draw an emblem centred at (cx, cy), about s pixels tall."""
    if kind == "key":
        r = s * 0.2
        d.ellipse([cx - r, cy - s * 0.5, cx + r, cy - s * 0.5 + 2 * r], outline=fill, width=max(2, int(s * 0.08)))
        w = s * 0.07
        d.rectangle([cx - w, cy - s * 0.5 + 2 * r, cx + w, cy + s * 0.5], fill=fill)
        for y0 in (0.3, 0.42):
            d.rectangle([cx + w, cy + s * (y0 - 0.04), cx + s * 0.22, cy + s * (y0 + 0.04)], fill=fill)
    elif kind == "moon":
        r = s * 0.45
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)
        return "cut", (cx + r * 0.45, cy - r * 0.2, r * 0.85)
    elif kind == "star":
        pts = []
        for i in range(10):
            a = math.radians(-90 + i * 36)
            rr = s * (0.5 if i % 2 == 0 else 0.21)
            pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr + s * 0.04))
        d.polygon(pts, fill=fill)
    elif kind == "anchor":
        w = max(2, int(s * 0.08))
        d.line([cx, cy - s * 0.32, cx, cy + s * 0.42], fill=fill, width=w)
        r = s * 0.09
        d.ellipse([cx - r, cy - s * 0.5, cx + r, cy - s * 0.5 + 2 * r], outline=fill, width=max(2, w // 2))
        d.line([cx - s * 0.2, cy - s * 0.2, cx + s * 0.2, cy - s * 0.2], fill=fill, width=w)
        d.arc([cx - s * 0.36, cy - s * 0.05, cx + s * 0.36, cy + s * 0.46], 20, 160, fill=fill, width=w)
        for sx in (-1, 1):
            tip = (cx + sx * s * 0.36, cy + s * 0.2)
            d.polygon([tip, (tip[0] - sx * s * 0.02, tip[1] - s * 0.16), (tip[0] + sx * s * 0.1, tip[1] - s * 0.06)],
                      fill=fill)
    return None


def draw_emblem(img, kind, cx, cy, s, fill, bg):
    d = ImageDraw.Draw(img)
    cut = emblem(d, kind, cx, cy, s, fill)
    if cut:
        _, (x, y, r) = cut
        d.ellipse([x - r, y - r, x + r, y + r], fill=bg)


def globe_map(w=4096):
    from global_land_mask import globe
    import numpy as np
    h = w // 2
    lat = 90 - (np.arange(h) + 0.5) * 180.0 / h
    lon = -180 + (np.arange(w) + 0.5) * 360.0 / w
    lon2, lat2 = np.meshgrid(lon, lat)
    land = globe.is_land(lat2, lon2)
    mask = Image.fromarray((land * 255).astype("uint8"), "L")
    soft = mask.filter(ImageFilter.GaussianBlur(w / 1400))
    sea = aged(w, (196, 196, 168), 11, edge=0.0, spots=120).resize((w, h))
    sea = Image.blend(sea, Image.new("RGB", sea.size, (150, 170, 160)), 0.35)
    ground = aged(w, (214, 186, 128), 12, edge=0.0, spots=200).resize((w, h))
    tex = noise(w, 8, 13).resize((w, h)).filter(ImageFilter.GaussianBlur(3))
    ground = Image.blend(ground, Image.composite(ground, Image.new("RGB", ground.size, (160, 120, 70)), tex), 0.4)
    img = Image.composite(ground, sea, soft)
    # coastline: an ink edge plus a few faint water lines, as on old engraved maps
    edges = soft.filter(ImageFilter.FIND_EDGES).point(lambda v: 255 if v > 20 else 0)
    ink = Image.new("RGB", img.size, (70, 48, 30))
    img = Image.composite(ink, img, edges.filter(ImageFilter.GaussianBlur(0.8)).point(lambda v: min(255, v * 2)))
    for grow, a in ((9, 70), (21, 40)):
        ring = mask.filter(ImageFilter.MaxFilter(grow)).filter(ImageFilter.FIND_EDGES).point(lambda v: a if v > 20 else 0)
        img = Image.composite(Image.new("RGB", img.size, (90, 100, 95)), img, ring)
    d = ImageDraw.Draw(img, "RGBA")
    for lo in range(-180, 181, 15):
        x = (lo + 180) / 360 * w
        d.line([x, 0, x, h], fill=(90, 60, 35, 150 if lo % 45 else 210), width=2 if lo % 45 else 3)
    for la in range(-75, 76, 15):
        y = (90 - la) / 180 * h
        d.line([0, y, w, y], fill=(90, 60, 35, 150 if la else 230), width=2 if la else 4)
    font = ImageFont.truetype(SERIF, int(w * 0.0105))
    for name, la, lo in CITIES:
        x, y = (lo + 180) / 360 * w, (90 - la) / 180 * h
        r = w * 0.0022
        d.ellipse([x - r, y - r, x + r, y + r], fill=(150, 25, 20, 255), outline=(40, 20, 10, 255), width=2)
        tw = d.textlength(name, font=font)
        tx = x + r * 1.8 if lo < 150 else x - r * 1.8 - tw
        for ox, oy in ((-2, 0), (2, 0), (0, -2), (0, 2)):
            d.text((tx + ox, y - font.size * 0.62 + oy), name, font=font, fill=(235, 222, 190, 200))
        d.text((tx, y - font.size * 0.62), name, font=font, fill=(45, 25, 15, 255))
    big = ImageFont.truetype(SERIF, int(w * 0.016))
    for text, lo, la in (("OCEANUS ATLANTICUS", -38, 18), ("MARE PACIFICUM", -150, -10),
                         ("OCEANUS INDICUS", 78, -28)):
        tw = d.textlength(text, font=big)
        d.text(((lo + 180) / 360 * w - tw / 2, (90 - la) / 180 * h), text, font=big, fill=(70, 70, 80, 170))
    img.save(os.path.join(OUT, "globe_map.jpg"), quality=88)


def shield_path(x0, y0, w, h):
    """A heater shield: straight top and sides, then convex curves meeting at the point."""
    pts = [(x0, y0), (x0 + w, y0)]
    for i in range(21):
        t = i / 20 * math.pi / 2
        pts.append((x0 + w / 2 + (w / 2) * math.cos(t), y0 + h * 0.5 + h * 0.5 * math.sin(t)))
    for i in range(19, -1, -1):
        t = i / 20 * math.pi / 2
        pts.append((x0 + w / 2 - (w / 2) * math.cos(t), y0 + h * 0.5 + h * 0.5 * math.sin(t)))
    return pts


def arms(size=1024):
    W, H = size, int(size * 1.25)
    img = aged(max(W, H), (70, 52, 38), 21, edge=0.5, spots=10).resize((W, H))
    img = Image.blend(img, Image.new("RGB", img.size, (52, 36, 26)), 0.45)
    sw, sh = W * 0.56, H * 0.52
    x0, y0 = (W - sw) / 2, H * 0.25
    pts = shield_path(x0, y0, sw, sh)
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    field = Image.new("RGB", img.size)
    fd = ImageDraw.Draw(field)
    cx, cy = x0 + sw / 2, y0 + sh * 0.46
    quads = [(x0, y0, cx, cy), (cx, y0, x0 + sw, cy), (x0, cy, cx, y0 + sh), (cx, cy, x0 + sw, y0 + sh)]
    for (col, emb), q in zip(ARMS, quads):
        fd.rectangle(q, fill=TINCT[col])
    for (col, emb), q in zip(ARMS, quads):
        ex = (q[0] + q[2]) / 2 + (0 if q[1] == y0 else (sw * 0.06 if q[0] == x0 else -sw * 0.06))
        ey = (q[1] + min(q[3], y0 + sh * 0.78)) / 2
        draw_emblem(field, emb, ex, ey, sw * 0.26, GOLD if col != "blue" else SILVER, TINCT[col])
    img = Image.composite(field, img, mask)
    d = ImageDraw.Draw(img, "RGBA")
    d.line([cx, y0, cx, y0 + sh], fill=GOLD, width=6)
    d.line([x0, cy, x0 + sw, cy], fill=GOLD, width=6)
    d.line(pts + [pts[0]], fill=GOLD, width=10)
    # crest: a helm-less coronet of cogs (he's an inventor), and a motto ribbon
    for i in range(5):
        a = math.radians(-60 + i * 30)
        gx, gy = cx + math.sin(a) * sw * 0.35, y0 - H * 0.03 - math.cos(a) * sw * 0.18
        r = sw * 0.07
        for k in range(8):
            t = math.radians(k * 45)
            d.ellipse([gx + math.cos(t) * r - r * 0.3, gy + math.sin(t) * r - r * 0.3,
                       gx + math.cos(t) * r + r * 0.3, gy + math.sin(t) * r + r * 0.3], fill=GOLD)
        d.ellipse([gx - r, gy - r, gx + r, gy + r], fill=GOLD)
        d.ellipse([gx - r * 0.35, gy - r * 0.35, gx + r * 0.35, gy + r * 0.35], fill=(52, 36, 26))
    ry = y0 + sh + H * 0.06
    d.polygon([(W * 0.12, ry), (W * 0.88, ry), (W * 0.84, ry + H * 0.07), (W * 0.16, ry + H * 0.07)], fill=(225, 210, 175))
    for sx in (W * 0.12, W * 0.88):
        k = 1 if sx < W / 2 else -1
        d.polygon([(sx, ry), (sx - k * W * 0.08, ry + H * 0.02), (sx - k * W * 0.04, ry + H * 0.05),
                   (sx - k * W * 0.08, ry + H * 0.09), (sx + k * W * 0.04, ry + H * 0.07)], fill=(190, 170, 130))
    font = ImageFont.truetype(SERIF, int(W * 0.045))
    text = "TEMPUS INVENIT OMNIA"
    tw = d.textlength(text, font=font)
    d.text(((W - tw) / 2, ry + H * 0.012), text, font=font, fill=(60, 30, 20))
    small = ImageFont.truetype(SERIF, int(W * 0.032))
    t2 = "The Arms of Whitlock"
    tw = d.textlength(t2, font=small)
    d.text(((W - tw) / 2, H * 0.05), t2, font=small, fill=(200, 170, 110, 230))
    # varnish: craquelure and a warm glaze
    crack = noise(max(W, H), 3, 22).resize((W, H)).filter(ImageFilter.FIND_EDGES).point(lambda v: 40 if v > 60 else 0)
    img = Image.composite(Image.new("RGB", img.size, (30, 20, 12)), img, crack)
    img = Image.blend(img, Image.new("RGB", img.size, (120, 90, 40)), 0.08)
    img.save(os.path.join(OUT, "whitlock_arms.png"))


def spines(w=128, h=512):
    img = Image.new("RGB", (w * len(BOOKS), h))
    for i, (col, emb) in enumerate(BOOKS):
        base = TINCT[col]
        sp = aged(h, tuple(min(255, int(c * 1.15) + 8) for c in base), 30 + i, edge=0.45, spots=6).resize((w, h))
        # keep the leather's colour true (aging lightens it towards tan): black must read as black
        sp = Image.blend(sp, Image.new("RGB", sp.size, base), 0.55 if col == "black" else 0.35)
        d = ImageDraw.Draw(sp)
        for y in (0.08, 0.11, 0.86, 0.89):
            d.rectangle([0, h * y, w, h * y + 6], fill=GOLD)
        for y in (0.2, 0.62):  # raised bands
            d.rectangle([0, h * y, w, h * y + 14], fill=tuple(int(c * 0.7) for c in base))
            d.line([0, h * y, w, h * y], fill=GOLD, width=3)
            d.line([0, h * y + 14, w, h * y + 14], fill=GOLD, width=3)
        draw_emblem(sp, emb, w / 2, h * 0.41, w * 0.7, GOLD, sp.getpixel((int(w / 2), int(h * 0.3))))
        img.paste(sp, (i * w, 0))
    img.save(os.path.join(OUT, "book_spines.png"))


def slides(size=512):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    disc = aged(size, (246, 232, 196), 41, edge=0.25, spots=8).convert("RGBA")
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).ellipse([8, 8, size - 8, size - 8], fill=255)
    img = Image.composite(disc, img, mask)
    d = ImageDraw.Draw(img, "RGBA")
    c = size / 2
    ink = (35, 25, 18, 255)
    d.ellipse([c - size * 0.45, c - size * 0.45, c + size * 0.45, c + size * 0.45], outline=ink, width=6)
    font = ImageFont.truetype(SERIF, int(size * 0.075))
    for i, n in enumerate(["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]):
        a = math.radians(i * 30)
        r = size * 0.35
        tw = d.textbbox((0, 0), n, font=font)
        d.text((c + math.sin(a) * r - (tw[2] - tw[0]) / 2, c - math.cos(a) * r - (tw[3] + tw[1]) / 2), n,
               font=font, fill=ink)
    for i in range(60):
        a = math.radians(i * 6)
        r0 = 0.41 if i % 5 == 0 else 0.425
        d.line([c + math.sin(a) * r0 * size, c - math.cos(a) * r0 * size,
                c + math.sin(a) * 0.445 * size, c - math.cos(a) * 0.445 * size], fill=ink, width=4 if i % 5 == 0 else 2)
    # ten to eleven: minute hand on X (50 min), hour hand five-sixths of the way from X to XI
    minute, hour = 50, 10 + 50 / 60
    for ang, length, width in ((hour * 30, 0.22, 16), (minute * 6, 0.36, 9)):
        a = math.radians(ang)
        d.line([c - math.sin(a) * size * 0.05, c + math.cos(a) * size * 0.05,
                c + math.sin(a) * size * length, c - math.cos(a) * size * length], fill=(20, 14, 10, 255), width=width)
    d.ellipse([c - 14, c - 14, c + 14, c + 14], fill=(20, 14, 10, 255))
    small = ImageFont.truetype(SERIF, int(size * 0.034))
    for text, y in (("THE HOUR OF INVENTION", 0.575), ("- W.", 0.62)):
        tw = d.textlength(text, font=small)
        d.text((c - tw / 2, y * size), text, font=small, fill=(60, 35, 25, 255))
    for i, blur in enumerate((0, 4, 9, 16, 26)):
        out = img.filter(ImageFilter.GaussianBlur(blur)) if blur else img
        out.save(os.path.join(OUT, "slide_%d.png" % i))


if __name__ == "__main__":
    what = sys.argv[1:] or ["globe", "arms", "spines", "slides"]
    if "globe" in what:
        globe_map()
    if "arms" in what:
        arms()
    if "spines" in what:
        spines()
    if "slides" in what:
        slides()
    print("ok")
