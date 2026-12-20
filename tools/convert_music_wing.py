#!/usr/bin/env python3
"""One-off: the Music Room becomes the Music Wing (docs/LAYOUT_PLAN.md). A wide archway in its west
wall opens onto a new parlour with a fireplace, a card table, a drinks cabinet and the portrait.

- The portrait moves to the parlour; behind it now hangs the bird print (the bench's memory game
  needs someone looking at the parlour wall).
- Card table + mantel clock [new]: the King's and the Jack's pencilled hands set the clock (4:45);
  its base opens on the cabinet key (it used to be behind the portrait).
- Musical glasses [new]: tune the three ribboned glasses to the organ pipes of their colours; the
  drinks cabinet's lower door opens on the gramophone needle tin (it used to lie on the mantel).

    python3 tools/convert_music_wing.py

Node names of the puzzles that move stay the same (saves key on them)."""
import math
import os
import random
import re
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Raw, S, Builder, psa, q, remove_path, set_prop, sn  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
PATH = os.path.join(ROOT, "scenes", "levels", "music_room.tscn")
GEN = os.path.join(ROOT, "assets", "textures", "generated")
FONTS = os.path.join(ROOT, "assets", "fonts")

t = open(PATH).read()
assert "tune_glass" not in t, "already converted"
b = Builder()

# ---------------------------------------------------------------- the plan (metres)
# Music room: inner x -4.0..4.0, z -3.5..3.5, its west wall x -4.2..-4.0. The parlour: inner
# x -9.0..-4.2, z -3.5..3.5. The archway: z 0.9..2.7, 2.5 m high.
PX0, PX1, PZ0, PZ1 = -9.0, -4.2, -3.5, 3.5
ARCH_Z0, ARCH_Z1, ARCH_H = 0.9, 2.7, 2.5
H = 3.2
MANTEL_H = 1.31
FIRE = (PX0 + 0.39, -0.4)          # the fireplace's centre, against the west wall
CLOCK = (PX0 + 0.38, -0.4)
CABINET = (-6.6, PZ0 + 0.28)       # drinks cabinet against the north wall, facing south
TABLE = (-6.5, 1.4)
CLOCK_TARGET = 4 * 60 + 45         # the King's hour, the Jack's minutes
TUNE_RIBBONS = [  # ribbon, organ key (0 Ruby .. 5 Pearl), its colour
    ("ruby", 0, (0.85, 0.1, 0.15, 1)),
    ("emerald", 2, (0.1, 0.65, 0.3, 1)),
    ("sapphire", 3, (0.12, 0.3, 0.85, 1)),
]
MAX_WATER = 5


# ---------------------------------------------------------------- playing cards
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


CARDS = [  # name, rank, suit, colour, pencilled hand points at (hour on a clock face)
    ("King", "K", heart, (180, 30, 40), 4),
    ("Jack", "J", spade, (25, 25, 30), 9),
    ("Queen", "Q", diamond, (180, 30, 40), 2),
    ("Ace", "A", club, (25, 25, 30), 7),
]


def card_png(rank, suit, col, hour):
    w, h = 400, 560
    img = Image.new("RGB", (w, h), (246, 240, 226))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([6, 6, w - 7, h - 7], 28, outline=(170, 150, 120), width=4)
    serif = ImageFont.truetype(os.path.join(FONTS, "LibreBaskerville-Regular.ttf"), 70)
    for (x, y, rot) in ((48, 60, 0), (w - 48, h - 60, 180)):
        layer = Image.new("RGBA", (120, 170), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        ld.text((60, 45), rank, font=serif, fill=col, anchor="mm")
        suit(ld, 60, 120, 22, col)
        layer = layer.rotate(rot)
        img.paste(layer, (int(x - 60), int(y - 45)), layer)
    suit(d, w / 2, 150, 50, col)
    # The pencilled clock: a ring, twelve ticks, "12" on top, and one firm hand.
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


for nm, rank, suit, col, hour in CARDS:
    card_png(rank, suit, col, hour).save(os.path.join(GEN, f"card_{nm.lower()}.png"))

# ---------------------------------------------------------------- resources
b.ext("Script", "res://scripts/puzzles/tune_glass.gd", "tune_glass")
b.ext("Script", "res://scripts/puzzles/glass_set.gd", "glass_set")
b.ext("Script", "res://scripts/puzzles/clock_hands.gd", "clock_hands")
b.ext("Material", "res://materials/clock_dial.tres", "mat_clock_dial")
b.ext("Material", "res://materials/glass.tres", "mat_glass")
b.ext("Material", "res://materials/wallpaper_study.tres", "mat_wall_parlour")
b.ext("PackedScene", "res://scenes/decor/potted_plant.tscn", "decor_potted_plant")
for nm, *_ in CARDS:
    b.ext("Texture2D", f"res://assets/textures/generated/card_{nm.lower()}.png", f"tex_card_{nm.lower()}")

wood = E("mat_wood_polished")


def solid(name, parent, size, pos, mat, rot=None):
    path = b.N(name, "Node3D", parent, position=pos, **({"rotation_degrees": rot} if rot else {}))
    b.mesh("Mesh", path, b.box(f"{name}_mesh", mat, size))
    b.hitbox(path, b.boxshape(f"{name}_shape", size), layer=1, name="Body")
    return path


# ---------------------------------------------------------------- the archway
b.N("Archway", "CSGBox3D", "Room", operation=2, position=(-4.1, 0.005 + ARCH_H / 2, (ARCH_Z0 + ARCH_Z1) / 2),
    size=(0.6, ARCH_H, ARCH_Z1 - ARCH_Z0), material=E("mat_wood"))
AR = b.N("ArchTrim", "Node3D")
for nm, z in (("JambS", ARCH_Z1 + 0.05), ("JambN", ARCH_Z0 - 0.05)):
    b.mesh(nm, AR, b.box("arch_jamb", wood, (0.34, ARCH_H + 0.1, 0.1)), pos=(-4.1, (ARCH_H + 0.1) / 2, z))
b.mesh("Head", AR, b.box("arch_head", wood, (0.34, 0.14, ARCH_Z1 - ARCH_Z0 + 0.3)),
       pos=(-4.1, ARCH_H + 0.07, (ARCH_Z0 + ARCH_Z1) / 2))

# ---------------------------------------------------------------- the parlour's shell
P = b.N("Parlour", "CSGCombiner3D", use_collision="true")
cx, cz = (PX0 + PX1) / 2, (PZ0 + PZ1) / 2
w, d = PX1 - PX0, PZ1 - PZ0
for nm, pos, size, mat in [
        ("Floor", (cx, -0.1, cz), (w, 0.2, d + 0.2), E("mat_floor")),
        ("Ceiling", (cx, H + 0.1, cz), (w, 0.2, d + 0.2), E("mat_ceiling")),
        ("WallN", (cx, H / 2, PZ0 - 0.1), (w + 0.2, H, 0.2), E("mat_wall_parlour")),
        ("WallS", (cx, H / 2, PZ1 + 0.1), (w + 0.2, H, 0.2), E("mat_wall_parlour")),
        ("WallW", (PX0 - 0.1, H / 2, cz), (0.2, H, d), E("mat_wall_parlour")),
        # Its east side is the music room's west wall: papered to match on this side.
        ("WallE_N", (PX1 - 0.01, H / 2, (PZ0 + ARCH_Z0) / 2), (0.02, H, ARCH_Z0 - PZ0), E("mat_wall_parlour")),
        ("WallE_S", (PX1 - 0.01, H / 2, (ARCH_Z1 + PZ1) / 2), (0.02, H, PZ1 - ARCH_Z1), E("mat_wall_parlour")),
        ("WallE_Top", (PX1 - 0.01, (ARCH_H + H) / 2 + 0.07, (ARCH_Z0 + ARCH_Z1) / 2),
         (0.02, H - ARCH_H - 0.14, ARCH_Z1 - ARCH_Z0), E("mat_wall_parlour")),
        ("WainscotN", (cx, 0.5, PZ0 + 0.025), (w, 1.0, 0.05), E("mat_wainscot")),
        ("WainscotS", (cx, 0.5, PZ1 - 0.025), (w, 1.0, 0.05), E("mat_wainscot")),
        ("WainscotW", (PX0 + 0.025, 0.5, cz), (0.05, 1.0, d), E("mat_wainscot")),
        ("WainscotE_N", (PX1 - 0.045, 0.5, (PZ0 + ARCH_Z0 - 0.1) / 2), (0.05, 1.0, ARCH_Z0 - 0.1 - PZ0), E("mat_wainscot")),
        ("WainscotE_S", (PX1 - 0.045, 0.5, (ARCH_Z1 + 0.1 + PZ1) / 2), (0.05, 1.0, PZ1 - ARCH_Z1 - 0.1), E("mat_wainscot")),
        ("RailN", (cx, 1.02, PZ0 + 0.04), (w, 0.05, 0.08), E("mat_wood")),
        ("RailS", (cx, 1.02, PZ1 - 0.04), (w, 0.05, 0.08), E("mat_wood")),
        ("RailW", (PX0 + 0.04, 1.02, cz), (0.08, 0.05, d), E("mat_wood")),
        ("CorniceN", (cx, H - 0.06, PZ0 + 0.06), (w, 0.12, 0.12), E("mat_wood")),
        ("CorniceS", (cx, H - 0.06, PZ1 - 0.06), (w, 0.12, 0.12), E("mat_wood")),
        ("CorniceW", (PX0 + 0.06, H - 0.06, cz), (0.12, 0.12, d), E("mat_wood"))]:
    b.N(nm, "CSGBox3D", P, position=pos, size=size, material=mat)

b.N("ParlourLight", "OmniLight3D", position=(cx, 2.6, 0.3), light_color=(1, 0.85, 0.66, 1), light_energy=1.5,
    omni_range=6.5, shadow_enabled=True)
b.N("ParlourFireLight", "OmniLight3D", position=(FIRE[0] + 0.45, 0.45, FIRE[1]), light_color=(1, 0.55, 0.25, 1),
    light_energy=0.9, omni_range=3.2, shadow_enabled=False)

# ---------------------------------------------------------------- fireplace and the mantel clock
PD = b.N("ParlourDecor", "Node3D")
b.N("Fireplace", None, PD, inst="decor_fireplace", position=(FIRE[0], 0, FIRE[1]), rotation_degrees=(0, 90, 0))
b.N("Chandelier", None, PD, inst="decor_chandelier", position=(cx, 2.25, 0.3))
b.N("Rug", None, PD, inst="decor_rug", position=(TABLE[0], 0.002, TABLE[1]), rotation_degrees=(0, 90, 0))
b.N("Armchair", None, PD, inst="decor_armchair", position=(-7.75, 0, 2.7), rotation_degrees=(0, 125, 0))
b.N("SideTable", None, PD, inst="decor_side_table", position=(PX0 + 0.45, 0, -2.95))
b.N("Candlestick", None, PD, inst="decor_candlestick", position=(PX0 + 0.45, 0.725, -2.95))
b.N("Plant", None, PD, inst="decor_potted_plant", position=(PX0 + 0.45, 0, 3.0))
b.N("Plant2", None, PD, inst="decor_potted_plant", position=(PX1 - 0.4, 0, PZ1 - 0.4), rotation_degrees=(0, 60, 0))

CK = b.N("MantelClock", "Node3D", position=(CLOCK[0], MANTEL_H, CLOCK[1]), rotation_degrees=(0, 90, 0),
         script=E("inspectable"), view_offset=(0, 0.3, 0.6), focus_offset=(0, 0.27, 0),
         prompt=q("Look at the mantel clock"), clue_title=q("The parlour clock"),
         clue_text=q("A walnut mantel clock, stopped. Its base has a little brass-hinged door."))
case_w, case_d = 0.34, 0.2
b.mesh("Case", CK, b.sub("clock_case", "ArrayMesh", script=E("bevel"), material=wood, size=(case_w, 0.34, case_d),
                         bevel=0.02), pos=(0, 0.12 + 0.17, 0))
b.mesh("Cap", CK, b.sub("clock_cap", "ArrayMesh", script=E("bevel"), material=wood, size=(0.3, 0.06, 0.18), bevel=0.02),
       pos=(0, 0.49, 0))
b.mesh("Bezel", CK, b.cyl("clock_bezel", E("mat_brass"), 0.125, 0.02, seg=32), pos=(0, 0.3, case_d / 2),
       rot=(90, 0, 0))
b.N("Hands", "Node3D", CK, position=(0, 0.3, case_d / 2 + 0.012), script=E("clock_hands"), radius=0.11,
    target=CLOCK_TARGET, start=180, solved_flag=sn("parlour_clock_set"), dial_material=E("mat_clock_dial"),
    hand_material=E("mat_brass_dark"))
# The base: an open box with a little door that swings out once the clock is set.
for nm, size, pos in [("BaseBottom", (case_w, 0.015, case_d), (0, 0.0075, 0)),
                      ("BaseTop", (case_w, 0.015, case_d), (0, 0.1125, 0)),
                      ("BaseBack", (case_w, 0.12, 0.015), (0, 0.06, -case_d / 2 + 0.0075)),
                      ("BaseL", (0.015, 0.12, case_d), (-case_w / 2 + 0.0075, 0.06, 0)),
                      ("BaseR", (0.015, 0.12, case_d), (case_w / 2 - 0.0075, 0.06, 0))]:
    b.mesh(nm, CK, b.box(f"clock_{nm.lower()}", wood, size), pos=pos)
b.mesh("BaseInside", CK, b.box("clock_inside", E("mat_velvet"), (case_w - 0.03, 0.004, case_d - 0.03)),
       pos=(0, 0.017, 0))
door = b.N("BaseDoor", "Node3D", CK, position=(-case_w / 2 + 0.01, 0.06, case_d / 2), script=E("mover"),
           flag=sn("parlour_clock_set"), rotate_by_degrees=(0, -105, 0), duration=0.8, delay=1.6, sfx=sn("reveal"))
b.mesh("Leaf", door, b.box("clock_door_leaf", wood, (case_w - 0.02, 0.1, 0.012)), pos=((case_w - 0.02) / 2, 0, 0.006))
b.mesh("Knob", door, b.sub("clock_knob", "SphereMesh", material=E("mat_brass"), radius=0.008, height=0.016),
       pos=(case_w - 0.05, 0, 0.016))
b.label("Plate", CK, "SET BY THE DEAL", (0, 0.145, case_d / 2 + 0.002), px=0.0003, fs=40,
        color=(0.95, 0.82, 0.5, 1))
shell = b.N("Shell", "StaticBody3D", CK, collision_layer=3, collision_mask=0)
b.N("Shape", "CollisionShape3D", shell, position=(0, 0.33, 0), shape=S(b.boxshape("clock_shell", (case_w, 0.42, case_d))))
# Before the door opens, its key can't be seen or taken: a collider for the closed door, gone once open.
b.hitbox(door, b.boxshape("clock_door_block", (case_w - 0.02, 0.1, 0.02)), pos=((case_w - 0.02) / 2, 0, 0.006),
         layer=1, name="Body")

# ---------------------------------------------------------------- the card table
TB = b.N("CardTable", "Node3D", position=(TABLE[0], 0, TABLE[1]), rotation_degrees=(0, 90, 0), script=E("inspectable"),
         view_offset=(0, 1.45, 0.42), focus_offset=(0, 0.74, -0.02), prompt=q("Look at the cards"),
         clue_title=q("The last hand of whist"),
         clue_text=q("Four cards left face up on the card table, each with a little clock pencilled on it: the King's "
                     "hand points to 4, the Jack's to 9, the Queen's to 2, the Ace's to 7. Lady Whitlock's note: "
                     "\"I set the parlour clock by the deal. The King keeps the hours; the Jack minds the minutes.\""))
b.mesh("Top", TB, b.cyl("card_table_top", wood, 0.5, 0.04, seg=40), pos=(0, 0.72, 0))
b.mesh("Baize", TB, b.cyl("card_table_baize", S(b.sub("baize", "StandardMaterial3D", albedo_color=(0.1, 0.36, 0.2, 1),
                                                       roughness=0.95)), 0.44, 0.004, seg=40), pos=(0, 0.742, 0))
b.mesh("Pedestal", TB, b.cyl("card_table_ped", wood, 0.05, 0.68, seg=16, r2=0.07), pos=(0, 0.36, 0))
b.mesh("Foot", TB, b.cyl("card_table_foot", wood, 0.28, 0.05, seg=24, r2=0.3), pos=(0, 0.025, 0))
b.hitbox(TB, b.sub("card_table_body", "CylinderShape3D", radius=0.5, height=0.76), pos=(0, 0.38, 0), layer=1,
         name="Body")
for k, (nm, *_) in enumerate(CARDS):
    mat = b.sub(f"card_mat_{nm.lower()}", "StandardMaterial3D", albedo_texture=E(f"tex_card_{nm.lower()}"),
                roughness=0.7)
    quad = b.sub(f"card_{nm.lower()}", "QuadMesh", material=S(mat), size=(0.1, 0.14))
    x = -0.24 + k * 0.16
    b.mesh(f"Card{nm}", TB, quad, pos=(round(x, 3), 0.746, -0.06 + 0.02 * (k % 2)), rot=(-90, [4, -3, 6, -5][k], 0))
note_mat = b.sub("whist_note_mat", "StandardMaterial3D", albedo_color=(0.95, 0.92, 0.84, 1), roughness=0.9)
b.mesh("Note", TB, b.box("whist_note", S(note_mat), (0.22, 0.002, 0.12)), pos=(0.0, 0.745, 0.17), rot=(0, -4, 0))
b.label("NoteText", TB, "I set the parlour clock by the deal.\nThe King keeps the hours;\nthe Jack minds the minutes.\n— Lady W.",
        (0.0, 0.7475, 0.17), px=0.00026, font="font_hand", fs=40, color=(0.2, 0.18, 0.3, 1), rot=(-90, -4, 0))
b.hitbox(TB, b.boxshape("card_table_shell", (0.9, 0.06, 0.6)), pos=(0, 0.77, 0.02), layer=3, name="Shell")

# ---------------------------------------------------------------- the drinks cabinet and its glasses
cw, ch, cd = 1.2, 0.92, 0.44
DC = b.N("DrinksCabinet", "Node3D", position=(CABINET[0], 0, CABINET[1]), script=E("inspectable"),
         view_offset=(0, 1.5, 0.78), focus_offset=(0, 1.0, 0.0), prompt=q("Look at the glasses"),
         clue_title=q("Lady Whitlock's musical glasses"),
         clue_text=q("Six crystal glasses on the drinks cabinet, three tied with ribbons: ruby, emerald, sapphire. "
                     "A card: \"Each ribbon sings with the organ pipe of its own colour.\" More water, lower note."))
for nm, size, pos in [("Top", (cw + 0.04, 0.04, cd + 0.03), (0, ch - 0.02, 0.0)),
                      ("SideL", (0.04, ch - 0.04, cd), (-cw / 2 + 0.02, (ch - 0.04) / 2, 0)),
                      ("SideR", (0.04, ch - 0.04, cd), (cw / 2 - 0.02, (ch - 0.04) / 2, 0)),
                      ("Back", (cw - 0.08, ch - 0.04, 0.02), (0, (ch - 0.04) / 2, -cd / 2 + 0.01)),
                      ("Bottom", (cw - 0.08, 0.06, cd), (0, 0.03, 0)),
                      ("Shelf", (cw - 0.08, 0.03, cd), (0, 0.46, 0)),
                      ("PanelL", (0.27, 0.4, 0.02), (-0.43, 0.26, cd / 2 - 0.01)),
                      ("PanelR", (0.27, 0.4, 0.02), (0.43, 0.26, cd / 2 - 0.01))]:
    b.mesh(nm, DC, b.box(f"dcab_{nm.lower()}", wood, size), pos=pos)
b.hitbox(DC, b.boxshape("dcab_upper", (cw, ch - 0.46, cd)), pos=(0, (ch + 0.46) / 2, 0), layer=1, name="Body")
for nm, size, pos in [("BodyL", (0.04, 0.46, cd), (-cw / 2 + 0.02, 0.23, 0)),
                      ("BodyR", (0.04, 0.46, cd), (cw / 2 - 0.02, 0.23, 0)),
                      ("BodyBack", (cw, 0.46, 0.04), (0, 0.23, -cd / 2 + 0.02)),
                      ("BodyPanelL", (0.3, 0.46, 0.04), (-0.45, 0.23, cd / 2 - 0.02)),
                      ("BodyPanelR", (0.3, 0.46, 0.04), (0.45, 0.23, cd / 2 - 0.02))]:
    b.hitbox(DC, b.boxshape(f"dcab_{nm.lower()}", size), pos=pos, layer=1, name=nm)
# Bottles behind glass doors on the upper shelf would be nice; for now a decanter and bottles on top.
bottle_mat = b.sub("bottle_mat", "StandardMaterial3D", albedo_color=(0.25, 0.4, 0.2, 0.85), roughness=0.15,
                   transparency=1)
amber = b.sub("decanter_mat", "StandardMaterial3D", albedo_color=(0.75, 0.42, 0.1, 0.8), roughness=0.1, transparency=1)
b.mesh("Decanter", DC, b.cyl("decanter", S(amber), 0.06, 0.2, seg=16, r2=0.075), pos=(-0.5, ch + 0.1, -0.1))
b.mesh("Stopper", DC, b.sub("stopper", "SphereMesh", material=E("mat_glass"), radius=0.03, height=0.06),
       pos=(-0.5, ch + 0.23, -0.1))
for k, (bx, bh, col) in enumerate([(-0.38, 0.3, (0.45, 0.12, 0.15, 0.85)), (-0.26, 0.26, (0.2, 0.35, 0.2, 0.85)),
                                   (0.3, 0.32, (0.6, 0.45, 0.15, 0.85)), (0.4, 0.22, (0.25, 0.25, 0.4, 0.85))]):
    bm = b.sub(f"shelf_bottle_mat_{k}", "StandardMaterial3D", albedo_color=col, roughness=0.15, transparency=1)
    b.mesh(f"ShelfBottle{k}", DC, b.cyl(f"shelf_bottle_{k}", S(bm), 0.035, bh, seg=12), pos=(bx, 0.475 + bh / 2, -0.05))
b.mesh("Bottle", DC, b.cyl("bottle", S(bottle_mat), 0.04, 0.28, seg=12), pos=(0.52, ch + 0.14, -0.12))
# The lower door: swings open once the ribboned glasses are tuned.
cdoor = b.N("LowerDoor", "Node3D", DC, position=(-0.29, 0.26, cd / 2 - 0.005), script=E("mover"),
            flag=sn("glasses_tuned"), rotate_by_degrees=(0, -100, 0), duration=1.0, delay=1.4, sfx=sn("reveal"))
b.mesh("Leaf", cdoor, b.box("dcab_door", wood, (0.58, 0.4, 0.02)), pos=(0.29, 0, 0.01))
b.mesh("Knob", cdoor, b.sub("dcab_knob", "SphereMesh", material=E("mat_brass"), radius=0.014, height=0.028),
       pos=(0.53, 0.0, 0.03))
b.hitbox(cdoor, b.boxshape("dcab_door_shape", (0.58, 0.4, 0.03)), pos=(0.29, 0, 0.01), layer=1, name="Body")
# The glasses.
GL = b.N("Glasses", "Node3D", DC, position=(0, ch, 0.06), script=E("glass_set"), solved_flag=sn("glasses_tuned"))
glass_mesh = b.cyl("tune_glass", E("mat_glass"), 0.045, 0.15, seg=20, r2=0.034)
foot_mesh = b.cyl("tune_glass_foot", E("mat_glass"), 0.032, 0.006, seg=16)
water_tint = b.sub("tune_water_mat", "StandardMaterial3D", albedo_color=(0.42, 0.68, 0.92, 0.7), roughness=0.05,
                   metallic_specular=0.9, transparency=1)
water_mesh = b.cyl("tune_water", S(water_tint), 0.038, 1.0, seg=16, r2=0.033)
glass_hit = b.boxshape("tune_glass_hit", (0.13, 0.2, 0.13))
rnd = random.Random(5)
order = ["plain", "ruby", "plain", "emerald", "sapphire", "plain"]
starts = {"ruby": 1, "emerald": 5, "sapphire": 0}
plain_water = [2, 4, 3]
pi = 0
for k, kind in enumerate(order):
    x = -0.4 + k * 0.16
    props = dict(position=(round(x, 3), 0.0, 0.0), script=E("tune_glass"), max_water=MAX_WATER,
                 water_base=0.012, water_height=0.12)
    rib = next((r for r in TUNE_RIBBONS if r[0] == kind), None)
    if rib:
        props.update(water=starts[kind], target_water=MAX_WATER - rib[1], prompt=q(f"Tap the {kind} glass"))
        assert starts[kind] != MAX_WATER - rib[1]
    else:
        props.update(water=plain_water[pi], prompt=q("Tap the glass"))
        pi += 1
    g = b.N(f"Glass{k}", "Node3D", GL, **props)
    b.mesh("Bowl", g, glass_mesh, pos=(0, 0.081, 0))
    b.mesh("Foot", g, foot_mesh, pos=(0, 0.003, 0))
    b.mesh("Water", g, water_mesh, pos=(0, 0.06, 0))
    if rib:
        rmat = b.sub(f"ribbon_{kind}", "StandardMaterial3D", albedo_color=rib[2], roughness=0.5)
        b.mesh("Ribbon", g, b.cyl(f"ribbon_band_{kind}", S(rmat), 0.0462, 0.01, seg=20, r2=0.0456),
               pos=(0, 0.125, 0))
        b.mesh("Bow", g, b.box(f"ribbon_bow_{kind}", S(rmat), (0.032, 0.016, 0.006)), pos=(0, 0.125, 0.047),
               rot=(0, 0, 18))
    b.hitbox(g, glass_hit, pos=(0, 0.1, 0.0))
card_mat = b.sub("glasses_card_mat", "StandardMaterial3D", albedo_color=(0.96, 0.93, 0.86, 1), roughness=0.9)
b.mesh("Card", DC, b.box("glasses_card", S(card_mat), (0.2, 0.12, 0.004)), pos=(0.0, ch + 0.07, -0.16),
       rot=(-12, 0, 0))
b.label("CardText", DC, "Each ribbon sings with the\norgan pipe of its own colour.\n— Lady W.",
        (0.0, ch + 0.07, -0.1575), px=0.00026, font="font_hand", fs=40, color=(0.2, 0.18, 0.3, 1), rot=(-12, 0, 0))
dshell = b.N("Shell", "StaticBody3D", DC, collision_layer=3, collision_mask=0)
b.N("Shape", "CollisionShape3D", dshell, position=(0, ch + 0.12, 0.02),
    shape=S(b.boxshape("dcab_shell", (cw, 0.26, cd))))

# ---------------------------------------------------------------- hints
HINTS = [
    ("Glasses", "The musical glasses", "", "glasses_tuned", "DrinksCabinet", [
        "Six glasses on the parlour's drinks cabinet, three tied with ribbons. The card beside them says each "
        "ribbon sings with the organ pipe of its own colour.",
        "Tap a glass to hear it; pour to change its note: more water, lower note. Play the organ key of the same "
        "colour and match it by ear. Quickest with one of you at the organ and one at the glasses.",
        "Ruby is the organ's lowest key: fill the ruby glass right up (5). Emerald: 3. Sapphire: 2.",
    ]),
]
for nm, title, req, done, spot, tiers in HINTS:
    props = dict(script=E("hint"), title=q(title))
    if req:
        props["requires_flag"] = sn(req)
    props.update(done_flag=sn(done), tiers=psa(tiers), spot=Raw(f'NodePath("../../{spot}")'))
    b.N(nm, "Node", "Hints", **props)


def set_hint(name, **props):
    global t
    hdr = f'[node name="{name}" type="Node" parent="Hints"]'
    for k, v in props.items():
        t = set_prop(t, hdr, k, v)


set_hint("Portrait", title=q("The parlour clock"), tiers=psa([
    "The cabinet by the piano has a locked drawer. Its key is in the parlour, through the arch.",
    "The cards on the parlour's card table each have a little clock pencilled on them. The note beside them "
    "says which cards set the mantel clock.",
    "The King's pencilled hand gives the hour (4), the Jack's the minutes (9 on the dial: 45). Set the mantel "
    "clock to 4:45: its base opens on the cabinet key."]), spot=Raw('NodePath("../../MantelClock")'))
set_hint("Bench", tiers=psa([
    "The piano bench lid hides six cards, face down. It's a memory game: turn two over at a time.",
    "Three cards show a bird's shape, three show a bird's name. A shape pairs with its own name.",
    "The bird print hangs in the parlour, behind the portrait: slide the portrait aside. One of you look at the "
    "print while the other turns cards.",
    "Top row: OWL, lark shape, NIGHTINGALE. Bottom row: owl shape, LARK, nightingale shape."]))
set_hint("Gramophone", tiers=psa([
    "The gramophone on the cabinet has a record but no needle.",
    "The needle tin is shut in the parlour's drinks cabinet. The musical glasses on top of it open it.",
    "Fit the needles to the tone arm (look at the gramophone, holding the tin), then turn the crank and listen."]))
t = t.replace("mind the print by the window: it knows them all.",
              "mind the print behind the composer's portrait in the parlour: it knows them all.")
assert "composer's portrait in the parlour" in t

# ---------------------------------------------------------------- moves
t = remove_path(t, "Room/PortraitNiche")
t = remove_path(t, "NicheBack")


def move(name, pos, rot=None, **extra):
    global t
    hdr = re.search(r'\[node name="%s" [^\]]*parent="\."[^\]]*\]' % name, t).group(0)
    t = set_prop(t, hdr, "position", "Vector3(%s, %s, %s)" % tuple(round(v, 4) for v in pos))
    if rot is not None:
        t = set_prop(t, hdr, "rotation_degrees", "Vector3(%s, %s, %s)" % rot)
    for k, v in extra.items():
        t = set_prop(t, hdr, k, v)


# The portrait hangs on the parlour side of the shared wall, north of the arch, and slides north.
PORTRAIT_Z = -1.0
move("PortraitSlide", (PX1 - 0.08, 1.5, PORTRAIT_Z), (0, 180, 0), travel="0.85")
move("PortraitRail", (PX1 - 0.035, 1.99, PORTRAIT_Z - 0.42))
move("BirdPrint", (PX1 - 0.016, 1.55, PORTRAIT_Z), (0, -90, 0), scale="Vector3(0.75, 0.75, 0.75)")
# The cabinet key waits in the mantel clock's base (clock-local (0, 0.05, 0.02), facing +X).
move("CabinetKey", (CLOCK[0] + 0.02, MANTEL_H + 0.045, CLOCK[1]), (0, 90, 0),
     requires_flag='&"parlour_clock_set"', scale="Vector3(1.4, 1.4, 1.4)")
# The needle tin waits in the drinks cabinet's lower cupboard.
move("Needles", (CABINET[0] + 0.05, 0.1, CABINET[1] + 0.13), (0, 25, 0), requires_flag='&"glasses_tuned"')
hdr = '[node name="Books" parent="Decor" instance=ExtResource("decor_old_books")]'
t = set_prop(t, hdr, "position", "Vector3(%s, 0, 2.95)" % (PX0 + 0.5))

t = b.apply(t)
open(PATH, "w").write(t)
print("music wing: clock target", CLOCK_TARGET, "glass targets",
      {r[0]: MAX_WATER - r[1] for r in TUNE_RIBBONS})
