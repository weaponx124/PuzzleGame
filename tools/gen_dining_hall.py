#!/usr/bin/env python3
"""Writes scenes/levels/dining_hall.tscn: the Dining Hall and the butler's pantry beside it.

    python3 tools/gen_dining_hall.py scenes/levels/dining_hall.tscn

The puzzle web (see docs/DINING_HALL_REVIEW.md for the solutions and the knobs to tweak):
  photograph  four things moved since the old photo on the east wall -> sideboard drawer: large gear
  gear train  the pantry's dumbwaiter crank, three empty pegs -> dumbwaiter: the butler's notes
  seating     eight place cards, rules split over two notes -> the epergne: starting handle
  telegraph   taps a word in Morse; the chart is by the fire. R. wires it shifted one letter on for each
              room he had already robbed (the clerk's pad says so): FIPP, four back, is BELL
              -> bureau letter lock: R.'s letter
  shadows     turn the sculpture under the lamp until its shadow reads -> wine cabinet: marbles
  bell engine finale: handle + marbles, flip the gates so the marbles ring R.'s tune
"""
import itertools
import os
import math
import random
import sys

OUT = sys.argv[1]
sys.path.insert(0, os.path.dirname(__file__))
from convert_handwriting import handwriting  # noqa: E402

EXT = [
    ("Script", "res://scripts/levels/level.gd", "level"),
    ("Script", "res://scripts/interaction/inspectable.gd", "inspectable"),
    ("Script", "res://scripts/interaction/item_socket.gd", "socket"),
    ("Script", "res://scripts/interaction/flag_mover.gd", "mover"),
    ("Script", "res://scripts/interaction/pickup.gd", "pickup"),
    ("Script", "res://scripts/interaction/readable.gd", "readable"),
    ("Script", "res://scripts/interaction/hint.gd", "hint"),
    ("Script", "res://scripts/puzzles/code_lock.gd", "code_lock"),
    ("Script", "res://scripts/puzzles/keypad.gd", "keypad"),
    ("Script", "res://scripts/puzzles/swivel.gd", "swivel"),
    ("Script", "res://scripts/puzzles/swivel_set.gd", "swivel_set"),
    ("Script", "res://scripts/puzzles/gear_board.gd", "gear_board"),
    ("Script", "res://scripts/puzzles/gear_peg.gd", "gear_peg"),
    ("Script", "res://scripts/puzzles/gear_crank.gd", "gear_crank"),
    ("Script", "res://scripts/puzzles/seating_plan.gd", "seating_plan"),
    ("Script", "res://scripts/puzzles/place_card.gd", "place_card"),
    ("Script", "res://scripts/puzzles/moved_set.gd", "moved_set"),
    ("Script", "res://scripts/puzzles/moved_object.gd", "moved_object"),
    ("Script", "res://scripts/puzzles/telegraph.gd", "telegraph"),
    ("Script", "res://scripts/puzzles/bell_engine.gd", "bell_engine"),
    ("Script", "res://scripts/puzzles/bell_gate.gd", "bell_gate"),
    ("Script", "res://scripts/puzzles/engine_start.gd", "engine_start"),
    ("Script", "res://scripts/art/bevel_box_mesh.gd", "bevel"),
    ("Script", "res://scripts/art/panel_frame.gd", "panel_frame"),
    ("Script", "res://scripts/art/gear_visual.gd", "gear_visual"),
    ("PackedScene", "res://scenes/props/dial.tscn", "dial"),
    ("Resource", "res://items/gear_small.tres", "it_gear_s"),
    ("Resource", "res://items/gear_medium.tres", "it_gear_m"),
    ("Resource", "res://items/gear_large.tres", "it_gear_l"),
    ("Resource", "res://items/starting_handle.tres", "it_handle"),
    ("Resource", "res://items/marbles.tres", "it_marbles"),
    ("Resource", "res://items/ticker_tape.tres", "it_tape"),
    ("Resource", "res://items/sugar_tongs.tres", "it_tongs"),
    ("Resource", "res://items/gilt_corkscrew.tres", "it_corkscrew"),
    ("Resource", "res://items/napkin_ring.tres", "it_napkin"),
    ("Texture2D", "res://assets/textures/generated/morse_chart.png", "tex_morse"),
    ("Texture2D", "res://assets/textures/generated/bell_plaques.png", "tex_plaques"),
    ("Texture2D", "res://assets/textures/generated/photograph.png", "tex_photo"),
    ("Material", "res://materials/ceiling.tres", "mat_ceiling"),
    ("Material", "res://materials/floor_parquet.tres", "mat_floor"),
    ("Material", "res://materials/floor_tiles.tres", "mat_tiles"),
    ("Material", "res://materials/wallpaper_dining.tres", "mat_wall"),
    ("Material", "res://materials/wall_workshop.tres", "mat_plaster"),
    ("Material", "res://materials/wainscot.tres", "mat_wainscot"),
    ("Material", "res://materials/wood.tres", "mat_wood"),
    ("Material", "res://materials/wood_polished.tres", "mat_wood_polished"),
    ("Material", "res://materials/brass.tres", "mat_brass"),
    ("Material", "res://materials/brass_dark.tres", "mat_brass_dark"),
    ("Material", "res://materials/iron.tres", "mat_iron"),
    ("Material", "res://materials/silver.tres", "mat_silver"),
    ("Material", "res://materials/stone.tres", "mat_stone"),
    ("Material", "res://materials/void.tres", "mat_void"),
    ("Material", "res://materials/paper.tres", "mat_paper"),
    ("Material", "res://materials/velvet.tres", "mat_velvet"),
    ("Material", "res://materials/leather.tres", "mat_leather"),
    ("Material", "res://materials/glass.tres", "mat_glass"),
    ("Material", "res://materials/hedge.tres", "mat_hedge"),
    ("Material", "res://materials/clock_dial.tres", "mat_clock_dial"),
    ("FontFile", "res://assets/fonts/NothingYouCouldDo-Regular.ttf", "font_hand"),
    ("FontFile", "res://assets/fonts/LibreBaskerville-Regular.ttf", "font_serif"),
    ("PackedScene", "res://scenes/decor/fireplace.tscn", "decor_fireplace"),
    ("PackedScene", "res://scenes/decor/chandelier.tscn", "decor_chandelier"),
    ("PackedScene", "res://scenes/decor/rug.tscn", "decor_rug"),
    ("PackedScene", "res://scenes/decor/candlestick.tscn", "decor_candlestick"),
    ("PackedScene", "res://scenes/decor/teacup.tscn", "decor_teacup"),
    ("PackedScene", "res://scenes/decor/potted_plant.tscn", "decor_plant"),
    ("PackedScene", "res://scenes/decor/portrait.tscn", "decor_portrait"),
    ("PackedScene", "res://scenes/fx/dust.tscn", "fx_dust"),
]

SUBS = []
_sub_ids = set()


def sub(sid, typ, **props):
    if sid in _sub_ids:
        return sid
    _sub_ids.add(sid)
    s = f'[sub_resource type="{typ}" id="{sid}"]\n'
    for k, v in props.items():
        s += f"{k} = {fmt(v)}\n"
    SUBS.append(s)
    return sid


def fmt(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        return ("%.4f" % v).rstrip("0").rstrip(".") if "." in "%.4f" % v else str(v)
    if isinstance(v, tuple):
        if len(v) == 3:
            return "Vector3(%s)" % ", ".join(fmt(float(c)) for c in v)
        if len(v) == 2:
            return "Vector2(%s)" % ", ".join(fmt(float(c)) for c in v)
        if len(v) == 4:
            return "Color(%s)" % ", ".join(fmt(float(c)) for c in v)
    return str(v)


class Raw(str):
    pass


def E(i):
    return Raw(f'ExtResource("{i}")')


def S(i):
    return Raw(f'SubResource("{i}")')


def sn(s):
    return Raw(f'&"{s}"')


def q(s):
    return Raw('"' + s.replace('"', '\\"') + '"')


def bevel(sid, mat, size, b=None):
    return sub(sid, "ArrayMesh", script=E("bevel"), material=mat, size=size,
               bevel=b if b is not None else round(min(size) * 0.12, 5))


def boxmesh(sid, mat, size):
    return sub(sid, "BoxMesh", material=mat, size=size)


def cyl(sid, mat, r, h, seg=24, r2=None):
    return sub(sid, "CylinderMesh", material=mat, top_radius=r, bottom_radius=r2 if r2 is not None else r,
               height=h, radial_segments=seg)


def boxshape(sid, size):
    return sub(sid, "BoxShape3D", size=size)


NODES = []


def N(name, typ=None, parent=".", inst=None, **props):
    s = f'[node name="{name}"'
    if typ:
        s += f' type="{typ}"'
    if parent is not None:
        s += f' parent="{parent}"'
    if inst:
        s += f' instance=ExtResource("{inst}")'
    s += "]\n"
    for k, v in props.items():
        k = k.replace("__", "/")
        s += f"{k} = {fmt(v)}\n"
    NODES.append(s)
    return name


def mesh(name, parent, m, pos=None, rot=None, **kw):
    p = {}
    if pos:
        p["position"] = pos
    if rot:
        p["rotation_degrees"] = rot
    p.update(kw)
    p["mesh"] = S(m)
    return N(name, "MeshInstance3D", parent, **p)


def body(name, parent, shape, pos=None, layer=1):
    N(name, "StaticBody3D", parent, **({"collision_layer": layer, "collision_mask": 0} if layer != 1 else {}))
    path = name if parent == "." else f"{parent}/{name}"
    p = {"position": pos} if pos else {}
    N("Shape", "CollisionShape3D", path, **p, shape=S(shape))


def csg(name, pos, size, mat, op=None):
    p = {}
    if op:
        p["operation"] = op
    p.update(position=pos, size=size, material=E(mat))
    N(name, "CSGBox3D", "Room", **p)


def label(name, parent, text, pos, size_px=0.0006, font="font_serif", fs=56, color=(0.98, 0.9, 0.7, 1), rot=None):
    p = {"font": E(font), "position": pos}
    if rot:
        p["rotation_degrees"] = rot
    if font == "font_hand":  # thin pen strokes: render big and thicken (see convert_handwriting.py)
        fs, size_px, ol, color = handwriting(fs, size_px, color)
        p.update(pixel_size=round(size_px, 6), text=q(text), font_size=fs, outline_size=ol, modulate=color,
                 outline_modulate=color)
        N(name, "Label3D", parent, **p)
        return
    p.update(pixel_size=size_px, text=q(text), font_size=fs, modulate=color, outline_size=0)
    N(name, "Label3D", parent, **p)



def hitbox(parent, sid, size, pos=None, layer=2):
    boxshape(sid, size)
    body("Hitbox", parent, sid, pos, layer=layer)


def quad(sid, mat, w, h):
    return sub(sid, "QuadMesh", material=mat, size=Raw("Vector2(%s, %s)" % (fmt(float(w)), fmt(float(h)))))


def emissive(sid, color, energy=0.05):
    return sub(sid, "StandardMaterial3D", albedo_color=color, emission_enabled=True,
               emission=color, emission_energy_multiplier=energy, roughness=0.3)


def readable(name, parent, pos, rot, title, text, size=(0.16, 0.002, 0.11), read_flag=None, requires=None,
             mesh_id="note_mesh"):
    p = {"position": pos}
    if rot:
        p["rotation_degrees"] = rot
    p.update(script=E("readable"), title=q(title), text=q(text))
    if read_flag:
        p["read_flag"] = sn(read_flag)
    if requires:
        p["requires_flag"] = sn(requires)
    N(name, "Node3D", parent, **p)
    path = name if parent == "." else f"{parent}/{name}"
    bevel(mesh_id, E("mat_paper"), size, 0.0003)
    mesh("Paper", path, mesh_id)
    hitbox(path, mesh_id + "_shape", (size[0] + 0.08, 0.08, size[2] + 0.08), (0, 0.03, 0))


def pickup(name, parent, item, pos, rot=(-90, 0, 0), radius=0.06, requires=None, **kw):
    p = {"position": pos, "rotation_degrees": rot, "script": E("pickup"), "item": E(item), "pick_radius": radius}
    if requires:
        p["requires_flag"] = sn(requires)
    p.update(kw)
    N(name, "Node3D", parent, **p)


# ================================================================ room shell
# Dining room: x -5..5, z -3.5..3.5, 3.6 high. Pantry: x 5.2..9.0, z -3.5..1.0, 2.8 high.
H, HP = 3.6, 2.8
PX0, PX1, PZ1 = 5.2, 9.0, 1.0
DOOR_Z = 0.2  # pantry doorway centre, in the wall at x 5.1
ROOT = "DiningHall"
N(ROOT, "Node3D", None, script=E("level"), title=q("The Dining Hall"), tier=5)

sub("env", "Environment", background_mode=1, background_color=(0.02, 0.03, 0.08, 1), ambient_light_source=2,
    ambient_light_color=(0.42, 0.4, 0.48, 1), ambient_light_energy=0.35, tonemap_mode=4, tonemap_exposure=1.1,
    ssao_enabled=True, ssao_radius=0.8, ssao_intensity=2.2, ssil_enabled=True, ssil_radius=3.0, ssil_intensity=1.0,
    glow_enabled=True, glow_intensity=0.7, glow_bloom=0.05, volumetric_fog_enabled=True,
    volumetric_fog_density=0.01, volumetric_fog_albedo=(0.9, 0.85, 0.75, 1), adjustment_enabled=True,
    adjustment_saturation=1.05)
N("WorldEnvironment", "WorldEnvironment", environment=S("env"))

N("Room", "CSGCombiner3D", use_collision=True)
csg("Floor", (0, -0.1, 0), (10.4, 0.2, 7.4), "mat_floor")
csg("PantryFloor", (7.15, -0.1, -1.3), (4.1, 0.2, 5.0), "mat_tiles")
csg("Ceiling", (0, H + 0.1, 0), (10.4, 0.2, 7.4), "mat_ceiling")
csg("PantryCeiling", (7.15, HP + 0.1, -1.3), (4.1, 0.2, 5.0), "mat_ceiling")
csg("WallN", (2.0, H / 2, -3.6), (14.4, H, 0.2), "mat_wall")
csg("WallS", (0, H / 2, 3.6), (10.4, H, 0.2), "mat_wall")
csg("WallW", (-5.1, H / 2, 0), (0.2, H, 7.0), "mat_wall")
csg("WallE", (5.1, H / 2, 0), (0.2, H, 7.0), "mat_wall")
csg("PantryDoorway", (5.1, 1.1, DOOR_Z), (0.4, 2.2, 1.1), "mat_wood", "2")
csg("PantryS", (7.15, HP / 2, PZ1 + 0.1), (4.1, HP, 0.2), "mat_plaster")
csg("PantryE", (PX1 + 0.1, HP / 2, -1.3), (0.2, HP, 5.0), "mat_plaster")
# The pantry's own walls are plaster: cover the dining wallpaper on its side.
csg("PantryNSkin", (7.1, HP / 2, -3.49), (3.8, HP, 0.02), "mat_plaster")
csg("PantryWSkin", (PX0 + 0.01, HP / 2, -2.0), (0.02, HP, 3.0), "mat_plaster")
csg("PantryWSkin2", (PX0 + 0.01, 2.5, DOOR_Z), (0.02, 0.6, 1.1), "mat_plaster")
csg("PantryWSkin3", (PX0 + 0.01, HP / 2, 0.87), (0.02, HP, 0.24), "mat_plaster")
WINDOWS = [-0.6, 2.4]
for i, wx in enumerate(WINDOWS):
    csg(f"Window{i}", (wx, 1.55, 3.6), (1.1, 1.6, 0.4), "mat_wood", "2")
# Wainscot and dado rail round the dining room (the windows start above it).
for nm, pos, size in [("WainscotN", (0, 0.35, -3.475), (10.0, 0.7, 0.05)), ("WainscotS", (0, 0.35, 3.475), (10.0, 0.7, 0.05)),
                      ("WainscotW", (-4.975, 0.35, 0), (0.05, 0.7, 7.0)),
                      ("WainscotE1", (4.975, 0.35, -1.95), (0.05, 0.7, 3.1)), ("WainscotE2", (4.975, 0.35, 2.15), (0.05, 0.7, 2.7))]:
    csg(nm, pos, size, "mat_wainscot")
for nm, pos, size in [("RailN", (0, 0.72, -3.44), (10.0, 0.05, 0.06)), ("RailS", (0, 0.72, 3.44), (10.0, 0.05, 0.06)),
                      ("RailW", (-4.94, 0.72, 0), (0.06, 0.05, 7.0)),
                      ("RailE1", (4.94, 0.72, -1.95), (0.06, 0.05, 3.1)), ("RailE2", (4.94, 0.72, 2.15), (0.06, 0.05, 2.7)),
                      ("CorniceN", (0, H - 0.08, -3.44), (10.0, 0.16, 0.12)), ("CorniceS", (0, H - 0.08, 3.44), (10.0, 0.16, 0.12)),
                      ("CorniceW", (-4.94, H - 0.08, 0), (0.12, 0.16, 7.0)), ("CorniceE", (4.94, H - 0.08, 0), (0.12, 0.16, 7.0))]:
    csg(nm, pos, size, "mat_wood")
for nm, pos, size in [("PantryShelfN", (7.1, 2.1, -3.35), (3.6, 0.04, 0.3))]:
    csg(nm, pos, size, "mat_wood")

# Windows: sill, glazing bars, the dark garden beyond.
bevel("sill", E("mat_stone"), (1.3, 0.05, 0.32), 0.01)
boxmesh("mullion_v", E("mat_wood"), (0.05, 1.6, 0.05))
boxmesh("mullion_h", E("mat_wood"), (1.1, 0.05, 0.05))
quad("pane", E("mat_glass"), 1.1, 1.6)
for i, wx in enumerate(WINDOWS):
    nm = f"WindowFrame{i}"
    N(nm, "Node3D", position=(wx, 0, 3.6))
    mesh("Sill", nm, "sill", (0, 0.73, -0.16))
    mesh("BarV", nm, "mullion_v", (0, 1.55, 0))
    mesh("BarH", nm, "mullion_h", (0, 1.75, 0))
    mesh("Glass", nm, "pane", (0, 1.55, 0.02), rot=(0, 180, 0))
    body("SillBody", nm, boxshape("sill_shape", (1.3, 0.05, 0.32)), (0, 0.73, -0.16))
boxmesh("hedge_back", E("mat_hedge"), (12.0, 1.8, 0.8))
mesh("GardenHedge", ".", "hedge_back", (0.5, 0.9, 6.0))

# The door they came in by, on the south wall (closed behind them).
bevel("entry_door", E("mat_wood_polished"), (1.0, 2.2, 0.06), 0.01)
bevel("entry_jamb", E("mat_wood"), (0.1, 2.3, 0.1), 0.01)
bevel("entry_head", E("mat_wood"), (1.2, 0.12, 0.1), 0.01)
sub("knob", "SphereMesh", material=E("mat_brass"), radius=0.03, height=0.06)
N("EntryDoor", "Node3D", position=(-3.7, 0, 3.47))
mesh("Leaf", "EntryDoor", "entry_door", (0, 1.1, 0))
mesh("JambL", "EntryDoor", "entry_jamb", (-0.55, 1.15, -0.02))
mesh("JambR", "EntryDoor", "entry_jamb", (0.55, 1.15, -0.02))
mesh("Head", "EntryDoor", "entry_head", (0, 2.33, -0.02))
mesh("Knob", "EntryDoor", "knob", (0.38, 1.0, -0.05))

# Pantry doorway trim.
N("PantryDoorTrim", "Node3D", position=(4.98, 0, DOOR_Z), rotation_degrees=(0, -90, 0))
mesh("JambL", "PantryDoorTrim", "entry_jamb", (-0.6, 1.15, 0))
mesh("JambR", "PantryDoorTrim", "entry_jamb", (0.6, 1.15, 0))
mesh("Head", "PantryDoorTrim", "entry_head", (0, 2.26, 0))

# ================================================================ lights
N("ChandelierLight", "OmniLight3D", position=(-0.4, 2.6, 0), light_color=(1, 0.86, 0.66, 1), light_energy=1.1,
  shadow_enabled=True, omni_range=7.5)
N("FireLight", "OmniLight3D", position=(-4.1, 0.5, 0), light_color=(1, 0.55, 0.25, 1), light_energy=1.3, omni_range=3.5)
N("SideboardLight", "OmniLight3D", position=(-3.0, 1.9, -2.6), light_color=(1, 0.8, 0.55, 1), light_energy=0.7,
  shadow_enabled=True, omni_range=3.0)
N("EngineLight", "OmniLight3D", position=(1.6, 2.4, -2.2), light_color=(1, 0.82, 0.6, 1), light_energy=0.9,
  shadow_enabled=True, omni_range=3.4)
N("BureauLight", "OmniLight3D", position=(3.9, 1.9, -1.4), light_color=(1, 0.8, 0.55, 1), light_energy=0.6,
  omni_range=2.8)
N("PhotoLight", "OmniLight3D", position=(4.2, 2.2, 2.2), light_color=(1, 0.82, 0.6, 1), light_energy=0.6, omni_range=2.6)
N("PantryLight", "OmniLight3D", position=(6.6, 2.4, -2.9), light_color=(1, 0.85, 0.65, 1), light_energy=0.55,
  shadow_enabled=True, omni_range=2.6)
N("PantryLight2", "OmniLight3D", position=(7.6, 2.4, 0.3), light_color=(1, 0.85, 0.65, 1), light_energy=0.45,
  omni_range=2.2)
N("Moonlight", "DirectionalLight3D", rotation_degrees=(-35, 20, 0), light_color=(0.5, 0.6, 1, 1), light_energy=0.22)
N("ReflectionProbe", "ReflectionProbe", position=(0, 1.8, 0), size=(9.9, 3.5, 6.9), box_projection=True,
  interior=True, cull_mask=1023)

# ================================================================ the table, the chairs, the place cards
TX, TZ = -0.4, 0.0
TABLE_Y = 0.76
bevel("table_top", E("mat_wood_polished"), (3.4, 0.06, 1.2), 0.02)
bevel("table_apron", E("mat_wood"), (3.2, 0.1, 1.0), 0.01)
bevel("table_leg", E("mat_wood_polished"), (0.08, 0.68, 0.08), 0.01)
boxmesh("runner", E("mat_velvet"), (2.6, 0.004, 0.36))
boxshape("table_shape", (3.4, 0.76, 1.2))
N("Table", "Node3D", position=(TX, 0, TZ))
mesh("Top", "Table", "table_top", (0, TABLE_Y - 0.03, 0))
mesh("Apron", "Table", "table_apron", (0, TABLE_Y - 0.11, 0))
for i, (lx, lz) in enumerate([(-1.6, -0.5), (1.6, -0.5), (-1.6, 0.5), (1.6, 0.5)]):
    mesh(f"Leg{i}", "Table", "table_leg", (lx, 0.34, lz))
mesh("Runner", "Table", "runner", (0, TABLE_Y + 0.002, 0))
body("Body", "Table", "table_shape", (0, 0.38, 0))

# Guests and seats. Seat 0 is the head by the fire (west), 1-3 the sideboard side (north) west to
# east, 4 the foot (east), 5-7 the window side (south) east to west. Across: 1/7, 2/6, 3/5, 0/4.
GUESTS = ["Lord Whitlock", "Lady Whitlock", "Colonel Bly", "Countess Vane", "Professor Hale", "Miss Finch",
          "the Vicar", "Mr. Rook"]
NORTH, SOUTH = {1, 2, 3}, {5, 6, 7}
ACROSS = {0: 4, 4: 0, 1: 7, 7: 1, 2: 6, 6: 2, 3: 5, 5: 3}


def beside(a, b):
    return (a - b) % 8 in (1, 7)


def rules_a(p):  # Lady Whitlock's note
    return (p["Lord Whitlock"] == 0 and p["Lady Whitlock"] == 4
            and p["Professor Hale"] in SOUTH and beside(p["Professor Hale"], p["Lord Whitlock"])
            and ACROSS[p["the Vicar"]] == p["Miss Finch"]
            and not beside(p["Colonel Bly"], p["Countess Vane"]))


def rules_b(p):  # the butler's notes
    return (beside(p["Mr. Rook"], p["Lady Whitlock"]) and p["Mr. Rook"] in NORTH
            and beside(p["Miss Finch"], p["Professor Hale"])
            and p["Colonel Bly"] in SOUTH)


def solutions(rule):
    out = []
    for perm in itertools.permutations(range(8)):
        p = dict(zip(GUESTS, perm))
        if rule(p):
            out.append(p)
    return out


_both = solutions(lambda p: rules_a(p) and rules_b(p))
assert len(_both) == 1, "seating rules must have exactly one answer, got %d" % len(_both)
assert len(solutions(rules_a)) > 1 and len(solutions(rules_b)) > 1, "each note alone must not be enough"
SEATING = [g for g, _ in sorted(_both[0].items(), key=lambda kv: kv[1])]  # guest per seat
START = ["Miss Finch", "Lord Whitlock", "Mr. Rook", "Colonel Bly", "Professor Hale", "Lady Whitlock", "the Vicar",
         "Countess Vane"]
assert sorted(START) == sorted(GUESTS) and all(START[i] != SEATING[i] for i in range(8))

SIDE = [-0.8, 0.0, 0.8]
SEAT_POS = {0: (-1.5, 0.0, 90), 4: (1.5, 0.0, 90)}
for k, sx in enumerate(SIDE):
    SEAT_POS[1 + k] = (sx, -0.4, 0)
    SEAT_POS[7 - k] = (sx, 0.4, 0)
CHAIR_POS = {0: (-2.05, 0.0, 90), 4: (2.05, 0.0, -90)}
for k, sx in enumerate(SIDE):
    CHAIR_POS[1 + k] = (sx, -0.95, 0)
    CHAIR_POS[7 - k] = (sx, 0.95, 180)

N("Seating", "Node3D", position=(TX, TABLE_Y, TZ), script=E("seating_plan"), solved_flag=sn("seating_done"),
  solution=Raw("PackedStringArray(%s)" % ", ".join('"%s"' % g for g in SEATING)))
for s, (sx, sz, rot) in SEAT_POS.items():
    N(f"Seat{s}", "Marker3D", "Seating", position=(sx, 0, sz), rotation_degrees=(0, rot, 0))
bevel("card_face", E("mat_paper"), (0.13, 0.06, 0.003), 0.0005)
boxshape("card_shape", (0.2, 0.12, 0.12))
for i, g in enumerate(START):
    nm = "Card_" + g.replace(".", "").replace(" ", "")
    path = f"Seating/{nm}"
    N(nm, "Node3D", "Seating", script=E("place_card"), guest=q(g), seat=i)
    N("Card", "Node3D", path)
    mesh("Front", f"{path}/Card", "card_face", (0, 0.028, 0.017), rot=(-20, 0, 0))
    mesh("Back", f"{path}/Card", "card_face", (0, 0.028, -0.017), rot=(20, 0, 0))
    short = g.replace("the Vicar", "The Vicar")
    label("Name", f"{path}/Card", short, (0, 0.03, 0.0195), 0.00022, font="font_hand", fs=64,
          color=(0.15, 0.1, 0.08, 1), rot=(-20, 0, 0))
    label("NameBack", f"{path}/Card", short, (0, 0.03, -0.0195), 0.00022, font="font_hand", fs=64,
          color=(0.15, 0.1, 0.08, 1), rot=(20, 180, 0))
    body("Hitbox", path, "card_shape", (0, 0.04, 0), layer=2)

# Chairs: one turned to face the wall since the photograph (a MovedObject, like the others).
bevel("chair_seat", E("mat_velvet"), (0.46, 0.06, 0.46), 0.015)
bevel("chair_back", E("mat_wood_polished"), (0.46, 0.55, 0.05), 0.012)
bevel("chair_leg", E("mat_wood_polished"), (0.04, 0.45, 0.04), 0.006)
boxshape("chair_shape", (0.5, 1.0, 0.5))
N("Moved", "Node3D", script=E("moved_set"), solved_flag=sn("photo_matched"))
TURNED = 2


def chair(i, x, z, rot, moved=False):
    nm = f"Chair{i}"
    path = f"Moved/{nm}"
    p = dict(position=(x, 0, z), rotation_degrees=(0, rot + (180 if moved else 0), 0), script=E("moved_object"))
    if moved:
        p.update(moved=True, home_position=(x, 0, z), home_rotation=(0, rot, 0))
    N(nm, "Node3D", "Moved", **p)
    mesh("Seat", path, "chair_seat", (0, 0.45, 0))
    mesh("Back", path, "chair_back", (0, 0.76, -0.21))
    for k, (lx, lz) in enumerate([(-0.19, -0.19), (0.19, -0.19), (-0.19, 0.19), (0.19, 0.19)]):
        mesh(f"Leg{k}", path, "chair_leg", (lx, 0.22, lz))
    body("Body", path, "chair_shape", (0, 0.5, 0), layer=3)


for s, (cx, cz, rot) in CHAIR_POS.items():
    chair(s, TX + cx, TZ + cz, rot, moved=(s == TURNED))

# The candlestick moved from the table to a windowsill; its twin stayed put (a decoy).
CANDLE_HOME = (TX - 0.95, TABLE_Y, TZ)
boxshape("candle_shape", (0.16, 0.45, 0.16))
N("Candlestick", "Node3D", "Moved", position=(WINDOWS[0] + 0.3, 0.755, 3.42), script=E("moved_object"), moved=True,
  home_position=CANDLE_HOME)
N("Model", None, "Moved/Candlestick", inst="decor_candlestick")
body("Hitbox", "Moved/Candlestick", "candle_shape", (0, 0.2, 0), layer=2)
N("CandlestickTwin", "Node3D", "Moved", position=(TX + 0.95, TABLE_Y, TZ), script=E("moved_object"))
N("Model", None, "Moved/CandlestickTwin", inst="decor_candlestick")
body("Hitbox", "Moved/CandlestickTwin", "candle_shape", (0, 0.2, 0), layer=2)

# ================================================================ west: fireplace, mantel, Morse chart
N("Fireplace", None, inst="decor_fireplace", position=(-4.62, 0, 0), rotation_degrees=(0, 90, 0))
MANTEL_Y = 1.3
# Mantel clock: on the sideboard now, on the mantel in the photograph.
bevel("clock_case", E("mat_wood_polished"), (0.24, 0.3, 0.12), 0.02)
cyl("clock_face", E("mat_clock_dial"), 0.075, 0.01, 32)
bevel("clock_base", E("mat_brass"), (0.28, 0.03, 0.14), 0.006)
boxshape("clock_shape", (0.3, 0.38, 0.2))
CLOCK_HOME = (-4.55, MANTEL_Y, 0.42)
N("MantelClock", "Node3D", "Moved", position=(-3.55, 0.92, -3.22), rotation_degrees=(0, 0, 0), script=E("moved_object"),
  moved=True, home_position=CLOCK_HOME, home_rotation=(0, 90, 0))
mesh("Base", "Moved/MantelClock", "clock_base", (0, 0.015, 0))
mesh("Case", "Moved/MantelClock", "clock_case", (0, 0.18, 0))
mesh("Face", "Moved/MantelClock", "clock_face", (0, 0.2, 0.062), rot=(90, 0, 0))
body("Hitbox", "Moved/MantelClock", "clock_shape", (0, 0.18, 0), layer=2)
readable("SeatingLetter", ".", (-4.55, MANTEL_Y + 0.005, -0.45), (0, 80, 0), "Her Ladyship's seating",
         "Mrs. Pell, for Saturday's dinner:\n\n"
         "His Lordship at the head of the table, nearest the fire, and I at the foot, facing him.\n\n"
         "Professor Hale beside his Lordship, on the window side.\n\n"
         "The Vicar directly across the table from Miss Finch, so he may admire her and do nothing about it.\n\n"
         "And keep Colonel Bly and the Countess apart: never side by side.\n\n"
         "The rest I have left with Hobbs.  — A.W.", read_flag="seating_note_a")
pickup("MediumGear", ".", "it_gear_m", (-4.5, MANTEL_Y + 0.01, -0.05), radius=0.07)

sub("morse_mat", "StandardMaterial3D", albedo_texture=E("tex_morse"), roughness=0.85)
quad("morse_face", S("morse_mat"), 0.6, 0.82)
bevel("morse_frame", E("mat_wood_polished"), (0.68, 0.9, 0.03), 0.01)
boxshape("morse_shape", (0.68, 0.9, 0.06))
N("MorseChart", "Node3D", position=(-4.98, 1.65, 2.2), rotation_degrees=(0, 90, 0), script=E("inspectable"),
  view_offset=(0, 0, 0.85), prompt=q("Read the chart"), clue_title=q("The Morse code"),
  clue_text=q("A framed chart of the Morse code: every letter as a pattern of short and long taps."))
mesh("Frame", "MorseChart", "morse_frame")
mesh("Face", "MorseChart", "morse_face", (0, 0, 0.0155))
body("Shell", "MorseChart", "morse_shape", layer=3)

# ================================================================ north: the sideboard (photo reward)
SB_X = -3.0
bevel("sb_body", E("mat_wood_polished"), (2.0, 0.84, 0.5), 0.02)
bevel("sb_top", E("mat_wood_polished"), (2.1, 0.05, 0.56), 0.012)
bevel("sb_door", E("mat_wood"), (0.6, 0.5, 0.02), 0.006)
bevel("sb_drawer", E("mat_wood"), (0.8, 0.16, 0.02), 0.004)
bevel("sb_pull", E("mat_brass"), (0.12, 0.016, 0.02), 0.003)
boxmesh("sb_tray", E("mat_velvet"), (0.76, 0.02, 0.4))
boxshape("sb_shape", (2.1, 0.9, 0.56))
N("Sideboard", "Node3D", position=(SB_X, 0, -3.2))
mesh("Carcass", "Sideboard", "sb_body", (0, 0.42, 0))
mesh("Top", "Sideboard", "sb_top", (0, 0.865, 0))
for k, dx in enumerate([-0.65, 0.65]):
    mesh(f"Door{k}", "Sideboard", "sb_door", (dx, 0.3, 0.255))
body("Body", "Sideboard", "sb_shape", (0, 0.45, 0))
N("Drawer", "Node3D", "Sideboard", position=(0, 0.72, 0.25), script=E("mover"), flag=sn("photo_matched"),
  move_by=(0, 0, 0.32), duration=0.8, delay=0.4, sfx=sn("slide"))
mesh("Front", "Sideboard/Drawer", "sb_drawer", (0, 0, 0.01))
mesh("Pull", "Sideboard/Drawer", "sb_pull", (0, 0, 0.03))
mesh("Tray", "Sideboard/Drawer", "sb_tray", (0, -0.06, -0.2))
pickup("LargeGear", "Sideboard/Drawer", "it_gear_l", (-0.18, -0.045, -0.2), radius=0.09, requires="photo_matched")
pickup("SugarTongs", "Sideboard/Drawer", "it_tongs", (0.2, -0.045, -0.2), rot=(-90, 30, 0), radius=0.07,
       requires="photo_matched")
# The vase stood on the sideboard; now it's on the floor beside it.
cyl("vase_body", E("mat_glass"), 0.07, 0.24, 20, r2=0.05)
cyl("vase_neck", E("mat_glass"), 0.035, 0.08, 16)
boxshape("vase_shape", (0.2, 0.36, 0.2))
N("Vase", "Node3D", "Moved", position=(SB_X + 1.35, 0, -3.15), script=E("moved_object"), moved=True,
  home_position=(SB_X + 0.6, 0.89, -3.2))
mesh("Body", "Moved/Vase", "vase_body", (0, 0.12, 0))
mesh("Neck", "Moved/Vase", "vase_neck", (0, 0.28, 0))
body("Hitbox", "Moved/Vase", "vase_shape", (0, 0.16, 0), layer=3)
N("Teacup", "Node3D", "Moved", position=(SB_X - 0.2, 0.89, -3.15), script=E("moved_object"))
N("Model", None, "Moved/Teacup", inst="decor_teacup")
body("Hitbox", "Moved/Teacup", boxshape("teacup_shape", (0.16, 0.12, 0.16)), (0, 0.05, 0), layer=2)
N("SideboardPortrait", None, inst="decor_portrait", position=(SB_X, 1.95, -3.44), scale=(1.1, 1.1, 1.1))
N("Plant", None, inst="decor_plant", position=(-4.5, 0, -3.0))

# ================================================================ east: the photograph, the bureau
sub("photo_mat", "StandardMaterial3D", albedo_texture=E("tex_photo"), roughness=0.7)
quad("photo_face", S("photo_mat"), 0.8, 0.5)
bevel("photo_frame", E("mat_silver"), (0.9, 0.6, 0.03), 0.01)
boxshape("photo_shape", (0.9, 0.6, 0.06))
N("Photograph", "Node3D", position=(4.98, 1.6, 2.1), rotation_degrees=(0, -90, 0), script=E("inspectable"),
  view_offset=(0, 0, 0.75), prompt=q("Look at the photograph"), clue_title=q("The photograph"),
  clue_text=q("An old photograph of this very room, taken from about where you stand, dated on the back: "
              "\"The dining hall, as it should be. Hobbs, keep it so.\""))
mesh("Frame", "Photograph", "photo_frame")
mesh("Face", "Photograph", "photo_face", (0, 0, 0.0155))
body("Shell", "Photograph", "photo_shape", layer=3)

# The bureau: a four-letter lock; R.'s letter inside.
LETTERS = list("ABDEGILNORST")
WORD = "BELL"
# R. never wires plain: each letter moves on one place per room he had already robbed (Study, Gadget
# Room, Music Wing, garden). Counting the Dining Hall too gives letters the wheels don't carry.
ROBBED = 4
WIRE = "".join(chr((ord(c) - 65 + ROBBED) % 26 + 65) for c in WORD)
assert WIRE == "FIPP"
assert any(chr((ord(c) - 65 - ROBBED - 1) % 26 + 65) not in "ABDEGILNORST" for c in WIRE)
CODE = [LETTERS.index(c) for c in WORD]
bevel("bureau_body", E("mat_wood_polished"), (1.0, 0.8, 0.5), 0.02)
bevel("bureau_top", E("mat_wood_polished"), (1.0, 0.25, 0.22), 0.015)
bevel("bureau_flap", E("mat_wood"), (0.96, 0.42, 0.03), 0.008)
bevel("bureau_bed", E("mat_leather"), (0.9, 0.02, 0.34), 0.004)
bevel("lock_plate", E("mat_brass_dark"), (0.62, 0.16, 0.012), 0.004)
boxshape("bureau_shape", (1.0, 0.8, 0.5))
boxshape("bureau_top_shape", (1.0, 0.25, 0.22))
boxshape("bureau_lock_shell", (0.62, 0.18, 0.04))
N("Bureau", "Node3D", position=(4.7, 0, -2.3), rotation_degrees=(0, -90, 0))
mesh("Carcass", "Bureau", "bureau_body", (0, 0.4, 0))
mesh("Cabinet", "Bureau", "bureau_top", (0, 0.93, -0.14))
mesh("Bed", "Bureau", "bureau_bed", (0, 0.81, 0.02))
body("Body", "Bureau", "bureau_shape", (0, 0.4, 0))
body("TopBody", "Bureau", "bureau_top_shape", (0, 0.93, -0.14))
# The flap leans closed over the writing bed; it drops open when the letters are right.
N("Flap", "Node3D", "Bureau", position=(0, 0.8, 0.25), rotation_degrees=(-40, 0, 0), script=E("mover"),
  flag=sn("bureau_open"), rotate_by_degrees=(-50, 0, 0), duration=0.9, delay=0.5, sfx=sn("slide"))
mesh("Board", "Bureau/Flap", "bureau_flap", (0, 0.21, 0.0))
readable("RLetter", "Bureau", (0.05, 0.825, 0.09), (0, 8, 0), "A letter in R.'s hand",
         "Whitlock,\n\nI dined at your table on Saturday and you passed me the salt. You never knew me.\n\n"
         "Your bell engine guards the last of your plans. Ring my bells in the order I robbed you, and finish "
         "where we began.\n\n— R.", read_flag="r_letter_read", requires="bureau_open", mesh_id="letter_mesh",
         size=(0.18, 0.002, 0.13))
N("BureauLock", "Node3D", "Bureau", position=(0, 0.62, 0.262), script=E("inspectable"), view_offset=(0, 0, 0.5),
  prompt=q("Inspect the lock"), clue_title=q("The bureau lock"),
  clue_text=q("Four letter wheels under a brass plate engraved \"The wired word\"."))
mesh("Plate", "Bureau/BureauLock", "lock_plate", (0, 0, -0.004))
label("Engraving", "Bureau/BureauLock", "THE WIRED WORD", (0, 0.065, 0.003), 0.0002, fs=48)
for k in range(4):
    N(f"Dial{k + 1}", None, "Bureau/BureauLock", inst="dial", position=(-0.225 + k * 0.15, -0.01, 0.004),
      symbols=Raw("PackedStringArray(%s)" % ", ".join('"%s"' % c for c in LETTERS)), label_size=40)
N("Lock", "Node", "Bureau/BureauLock", script=E("code_lock"),
  code=Raw("PackedInt32Array(%s)" % ", ".join(str(c) for c in CODE)), solved_flag=sn("bureau_open"))
body("Shell", "Bureau/BureauLock", "bureau_lock_shell", (0, 0, -0.01), layer=3)

# ================================================================ north: the bell engine (finale)
# Bells 0..3 as the engine numbers them: gate B left/right, gate C left/right. Keep in step with
# BELL_SYMBOLS in tools/gen_dining_textures.py.
BELLS = ["cog", "orchid", "owl", "lyre"]
ROOMS = {"owl": "Study", "cog": "Gadget Room", "lyre": "Music Wing", "orchid": "Greenhouse"}
HEIST = ["owl", "cog", "lyre", "orchid", "owl"]  # the order R. robbed the house, back to the start
TUNE = [BELLS.index(s) for s in HEIST]
EN_X = 1.6
bevel("engine_back", E("mat_wood_polished"), (3.1, 2.5, 0.06), 0.02)
bevel("engine_base", E("mat_wood_polished"), (3.1, 0.5, 0.4), 0.02)
bevel("engine_door", E("mat_brass_dark"), (0.5, 0.32, 0.02), 0.006)
bevel("hopper", E("mat_brass"), (0.26, 0.16, 0.16), 0.02)
bevel("flap", E("mat_brass"), (0.26, 0.03, 0.09), 0.006)
bevel("gate_hub", E("mat_brass_dark"), (0.06, 0.06, 0.05), 0.01)
cyl("bell_mesh", E("mat_brass"), 0.05, 0.2, 24, r2=0.13)
sub("bell_clapper", "SphereMesh", material=E("mat_iron"), radius=0.025, height=0.05)
boxmesh("chute", E("mat_brass_dark"), (0.03, 1.0, 0.03))
boxshape("engine_shape", (1.3, 0.55, 0.42))
boxshape("engine_nook_shape", (0.5, 0.55, 0.12))
boxshape("engine_back_shape", (3.1, 2.5, 0.08))
boxshape("gate_shape", (0.34, 0.3, 0.24))
boxshape("start_shape", (0.26, 0.26, 0.22))
boxshape("hopper_shape", (0.32, 0.26, 0.26))
N("BellEngine", "Node3D", position=(EN_X, 0, -3.26), script=E("bell_engine"),
  tune=Raw("PackedInt32Array(%s)" % ", ".join(str(t) for t in TUNE)),
  ready_flags=Raw('Array[StringName]([&"handle_fitted", &"marbles_loaded"])'), solved_flag=sn("bells_rung"))
EN = "BellEngine"
mesh("Back", EN, "engine_back", (0, 1.55, -0.12))
mesh("Base", EN, "engine_base", (0, 0.25, 0.0))
body("Body", EN, "engine_shape", (-0.9, 0.27, 0))
body("BodyR", EN, "engine_shape", (0.9, 0.27, 0))
body("NookBack", EN, "engine_nook_shape", (0, 0.27, -0.15))
body("BackBody", EN, "engine_back_shape", (0, 1.55, -0.12))
label("Title", EN, "WHITLOCK'S BELL ENGINE", (0, 2.68, -0.085), 0.0009, fs=64)
HOP = (0, 2.3, 0.1)
GA = (0, 1.88, 0.1)
GB, GC = (-0.75, 1.36, 0.1), (0.75, 1.36, 0.1)
BELL_X = [-1.15, -0.38, 0.38, 1.15]
BELL_Y = 0.98


def chute_between(name, a, b):
    mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    ln = math.hypot(b[0] - a[0], b[1] - a[1])
    ang = math.degrees(math.atan2(b[0] - a[0], b[1] - a[1]))
    mesh(name, EN, "chute", (round(mx, 4), round(my, 4), -0.02), rot=(0, 0, round(-ang, 3)), scale=(1, round(ln, 4), 1))


chute_between("ChuteA", HOP, GA)
chute_between("ChuteAB", GA, GB)
chute_between("ChuteAC", GA, GC)
for k in range(4):
    chute_between(f"ChuteBell{k}", GB if k < 2 else GC, (BELL_X[k], BELL_Y + 0.12))
N("Hopper", "Marker3D", EN, position=HOP)
mesh("HopperBox", EN, "hopper", (HOP[0], HOP[1] + 0.07, HOP[2]))
N("MarbleSocket", "Node3D", EN, position=(HOP[0], HOP[1] + 0.16, HOP[2]), script=E("socket"), require_inspect=False,
  accepts=sn("marbles"), filled_flag=sn("marbles_loaded"), empty_hint=q("The engine's hopper is empty"))
N("Anchor", "Node3D", f"{EN}/MarbleSocket", position=(0, 0.0, 0))
body("Hitbox", f"{EN}/MarbleSocket", "hopper_shape", (0, -0.06, 0), layer=2)
for nm, pos in [("GateA", GA), ("GateB", GB), ("GateC", GC)]:
    N(nm, "Node3D", EN, position=pos, script=E("bell_gate"))
    N("Flap", "Node3D", f"{EN}/{nm}")
    mesh("Blade", f"{EN}/{nm}/Flap", "flap")
    mesh("Hub", f"{EN}/{nm}", "gate_hub")
    label("Tag", f"{EN}/{nm}", nm[-1], (0, 0.11, 0.0), 0.0005, fs=64)
    body("Hitbox", f"{EN}/{nm}", "gate_shape", layer=2)
sub("plaque_mat_base", "StandardMaterial3D", albedo_texture=E("tex_plaques"), roughness=0.4)
for k, sym in enumerate(BELLS):
    N(f"Bell{k}", "Node3D", EN, position=(BELL_X[k], BELL_Y + 0.1, 0.12))
    mesh("Cup", f"{EN}/Bell{k}", "bell_mesh", (0, -0.1, 0))
    mesh("Clapper", f"{EN}/Bell{k}", "bell_clapper", (0, -0.21, 0))
    sub(f"plaque_mat_{k}", "StandardMaterial3D", albedo_texture=E("tex_plaques"), roughness=0.4,
        uv1_scale=(0.25, 1, 1), uv1_offset=(k * 0.25, 0, 0))
    quad(f"plaque_{k}", S(f"plaque_mat_{k}"), 0.18, 0.18)
    mesh(f"Plaque{k}", EN, f"plaque_{k}", (BELL_X[k], BELL_Y - 0.33, -0.085))
# Progress lamps: one per note, lit as the tune comes right.
N("Progress", "Node3D", EN, position=(0, 0.53, 0.16))
for k in range(len(TUNE)):
    emissive(f"prog_mat_{k}", (1.0, 0.7, 0.3, 1))
    sub(f"prog_bulb_{k}", "SphereMesh", material=S(f"prog_mat_{k}"), radius=0.025, height=0.05)
    mesh(f"Lamp{k}", f"{EN}/Progress", f"prog_bulb_{k}", (round(-1.0 + k * 0.5, 3), 0.0, 0.0))
# Starting handle: fits the socket on the right; then crank it to start the run.
bevel("handle_boss", E("mat_brass_dark"), (0.14, 0.14, 0.06), 0.015)
N("Start", "Node3D", EN, position=(1.3, 0.78, 0.2), script=E("engine_start"))
mesh("Boss", f"{EN}/Start", "handle_boss", (0, 0, -0.03))
N("Handle", "Node3D", f"{EN}/Start")
N("HandleSocket", "Node3D", f"{EN}/Start/Handle", position=(0, 0, 0.02), script=E("socket"), require_inspect=False,
  accepts=sn("starting_handle"), filled_flag=sn("handle_fitted"),
  empty_hint=q("A square socket: the engine's starting handle goes here"))
N("Anchor", "Node3D", f"{EN}/Start/Handle/HandleSocket", position=(0, 0.04, 0.03), rotation_degrees=(0, 0, 0))
body("Hitbox", f"{EN}/Start/Handle/HandleSocket", "start_shape", (0, 0, 0.04), layer=2)
body("Hitbox", f"{EN}/Start", "start_shape", (0, 0, 0.0), layer=2)
# The prize compartment under the bells.
N("PrizeDoor", "Node3D", EN, position=(-0.25, 0.42, 0.2), script=E("mover"), flag=sn("bells_rung"),
  rotate_by_degrees=(0, -100, 0), duration=1.0, delay=1.2, sfx=sn("reveal"))
mesh("Door", f"{EN}/PrizeDoor", "engine_door", (0.25, -0.16, 0.0))
readable("FinalCard", EN, (0.0, 0.12, 0.08), (0, 0, 0), "Calling card",
         "Bravo. You played my tune on his own engine.\n\nThe plans are gone, of course: I took them while you "
         "were laying the table. But I left you the next riddle. You'll find me where the river bends.\n\n— R.\n\n"
         "(To be continued: this is the end of the current build.)", read_flag="dining_card_read",
         requires="bells_rung", mesh_id="final_card_mesh", size=(0.12, 0.002, 0.08))

# ================================================================ the epergne (seating reward)
cyl("ep_base", E("mat_silver"), 0.09, 0.03, 32, r2=0.12)
cyl("ep_stem", E("mat_silver"), 0.025, 0.16, 16)
cyl("ep_bowl", E("mat_silver"), 0.17, 0.08, 32, r2=0.1)
cyl("ep_lid", E("mat_silver"), 0.15, 0.05, 32, r2=0.17)
sub("ep_knob", "SphereMesh", material=E("mat_silver"), radius=0.03, height=0.06)
boxshape("ep_shape", (0.36, 0.4, 0.36))
N("Epergne", "Node3D", position=(TX, TABLE_Y, TZ))
mesh("Base", "Epergne", "ep_base", (0, 0.015, 0))
mesh("Stem", "Epergne", "ep_stem", (0, 0.11, 0))
mesh("Bowl", "Epergne", "ep_bowl", (0, 0.22, 0))
N("Lid", "Node3D", "Epergne", position=(0, 0.285, 0), script=E("mover"), flag=sn("seating_done"),
  move_by=(0, 0.28, 0.0), rotate_by_degrees=(0, 180, 0), duration=1.2, delay=0.4, sfx=sn("reveal"))
mesh("Dome", "Epergne/Lid", "ep_lid", (0, 0.0, 0))
mesh("Knob", "Epergne/Lid", "ep_knob", (0, 0.05, 0))
pickup("StartingHandle", "Epergne", "it_handle", (0, 0.275, 0), rot=(0, 30, 90), radius=0.09, requires="seating_done")
N("Chandelier", None, inst="decor_chandelier", position=(TX, 2.5, TZ))
N("Rug", None, inst="decor_rug", position=(TX, 0.002, TZ), scale=(1.4, 1, 1.3))
N("Dust", None, inst="fx_dust", position=(0, 1.5, 0))

# ================================================================ pantry: the gear train and dumbwaiter
bevel("counter", E("mat_wood"), (1.4, 0.9, 0.55), 0.015)
bevel("counter_top", E("mat_stone"), (1.45, 0.05, 0.6), 0.01)
boxshape("counter_shape", (1.45, 0.95, 0.6))
N("GearCounter", "Node3D", position=(6.15, 0, -3.2))
mesh("Cupboard", "GearCounter", "counter", (0, 0.45, 0))
mesh("Top", "GearCounter", "counter_top", (0, 0.925, 0))
body("Body", "GearCounter", "counter_shape", (0, 0.47, 0))
pickup("SmallGear", ".", "it_gear_s", (6.6, 0.955, -3.1), radius=0.06)

# Pegs along x: P0 (fixed, medium) - P1 - P2 - P3 - P4 (fixed, small). Only large, small, medium
# (in that order) mesh exactly: d01 = M+L, d12 = L+S, d23 = S+M, d34 = M+S.
R = {"S": 0.04, "M": 0.06, "L": 0.08}
ANSWER = ["L", "S", "M"]
chain = ["M"] + ANSWER + ["S"]
PEG_X = [0.0]
for a, b in zip(chain, chain[1:]):
    PEG_X.append(round(PEG_X[-1] + R[a] + R[b], 4))
def _gear_solutions():
    sols = []
    for combo in itertools.product("SML", repeat=3):
        c = ["M"] + list(combo) + ["S"]
        if all(abs((PEG_X[i + 1] - PEG_X[i]) - (R[c[i]] + R[c[i + 1]])) < 0.004 for i in range(4)):
            sols.append(combo)
    return sols


assert _gear_solutions() == [tuple(ANSWER)], _gear_solutions()
BOARD_W = PEG_X[-1] + 0.36
bevel("gear_board", E("mat_wood_polished"), (round(BOARD_W, 3), 0.36, 0.03), 0.01)
cyl("peg", E("mat_brass_dark"), 0.008, 0.03, 12)
boxshape("peg_shape", (0.1, 0.1, 0.06))
boxshape("gear_case_shell", (round(BOARD_W, 3), 0.36, 0.04))
boxshape("crank_shape", (0.12, 0.12, 0.08))
bevel("crank_arm", E("mat_iron"), (0.1, 0.016, 0.014), 0.003)
cyl("crank_knob", E("mat_wood"), 0.012, 0.04, 12)
GX0 = 6.15 - PEG_X[-1] / 2
N("GearCase", "Node3D", position=(6.15, 1.45, -3.47), script=E("inspectable"), view_offset=(0, 0, 0.55),
  prompt=q("Inspect the dumbwaiter gears"), clue_title=q("The dumbwaiter gears"),
  clue_text=q("A brass plate: \"DUMBWAITER. Teeth must just meet.\" Three of the five pegs are bare."))
mesh("Backboard", "GearCase", "gear_board", (0, 0, 0.0))
label("Plate", "GearCase", "DUMBWAITER  ·  TEETH MUST JUST MEET", (0, 0.15, 0.017), 0.00022, fs=48)
body("Shell", "GearCase", "gear_case_shell", (0, 0, -0.005), layer=3)
N("Board", "Node3D", "GearCase", position=(-PEG_X[-1] / 2, -0.02, 0.016), script=E("gear_board"),
  solved_flag=sn("gears_turned"))
for k, px in enumerate(PEG_X):
    nm = f"Peg{k}"
    p = {"position": (px, 0, 0), "script": E("gear_peg"), "index": k}
    if k == 0:
        p["fixed_radius"] = R["M"]
    elif k == len(PEG_X) - 1:
        p["fixed_radius"] = R["S"]
    N(nm, "Node3D", "GearCase/Board", **p)
    mesh("Axle", f"GearCase/Board/{nm}", "peg", (0, 0, 0.012), rot=(90, 0, 0))
    if 0 < k < len(PEG_X) - 1:
        body("Hitbox", f"GearCase/Board/{nm}", "peg_shape", (0, 0, 0.02), layer=2)
N("Crank", "Node3D", "GearCase/Board", position=(0, 0, 0.05), script=E("gear_crank"), board=Raw('NodePath("..")'))
N("Handle", "Node3D", "GearCase/Board/Crank")
mesh("Arm", "GearCase/Board/Crank/Handle", "crank_arm", (0.05, 0, 0))
mesh("Knob", "GearCase/Board/Crank/Handle", "crank_knob", (0.095, 0, 0.02), rot=(90, 0, 0))
body("Hitbox", "GearCase/Board/Crank", "crank_shape", layer=2)

# The dumbwaiter: a hatch in the pantry's south wall; the car comes up when the gears turn.
DW_X = 8.2
bevel("dw_frame", E("mat_wood"), (0.7, 0.75, 0.06), 0.01)
boxmesh("dw_shaft", E("mat_void"), (0.6, 0.62, 0.02))
bevel("dw_shelf", E("mat_wood"), (0.56, 0.03, 0.4), 0.006)
bevel("dw_car_back", E("mat_wood"), (0.56, 0.5, 0.02), 0.006)
N("Dumbwaiter", "Node3D", position=(DW_X, 0, PZ1))
mesh("Frame", "Dumbwaiter", "dw_frame", (0, 1.25, -0.02), rot=(0, 180, 0))
mesh("Shaft", "Dumbwaiter", "dw_shaft", (0, 1.25, -0.05))
N("Car", "Node3D", "Dumbwaiter", position=(0, 0.3, -0.27), script=E("mover"), flag=sn("gears_turned"),
  move_by=(0, 0.66, 0), duration=2.0, delay=0.3, sfx=sn("reveal"))
mesh("Shelf", "Dumbwaiter/Car", "dw_shelf", (0, 0, 0))
pickup("NapkinRing", "Dumbwaiter/Car", "it_napkin", (0.15, 0.04, 0.0), rot=(0, 0, 0), radius=0.06,
       requires="gears_turned")
readable("ButlerNotes", "Dumbwaiter/Car", (-0.1, 0.017, 0.0), (0, 10, 0), "Hobbs's notes on the table",
         "Saturday. Her Ladyship's seating, and the rest:\n\n"
         "Mr. Rook asked particularly to sit beside her Ladyship, on the sideboard side.\n\n"
         "Miss Finch is to sit next to the Professor. She insists.\n\n"
         "The Colonel wants to watch the garden: put him on the window side.\n\n— Hobbs",
         read_flag="seating_note_b", requires="gears_turned", mesh_id="butler_mesh")
# A cupboard below the hatch hides the car until it rises.
bevel("dw_cupboard", E("mat_wood"), (0.74, 0.86, 0.56), 0.012)
boxshape("dw_cupboard_shape", (0.74, 0.86, 0.56))
mesh("Cupboard", "Dumbwaiter", "dw_cupboard", (0, 0.43, -0.28))
body("Body", "Dumbwaiter", "dw_cupboard_shape", (0, 0.43, -0.28))
mesh("CarBack", "Dumbwaiter/Car", "dw_car_back", (0, 0.25, 0.2))

# ================================================================ pantry: the telegraph
bevel("desk", E("mat_wood"), (1.1, 0.06, 0.55), 0.01)
bevel("desk_leg", E("mat_wood"), (0.05, 0.74, 0.05), 0.006)
boxshape("desk_shape", (1.1, 0.78, 0.55))
TG_X = 8.3
N("TelegraphDesk", "Node3D", position=(TG_X, 0, -3.2))
mesh("Top", "TelegraphDesk", "desk", (0, 0.75, 0))
for k, (lx, lz) in enumerate([(-0.5, -0.22), (0.5, -0.22), (-0.5, 0.22), (0.5, 0.22)]):
    mesh(f"Leg{k}", "TelegraphDesk", "desk_leg", (lx, 0.37, lz))
body("Body", "TelegraphDesk", "desk_shape", (0, 0.39, 0))
bevel("tg_base", E("mat_wood_polished"), (0.3, 0.04, 0.18), 0.006)
bevel("tg_coil", E("mat_brass"), (0.05, 0.07, 0.05), 0.01)
bevel("tg_arm", E("mat_brass"), (0.18, 0.015, 0.02), 0.004)
bevel("tg_lever", E("mat_iron"), (0.02, 0.12, 0.02), 0.004)
sub("tg_knob", "SphereMesh", material=E("mat_velvet"), radius=0.018, height=0.036)
emissive("tg_lamp_mat", (1.0, 0.85, 0.5, 1), 0.1)
sub("tg_lamp", "SphereMesh", material=S("tg_lamp_mat"), radius=0.03, height=0.06)
boxshape("tg_shape", (0.4, 0.25, 0.3))
N("Telegraph", "Node3D", position=(TG_X - 0.1, 0.78, -3.15), script=E("telegraph"), message=q(WIRE),
  lamp_path=Raw('NodePath("Lamp")'), heard_flag=sn("telegraph_heard"), tape_item=E("it_tape"),
  tape_anchor=Raw('NodePath("TapeAnchor")'))
mesh("Base", "Telegraph", "tg_base", (0, 0.02, 0))
mesh("CoilL", "Telegraph", "tg_coil", (-0.04, 0.075, 0))
mesh("CoilR", "Telegraph", "tg_coil", (0.04, 0.075, 0))
mesh("Arm", "Telegraph", "tg_arm", (0, 0.12, 0))
mesh("Lamp", "Telegraph", "tg_lamp", (0.12, 0.07, -0.04))
N("Lever", "Node3D", "Telegraph", position=(-0.12, 0.04, 0.05))
mesh("Stick", "Telegraph/Lever", "tg_lever", (0, 0.06, 0))
mesh("Knob", "Telegraph/Lever", "tg_knob", (0, 0.12, 0))
N("TapeAnchor", "Marker3D", "Telegraph", position=(0.3, 0.0, 0.08))
body("Hitbox", "Telegraph", "tg_shape", (0, 0.1, 0), layer=2)
label("Card", "TelegraphDesk", "WIRE FROM R.", (0.35, 0.785, 0.1), 0.00035, font="font_hand", fs=64,
      color=(0.15, 0.1, 0.08, 1), rot=(-90, 0, 0))
readable("ClerkPad", "TelegraphDesk", (0.33, 0.782, -0.12), (0, -6, 0), "The telegraph clerk's pad",
         "Note for his Lordship. The gentleman who signs himself R. never wires plain. He was quite "
         "cheerful about it on the line: \"Every letter I send moves on down the alphabet, one place for "
         "each of Whitlock's rooms I have already emptied.\" Past Z he starts again at A.\n\n"
         "— A. Pratt, clerk", mesh_id="pad_mesh")

# ================================================================ pantry: the shadow sculpture
# A lamp on the west wall throws the sculpture's shadow on the east wall. Only at one angle of its
# turntable do the scattered brass bars line up into three digits: the wine cabinet's code.
SHADOW_CODE = "742"
SH_STEPS, SH_TARGET = 24, 9
LAMP = (PX0 + 0.25, 1.55, -1.7)
PIVOT = (7.0, 1.0, -1.7)  # top of the turntable
WALL_X = PX1 - 0.01
SEG = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgedc", "7": "abc",
       "8": "abcdefg", "9": "abcfgd"}
DW, DH, TH = 0.3, 0.52, 0.07  # a digit on the wall: width, height, bar thickness
GAP = 0.46


def segs(digit, cz, cy):
    """Bars of a seven-segment digit centred at (cz, cy) on the wall: (centre z, centre y, size z, size y)."""
    out = []
    hw, hh = DW / 2, DH / 2
    for s in SEG[digit]:
        if s == "a":
            out.append((cz, cy + hh, DW, TH))
        elif s == "g":
            out.append((cz, cy, DW, TH))
        elif s == "d":
            out.append((cz, cy - hh, DW, TH))
        elif s == "b":
            out.append((cz + hw, cy + hh / 2, TH, hh))
        elif s == "c":
            out.append((cz + hw, cy - hh / 2, TH, hh))
        elif s == "e":
            out.append((cz - hw, cy - hh / 2, TH, hh))
        elif s == "f":
            out.append((cz - hw, cy + hh / 2, TH, hh))
    return out


random.seed(11)
theta = math.tau * SH_TARGET / SH_STEPS
t0 = (PIVOT[0] - LAMP[0]) / (WALL_X - LAMP[0])
bars = []
for k, dg in enumerate(SHADOW_CODE):
    cz = LAMP[2] + (k - 1) * GAP
    for (sz_, sy_, wz, wy) in segs(dg, cz, LAMP[1] + 0.02):
        t = t0 + random.uniform(-0.1, 0.1)
        wx, wy0, wz0 = WALL_X, sy_, sz_
        c = (LAMP[0] + t * (wx - LAMP[0]), LAMP[1] + t * (wy0 - LAMP[1]), LAMP[2] + t * (wz0 - LAMP[2]))
        rel = (c[0] - PIVOT[0], c[1] - PIVOT[1], c[2] - PIVOT[2])
        # Into the Turn's frame: undo its rotation about Y by theta.
        lx = rel[0] * math.cos(-theta) + rel[2] * math.sin(-theta)
        lz = -rel[0] * math.sin(-theta) + rel[2] * math.cos(-theta)
        bars.append(((round(lx, 4), round(rel[1], 4), round(lz, 4)), (0.02, round(wy * t, 4), round(wz * t, 4))))
cyl("pedestal", E("mat_stone"), 0.16, 0.96, 24, r2=0.2)
cyl("turntable", E("mat_brass_dark"), 0.37, 0.04, 40)
cyl("sculpt_post", E("mat_brass_dark"), 0.012, 0.32, 8)
boxshape("pedestal_shape", (0.42, 1.0, 0.42))
boxshape("turn_shape", (0.5, 0.5, 0.5))
N("Pedestal", "Node3D", position=(PIVOT[0], 0, PIVOT[2]))
mesh("Column", "Pedestal", "pedestal", (0, 0.48, 0))
body("Body", "Pedestal", "pedestal_shape", (0, 0.5, 0))
N("ShadowSet", "Node3D", position=PIVOT, script=E("swivel_set"), solved_flag=sn("shadow_aligned"))
N("Sculpture", "Node3D", "ShadowSet", script=E("swivel"), steps=SH_STEPS, target=SH_TARGET, step=0,
  prompt=q("Turn the sculpture"))
N("Turn", "Node3D", "ShadowSet/Sculpture")
mesh("Plate", "ShadowSet/Sculpture/Turn", "turntable", (0, 0.02, 0))
mesh("Post", "ShadowSet/Sculpture/Turn", "sculpt_post", (0, 0.18, 0), cast_shadow=0)
for k, (pos, size) in enumerate(bars):
    sid = f"bar_{k}"
    bevel(sid, E("mat_brass_dark"), size, 0.002)
    mesh(f"Bar{k}", "ShadowSet/Sculpture/Turn", sid, pos, rot=(0, round(-math.degrees(theta), 3), 0))
    # A thin rod holds each bar up off the turntable. Rods cast no shadow, so the digits stay clean.
    rh = round(pos[1] - size[1] / 2 - 0.04, 4)
    rid = f"rod_{k}"
    cyl(rid, E("mat_brass_dark"), 0.0035, rh, 6)
    mesh(f"Rod{k}", "ShadowSet/Sculpture/Turn", rid, (pos[0], round(0.04 + rh / 2, 4), pos[2]), cast_shadow=0)
body("Hitbox", "ShadowSet/Sculpture", "turn_shape", (0, 0.4, 0), layer=2)
# The lamp itself.
cyl("lamp_shade", E("mat_brass"), 0.05, 0.14, 20, r2=0.09)
bevel("lamp_bracket", E("mat_iron"), (0.2, 0.03, 0.03), 0.004)
N("ShadowLamp", "Node3D", position=LAMP)
mesh("Bracket", "ShadowLamp", "lamp_bracket", (-0.1, 0.0, 0))
mesh("Shade", "ShadowLamp", "lamp_shade", (0.0, 0.0, 0), rot=(0, 0, -90))
N("Spot", "SpotLight3D", "ShadowLamp", position=(0.08, 0, 0), rotation_degrees=(0, -90, 0),
  light_color=(1, 0.9, 0.72, 1), light_energy=4.5, shadow_enabled=True, spot_range=5.0, spot_angle=24.0,
  spot_attenuation=0.6)

# ================================================================ pantry: the wine cabinet (shadow reward)
bevel("wc_body", E("mat_wood_polished"), (0.9, 1.7, 0.42), 0.02)
bevel("wc_door", E("mat_wood"), (0.82, 1.2, 0.03), 0.008)
bevel("wc_panel", E("mat_brass_dark"), (0.16, 0.2, 0.012), 0.004)
bevel("wc_shelf", E("mat_wood"), (0.8, 0.02, 0.36), 0.004)
boxshape("wc_shape", (0.9, 1.7, 0.06))
boxshape("wc_side_shape", (0.05, 1.7, 0.42))
boxshape("wc_panel_shell", (0.16, 0.2, 0.03))
WC_X = 6.55
N("WineCabinet", "Node3D", position=(WC_X, 0, PZ1 - 0.23), rotation_degrees=(0, 180, 0))
mesh("Carcass", "WineCabinet", "wc_body", (0, 0.85, 0))
body("Body", "WineCabinet", "wc_shape", (0, 0.85, -0.18))
body("SideL", "WineCabinet", "wc_side_shape", (-0.43, 0.85, 0))
body("SideR", "WineCabinet", "wc_side_shape", (0.43, 0.85, 0))
mesh("ShelfLow", "WineCabinet", "wc_shelf", (0, 0.62, 0.02))
mesh("ShelfHigh", "WineCabinet", "wc_shelf", (0, 1.12, 0.02))
N("Door", "Node3D", "WineCabinet", position=(-0.41, 0.95, 0.225), script=E("mover"), flag=sn("wine_open"),
  rotate_by_degrees=(0, -105, 0), duration=0.9, delay=0.5, sfx=sn("slide"))
mesh("Leaf", "WineCabinet/Door", "wc_door", (0.41, 0, 0))
N("WineLock", "Node3D", "WineCabinet", position=(0.0, 1.0, 0.252), script=E("inspectable"), view_offset=(0, 0, 0.3),
  prompt=q("Inspect the keypad"), clue_title=q("The wine cabinet"),
  clue_text=q("A brass keypad on the cabinet door, and a label: \"Three figures. Ask the lamp.\""))
mesh("Panel", "WineCabinet/WineLock", "wc_panel")
N("Keypad", "Node3D", "WineCabinet/WineLock", position=(0, -0.01, 0.008), script=E("keypad"), code=q(SHADOW_CODE),
  solved_flag=sn("wine_open"), key_spacing=0.03)
body("Shell", "WineCabinet/WineLock", "wc_panel_shell", (0, 0, -0.01), layer=3)
pickup("Marbles", "WineCabinet", "it_marbles", (-0.15, 0.665, 0.02), rot=(0, 0, 0), radius=0.07, requires="wine_open")
pickup("GiltCorkscrew", "WineCabinet", "it_corkscrew", (0.17, 1.15, 0.02), rot=(-90, 20, 0), radius=0.07,
       requires="wine_open")

# ================================================================ hints
N("Hints", "Node")
hints = [
    ("Photograph", "The photograph", "", "photo_matched", "Photograph",
     ["An old photograph of this room hangs on the east wall, by the pantry door.",
      "Stand by it and compare the room with the picture: four things are not where they were.",
      "Look at the table's candlesticks, the chairs, the mantelpiece and the sideboard.",
      "The candlestick on the windowsill, the chair turned to the wall, the clock on the sideboard and the vase "
      "on the floor. Click each one to put it back."]),
    ("Gears", "The dumbwaiter gears", "", "gears_turned", "GearCase",
     ["The dumbwaiter in the pantry is worked by a gear train with three bare pegs.",
      "Gears turn each other only when their teeth just meet: too big and they jam, too small and they spin "
      "free. There are three sizes of gear about the house.",
      "Small gear: the pantry counter. Medium: the mantelpiece. Large: the sideboard drawer (match the room "
      "to the photograph first).",
      "Large, small, medium, from the crank's end. Then turn the crank."]),
    ("Seating", "The place cards", "", "seating_done", "Epergne",
     ["Eight place cards on the table, every one in the wrong place.",
      "Her Ladyship's seating note is on the mantelpiece. The butler's notes went down in the dumbwaiter.",
      "The fire is at the west end, the windows on the south side, the sideboard on the north.",
      "Head (fire end): Lord Whitlock. Sideboard side, from the fire: Countess Vane, the Vicar, Mr. Rook. "
      "Foot: Lady Whitlock. Window side, from her Ladyship: Colonel Bly, Miss Finch, Professor Hale."]),
    ("Bureau", "The bureau lock", "", "bureau_open", "Bureau",
     ["The bureau by the pantry door has four letter wheels: \"The wired word\".",
      "Pull the lever on the telegraph in the pantry. The Morse chart hangs by the fireplace.",
      "One of you watches the telegraph's lamp and calls out short and long; the other reads the chart. "
      "Playing alone? The telegraph prints a ticker tape you can carry to the chart.",
      "The wire comes out as nonsense, and the wheels don't even carry its letters: R. never wires plain. "
      "Read the clerk's pad on the telegraph desk.",
      "One place per room R. had already emptied: the study, the gadget room, the music wing and the "
      "garden. Move each letter four places back.",
      "The wire is FIPP; four letters back, the word is BELL."]),
    ("Shadow", "The wine cabinet", "", "wine_open", "WineCabinet",
     ["The wine cabinet in the pantry wants three figures. \"Ask the lamp.\"",
      "The lamp on the pantry's west wall throws the brass sculpture's shadow on the east wall.",
      "Turn the sculpture on its stand until the shadow makes three digits.",
      "The shadow reads %s." % SHADOW_CODE]),
    ("Engine", "The bell engine", "", "bells_rung", "BellEngine",
     ["The bell engine on the north wall needs its starting handle and its marbles.",
      "The handle is under the lid of the silver centrepiece (seat the guests); the marbles are in the wine "
      "cabinet.",
      "R.'s letter, in the bureau, gives the tune: his bells in the order he robbed the house, then back to the "
      "start. Each bell's plaque shows a room: owl the Study, cog the Gadget Room, lyre the Music Wing, orchid "
      "the Greenhouse.",
      "Owl, cog, lyre, orchid, owl. Gate A sends marbles left to gate B (cog, orchid) or right to gate C (owl, "
      "lyre). Flip the gates before each marble reaches them. Alone, the marbles fall more slowly."]),
]
for nm, title, req, done, spot, tiers in hints:
    p = {"script": E("hint"), "title": q(title)}
    if req:
        p["requires_flag"] = sn(req)
    p["done_flag"] = sn(done)
    p["tiers"] = Raw("PackedStringArray(%s)" % ", ".join('"%s"' % t.replace('"', '\\"') for t in tiers))
    p["spot"] = Raw('NodePath("../../%s")' % spot)
    N(nm, "Node", "Hints", **p)

N("Spawns", "Node3D")
N("Spawn1", "Marker3D", "Spawns", position=(-4.1, 0, 2.6), rotation_degrees=(0, -25, 0))
N("Spawn2", "Marker3D", "Spawns", position=(-3.3, 0, 2.6), rotation_degrees=(0, -10, 0))

# ---------------------------------------------------------------- write
ext = "".join(f'[ext_resource type="{t}" path="{p}" id="{i}"]\n' for t, p, i in EXT)
with open(OUT, "w") as f:
    f.write("[gd_scene format=3]\n\n" + ext + "\n" + "\n".join(SUBS) + "\n" + "\n".join(NODES))
print("wrote", OUT, len(NODES), "nodes;", "seating", SEATING, "tune", TUNE, "pegs", PEG_X, "bars", len(bars))
