"""One-off: the parlour clock becomes a little whist deduction.

Before, the note said "the King keeps the hours; the Jack minds the minutes" and the King's and Jack's
pencilled hands were the answer: nothing to work out. Now four ordinary cards lie on the table, each with
one pencilled hand, and Lady Whitlock's note says whose card sets which hand without saying who held what:

    My Lord's card keeps the hours; Hobbs's, the minutes.
    Hobbs and I held the same colour, and mine was the higher.
    Mrs. Pell held the highest card at the table.

Mrs. Pell has the Queen of spades (the highest). Lady W. and Hobbs share a colour: not black (she'd need
the Queen), so red, her 7 of hearts over his 3 of diamonds. My Lord is left with the 10 of clubs.
10 of clubs → 4, 3 of diamonds → 9 (45 minutes): 4:45, the clock's target as before.
"""
import itertools
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GEN = os.path.join(ROOT, "assets", "textures", "generated")
FONTS = os.path.join(ROOT, "assets", "fonts")
SCENE = os.path.join(ROOT, "scenes", "levels", "music_room.tscn")
RED, BLACK = (180, 30, 40), (25, 25, 30)


def heart(d, cx, cy, s, col):
    d.ellipse([cx - s, cy - s * 0.9, cx, cy + s * 0.1], fill=col)
    d.ellipse([cx, cy - s * 0.9, cx + s, cy + s * 0.1], fill=col)
    d.polygon([(cx - s * 0.98, cy - s * 0.25), (cx + s * 0.98, cy - s * 0.25), (cx, cy + s * 1.1)], fill=col)


def diamond(d, cx, cy, s, col):
    d.polygon([(cx, cy - s * 1.1), (cx + s * 0.75, cy), (cx, cy + s * 1.1), (cx - s * 0.75, cy)], fill=col)


def spade(d, cx, cy, s, col):
    d.ellipse([cx - s, cy - s * 0.2, cx, cy + s * 0.8], fill=col)
    d.ellipse([cx, cy - s * 0.2, cx + s, cy + s * 0.8], fill=col)
    d.polygon([(cx - s * 0.98, cy + s * 0.35), (cx + s * 0.98, cy + s * 0.35), (cx, cy - s * 1.1)], fill=col)
    d.polygon([(cx, cy + s * 0.4), (cx - s * 0.4, cy + s * 1.2), (cx + s * 0.4, cy + s * 1.2)], fill=col)


def club(d, cx, cy, s, col):
    r = s * 0.48
    for ox, oy in ((0, -0.55), (-0.55, 0.15), (0.55, 0.15)):
        d.ellipse([cx + ox * s - r, cy + oy * s - r, cx + ox * s + r, cy + oy * s + r], fill=col)
    d.polygon([(cx, cy), (cx - s * 0.4, cy + s * 1.1), (cx + s * 0.4, cy + s * 1.1)], fill=col)


# Old node/texture name, new rank, value, suit, colour, pencilled hand (hour on a clock face).
CARDS = [
    ("king", "7", 7, heart, RED, 2),     # Lady W.'s
    ("jack", "Q", 12, spade, BLACK, 7),  # Mrs. Pell's
    ("queen", "3", 3, diamond, RED, 9),  # Hobbs's: the minutes
    ("ace", "10", 10, club, BLACK, 4),   # My Lord's: the hours
]
NOTE = ("I set the parlour clock by our last hand.\nWe each pencilled a hand on our card:\n"
        "My Lord's keeps the hours, Hobbs's the minutes.\nHobbs and I held the same colour,\nand mine "
        "was the higher.\nMrs. Pell held the highest card of all.\n— Lady W.")


def solve():
    """Brute-force the note's rules over every deal; there must be exactly one."""
    people = ["lady", "lord", "hobbs", "pell"]
    found = []
    for perm in itertools.permutations(CARDS):
        own = dict(zip(people, perm))
        if (own["lady"][4] == own["hobbs"][4] and own["lady"][2] > own["hobbs"][2]
                and own["pell"][2] == max(c[2] for c in CARDS)):
            found.append(own)
    assert len(found) == 1, found
    return found[0]["lord"][5], found[0]["hobbs"][5] * 5


def card_png(rank, suit, col, hour):
    w, h = 400, 560
    img = Image.new("RGB", (w, h), (246, 240, 226))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([6, 6, w - 7, h - 7], 28, outline=(170, 150, 120), width=4)
    serif = ImageFont.truetype(os.path.join(FONTS, "LibreBaskerville-Regular.ttf"), 70 if len(rank) == 1 else 58)
    for (x, y, rot) in ((48, 60, 0), (w - 48, h - 60, 180)):
        layer = Image.new("RGBA", (120, 170), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.text((60, 45), rank, font=serif, fill=col, anchor="mm")
        suit(ld, 60, 120, 22, col)
        layer = layer.rotate(rot)
        img.paste(layer, (int(x - 60), int(y - 45)), layer)
    suit(d, w / 2, 150, 50, col)
    cx, cy, r = w / 2, 370, 115
    pencil = (95, 95, 100)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=pencil, width=5)
    for k in range(12):
        a = k * math.tau / 12
        r0 = r - (22 if k % 3 == 0 else 12)
        d.line([(cx + r0 * math.sin(a), cy - r0 * math.cos(a)), (cx + (r - 4) * math.sin(a), cy - (r - 4) * math.cos(a))],
               fill=pencil, width=5 if k % 3 == 0 else 3)
    hand = ImageFont.truetype(os.path.join(FONTS, "NothingYouCouldDo-Regular.ttf"), 34)
    d.text((cx, cy - r + 42), "12", font=hand, fill=pencil, anchor="mm")
    a = hour * math.tau / 12
    tip = (cx + (r - 26) * math.sin(a), cy - (r - 26) * math.cos(a))
    d.line([(cx, cy), tip], fill=(60, 60, 66), width=9)
    side = 18
    back = (cx + (r - 58) * math.sin(a), cy - (r - 58) * math.cos(a))
    nx, ny = math.cos(a), math.sin(a)
    d.polygon([tip, (back[0] + nx * side, back[1] + ny * side), (back[0] - nx * side, back[1] - ny * side)],
              fill=(60, 60, 66))
    d.ellipse([cx - 10, cy - 10, cx + 10, cy + 10], fill=(60, 60, 66))
    return img


def main():
    h, m = solve()
    assert (h, m) == (4, 45), (h, m)
    t = open(SCENE).read()
    names = {"7": "seven", "Q": "queen", "3": "three", "10": "ten"}
    for old, rank, _v, suit, col, hour in CARDS:
        new = f"whist_{names[rank]}"
        card_png(rank, suit, col, hour).save(os.path.join(GEN, f"card_{new}.png"))
        t = t.replace(f'res://assets/textures/generated/card_{old}.png', f'res://assets/textures/generated/card_{new}.png')
        old_png = os.path.join(GEN, f"card_{old}.png")
        for p in (old_png, old_png + ".import"):
            if os.path.exists(p):
                os.remove(p)
    tb = '[node name="CardTable" type="Node3D" parent="."]'
    t = set_prop(t, tb, "clue_text", q(
        "Four cards left face up on the card table, each with one clock hand pencilled on it: the 7 of hearts "
        "points to 2, the Queen of spades to 7, the 3 of diamonds to 9, the 10 of clubs to 4. Lady Whitlock's "
        "note: \"I set the parlour clock by our last hand. We each pencilled a hand on our card: My Lord's keeps "
        "the hours, Hobbs's the minutes. Hobbs and I held the same colour, and mine was the higher. Mrs. Pell "
        "held the highest card of all.\""))
    nt = '[node name="NoteText" type="Label3D" parent="CardTable"]'
    i = t.index(nt)
    j = t.index('text = "', i)
    k = t.index('"\n', j + 8)
    t = t[:j] + 'text = "' + NOTE + t[k:]
    t = set_prop(t, nt, "pixel_size", "0.00013")
    hdr = '[node name="Portrait" type="Node" parent="Hints"]'
    t = set_prop(t, hdr, "tiers", psa([
        "The cabinet by the piano has a locked drawer. Its key is in the parlour, through the arch.",
        "Each card on the parlour's card table has one clock hand pencilled on it. Lady Whitlock's note says "
        "whose card sets the hours and whose the minutes, but not who held which card: work it out from her "
        "two other remarks.",
        "Mrs. Pell held the highest card: the Queen. If Lady Whitlock and Hobbs shared black she'd hold the "
        "Queen herself, so they held the reds: her 7 of hearts, his 3 of diamonds. That leaves His Lordship "
        "the 10 of clubs.",
        "The 10 of clubs points to 4 (the hour), the 3 of diamonds to 9 (45 minutes). Set the mantel clock to "
        "4:45: its base opens on the cabinet key."]))
    open(SCENE, "w").write(t)
    print("whist: My Lord's hand", h, "Hobbs's minutes", m)


if __name__ == "__main__":
    main()
