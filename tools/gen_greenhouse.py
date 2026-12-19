#!/usr/bin/env python3
"""Writes scenes/levels/greenhouse.tscn: python3 tools/gen_greenhouse.py scenes/levels/greenhouse.tscn
(one-off generator; once the room ships, the .tscn is the source of truth and node names must not change)."""
import math
import random
import sys

OUT = sys.argv[1]

EXT = [
    ("Script", "res://scripts/levels/level.gd", "level"),
    ("Script", "res://scripts/interaction/inspectable.gd", "inspectable"),
    ("Script", "res://scripts/interaction/item_socket.gd", "socket"),
    ("Script", "res://scripts/interaction/flag_mover.gd", "mover"),
    ("Script", "res://scripts/interaction/flag_gate.gd", "flag_gate"),
    ("Script", "res://scripts/interaction/pickup.gd", "pickup"),
    ("Script", "res://scripts/interaction/readable.gd", "readable"),
    ("Script", "res://scripts/interaction/hint.gd", "hint"),
    ("Script", "res://scripts/puzzles/code_lock.gd", "code_lock"),
    ("Script", "res://scripts/puzzles/ring_stack.gd", "ring_stack"),
    ("Script", "res://scripts/puzzles/pipe_grid.gd", "pipe_grid"),
    ("Script", "res://scripts/puzzles/pressure_plate.gd", "plate"),
    ("Script", "res://scripts/puzzles/tilt_maze.gd", "tilt_maze"),
    ("Script", "res://scripts/puzzles/tilt_knob.gd", "tilt_knob"),
    ("Texture2D", "res://assets/textures/generated/planting_plan.png", "tex_plan"),
    ("Script", "res://scripts/art/bevel_box_mesh.gd", "bevel"),
    ("Script", "res://scripts/art/panel_frame.gd", "panel_frame"),
    ("Resource", "res://items/pruning_shears.tres", "it_shears"),
    ("Resource", "res://items/sprinkler_rose.tres", "it_rose"),
    ("Resource", "res://items/valve_wheel.tres", "it_valve"),
    ("Resource", "res://items/orchid_key.tres", "it_orchid_key"),
    ("Resource", "res://items/jade_frog.tres", "it_frog"),
    ("Resource", "res://items/gilded_scarab.tres", "it_scarab"),
    ("Resource", "res://items/dewdrop_pendant.tres", "it_pendant"),
    ("Material", "res://materials/floor_tiles.tres", "mat_floor"),
    ("Material", "res://materials/brick.tres", "mat_brick"),
    ("Material", "res://materials/glass.tres", "mat_glass"),
    ("Material", "res://materials/water.tres", "mat_water"),
    ("Material", "res://materials/iron_painted.tres", "mat_iron_painted"),
    ("Material", "res://materials/copper.tres", "mat_copper"),
    ("Material", "res://materials/terracotta.tres", "mat_terracotta"),
    ("Material", "res://materials/soil.tres", "mat_soil"),
    ("Material", "res://materials/grass.tres", "mat_grass"),
    ("Material", "res://materials/stone.tres", "mat_stone"),
    ("Material", "res://materials/wood.tres", "mat_wood"),
    ("Material", "res://materials/wood_world.tres", "mat_wood_world"),
    ("Material", "res://materials/wood_polished.tres", "mat_wood_polished"),
    ("Material", "res://materials/brass.tres", "mat_brass"),
    ("Material", "res://materials/brass_dark.tres", "mat_brass_dark"),
    ("Material", "res://materials/iron.tres", "mat_iron"),
    ("Material", "res://materials/leather.tres", "mat_leather"),
    ("Material", "res://materials/paper.tres", "mat_paper"),
    ("Material", "res://materials/void.tres", "mat_void"),
    ("FontFile", "res://assets/fonts/NothingYouCouldDo-Regular.ttf", "font_hand"),
    ("FontFile", "res://assets/fonts/LibreBaskerville-Regular.ttf", "font_serif"),
    ("PackedScene", "res://scenes/decor/palm.tscn", "decor_palm"),
    ("PackedScene", "res://scenes/decor/shrub.tscn", "decor_shrub"),
    ("PackedScene", "res://scenes/decor/potted_plant.tscn", "decor_potted_plant"),
    ("PackedScene", "res://scenes/decor/terracotta_pot.tscn", "decor_terracotta_pot"),
    ("PackedScene", "res://scenes/decor/fern.tscn", "decor_fern"),
    ("PackedScene", "res://scenes/decor/garden_bench.tscn", "decor_garden_bench"),
    ("PackedScene", "res://scenes/decor/watering_can.tscn", "decor_watering_can"),
    ("PackedScene", "res://scenes/decor/orchid.tscn", "decor_orchid"),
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
    p.update(pixel_size=size_px, text=q(text), font_size=fs, modulate=color, outline_size=0)
    N(name, "Label3D", parent, **p)



# ---------------------------------------------------------------- room shell
# Interior: x -4.5..4.5, z -4..4. Brick knee walls with iron-framed glass above, a pitched
# glass roof (ridge along X at z = 0). The south wall is the house: solid brick, entry door.
EAVE, RIDGE = 3.0, 4.6
ROOT = "Greenhouse"
N(ROOT, "Node3D", None, script=E("level"), title=q("The Greenhouse"))

sub("sky_mat", "ProceduralSkyMaterial", sky_top_color=(0.36, 0.55, 0.78, 1), sky_horizon_color=(0.78, 0.84, 0.86, 1),
    ground_bottom_color=(0.18, 0.22, 0.14, 1), ground_horizon_color=(0.7, 0.76, 0.7, 1), sun_angle_max=20.0)
sub("sky", "Sky", sky_material=S("sky_mat"))
sub("env", "Environment", background_mode=2, sky=S("sky"), ambient_light_source=3, ambient_light_energy=0.55,
    ambient_light_sky_contribution=0.8, reflected_light_source=2, tonemap_mode=4, tonemap_exposure=1.0,
    ssao_enabled=True, ssao_radius=0.8, ssao_intensity=2.0, ssil_enabled=True, ssil_radius=3.0, ssil_intensity=1.0,
    glow_enabled=True, glow_intensity=0.5, glow_bloom=0.04, volumetric_fog_enabled=True,
    volumetric_fog_density=0.01, volumetric_fog_albedo=(0.92, 0.97, 0.9, 1), volumetric_fog_anisotropy=0.6,
    adjustment_enabled=True, adjustment_saturation=1.08)
N("WorldEnvironment", "WorldEnvironment", environment=S("env"))

N("Room", "CSGCombiner3D", use_collision=True)
csg("Floor", (0, -0.1, 0), (9.4, 0.2, 8.4), "mat_floor")
csg("WallS", (0, EAVE / 2, 4.1), (9.4, EAVE, 0.2), "mat_brick")
csg("KneeN", (0, 0.4, -4.1), (9.4, 0.8, 0.2), "mat_brick")
csg("KneeW", (-4.6, 0.4, 0), (0.2, 0.8, 8.0), "mat_brick")
csg("KneeE", (4.6, 0.4, -1.85), (0.2, 0.8, 4.5), "mat_brick")
csg("WallE", (4.6, EAVE / 2, 2.25), (0.2, EAVE, 3.9), "mat_brick")
# Pump house: a brick lean-to in the south-east corner, gate on its west side.
csg("PumpW", (2.2, 1.3, 2.25), (0.2, 2.6, 3.7), "mat_brick")
csg("PumpN", (3.4, 1.3, 0.5), (2.4, 2.6, 0.2), "mat_brick")
csg("PumpRoof", (3.4, 2.68, 2.25), (2.6, 0.16, 3.9), "mat_wood_world")
csg("PumpDoorway", (2.2, 1.05, 2.5), (0.4, 2.1, 1.0), "mat_brick", "2")
csg("EntryDoorway", (-2.6, 1.1, 4.1), (1.1, 2.2, 0.4), "mat_brick", "2")
# Sills on the knee walls (and something for pots to stand on).
for nm, pos, size in [("SillN", (0, 0.83, -4.02), (9.2, 0.06, 0.34)), ("SillW", (-4.52, 0.83, 0), (0.34, 0.06, 7.8)),
                      ("SillE", (4.52, 0.83, -1.85), (0.34, 0.06, 4.3))]:
    csg(nm, pos, size, "mat_stone")

# Glass walls and roof: panes don't cast shadows; the ironwork does (stripes of morning sun).
mat_glass_off = {"cast_shadow": 0}
boxmesh("pane_ns", E("mat_glass"), (9.2, EAVE - 0.86, 0.012))
boxmesh("pane_w", E("mat_glass"), (0.012, EAVE - 0.86, 8.0))
boxmesh("pane_e", E("mat_glass"), (0.012, EAVE - 0.86, 4.5))
boxmesh("mullion", E("mat_iron_painted"), (0.04, EAVE - 0.86, 0.05))
boxmesh("mullion_side", E("mat_iron_painted"), (0.05, EAVE - 0.86, 0.04))
boxmesh("rail_ns", E("mat_iron_painted"), (9.2, 0.05, 0.06))
boxmesh("rail_w", E("mat_iron_painted"), (0.06, 0.05, 8.0))
boxmesh("rail_e", E("mat_iron_painted"), (0.06, 0.05, 4.5))
GY = (EAVE + 0.86) / 2
N("Glass", "Node3D")
mesh("PaneN", "Glass", "pane_ns", (0, GY, -4.08), cast_shadow=0)
mesh("PaneW", "Glass", "pane_w", (-4.58, GY, 0), cast_shadow=0)
mesh("PaneE", "Glass", "pane_e", (4.58, GY, -1.85), cast_shadow=0)
for i, x in enumerate([round(-4.5 + 0.75 * k, 3) for k in range(13)]):
    mesh(f"MullionN{i}", "Glass", "mullion", (x, GY, -4.06))
for i, z in enumerate([round(-3.75 + 0.75 * k, 3) for k in range(11)]):
    mesh(f"MullionW{i}", "Glass", "mullion_side", (-4.56, GY, z))
for i, z in enumerate([round(-3.75 + 0.75 * k, 3) for k in range(6)]):
    mesh(f"MullionE{i}", "Glass", "mullion_side", (4.56, GY, z))
for nm, y in [("Transom", 2.15), ("Plate", EAVE - 0.02)]:
    mesh(f"{nm}N", "Glass", "rail_ns", (0, y, -4.06))
    mesh(f"{nm}W", "Glass", "rail_w", (-4.56, y, 0))
    mesh(f"{nm}E", "Glass", "rail_e", (4.56, y, -1.85))
boxshape("glass_ns_shape", (9.4, EAVE, 0.1))
boxshape("glass_w_shape", (0.1, EAVE, 8.2))
boxshape("glass_e_shape", (0.1, EAVE, 4.5))
body("WallBodyN", "Glass", "glass_ns_shape", (0, EAVE / 2, -4.1))
body("WallBodyW", "Glass", "glass_w_shape", (-4.6, EAVE / 2, 0))
body("WallBodyE", "Glass", "glass_e_shape", (4.6, EAVE / 2, -1.85))

slope = math.degrees(math.atan2(RIDGE - EAVE, 4.1))
run = round(math.hypot(RIDGE - EAVE, 4.1), 3)
boxmesh("roof_pane", E("mat_glass"), (9.4, 0.012, run))
boxmesh("rafter", E("mat_iron_painted"), (0.05, 0.08, run))
boxmesh("ridge", E("mat_iron_painted"), (9.4, 0.12, 0.12))
boxmesh("purlin", E("mat_iron_painted"), (9.4, 0.04, 0.04))
sub("gable", "PrismMesh", material=E("mat_glass"), size=(8.2, RIDGE - EAVE, 0.012))
N("Roof", "Node3D")
for side, sz, rx in [("N", -1, -slope), ("S", 1, slope)]:
    c = (0, round((EAVE + RIDGE) / 2, 3), round(sz * 2.05, 3))
    mesh(f"Pane{side}", "Roof", "roof_pane", c, (round(rx, 3), 0, 0), cast_shadow=0)
    for i, x in enumerate([round(-4.5 + 0.75 * k, 3) for k in range(13)]):
        mesh(f"Rafter{side}{i}", "Roof", "rafter", (x, c[1] - 0.05, c[2]), (round(rx, 3), 0, 0))
    mesh(f"Purlin{side}", "Roof", "purlin", (0, c[1] - 0.06, c[2]), (round(rx, 3), 0, 0))
mesh("Ridge", "Roof", "ridge", (0, RIDGE, 0))
mesh("GableW", "Roof", "gable", (-4.6, (EAVE + RIDGE) / 2, 0), (0, 90, 0), cast_shadow=0)
mesh("GableE", "Roof", "gable", (4.6, (EAVE + RIDGE) / 2, 0), (0, 90, 0), cast_shadow=0)

# The garden outside the glass: lawn, clipped hedges (the maze is out there somewhere).
boxmesh("lawn", E("mat_grass"), (60, 0.1, 60))
mesh("Lawn", ".", "lawn", (0, -0.06, 0))
sub("hedge_mat", "StandardMaterial3D", albedo_color=(0.16, 0.3, 0.12, 1), roughness=0.95)
N("Hedges", "Node3D")
for i, (pos, size) in enumerate([((0, 0.9, -8.5), (14, 1.8, 1.0)), ((-9, 0.9, -2), (1.0, 1.8, 14)),
                                  ((9, 0.9, -3), (1.0, 1.8, 12)), ((-4, 0.9, -12), (6, 1.8, 1.0)),
                                  ((5, 0.9, -12.5), (8, 1.8, 1.0)), ((2.5, 0.9, -10.5), (1.0, 1.8, 3)),
                                  ((-6.5, 0.9, -10.0), (1.0, 1.8, 4))]):
    bevel(f"hedge_{i}", S("hedge_mat"), size, 0.15)
    mesh(f"Hedge{i}", "Hedges", f"hedge_{i}", pos)

# ---------------------------------------------------------------- lights
N("Sun", "DirectionalLight3D", rotation_degrees=(-32, 62, 0), light_color=(1, 0.92, 0.78, 1), light_energy=1.7,
  shadow_enabled=True, directional_shadow_max_distance=30.0, light_volumetric_fog_energy=1.5)
N("FillLight", "OmniLight3D", position=(0, 2.6, 0.5), light_color=(0.85, 1, 0.9, 1), light_energy=0.5,
  omni_range=6.0)
N("PumpLight", "OmniLight3D", position=(3.4, 2.2, 2.0), light_color=(1, 0.72, 0.45, 1), light_energy=1.1,
  shadow_enabled=True, omni_range=3.2)
N("EntryLight", "OmniLight3D", position=(-2.6, 2.3, 3.3), light_color=(1, 0.8, 0.6, 1), light_energy=0.5,
  omni_range=3.0)
N("ReflectionProbe", "ReflectionProbe", position=(0, 1.8, 0), size=(9.0, 3.6, 8.0), box_projection=True,
  enable_shadows=True, cull_mask=1023)

# ---------------------------------------------------------------- entry: the door from the music room
bevel("entry_door", E("mat_wood_polished"), (1.0, 2.15, 0.06), 0.015)
bevel("jamb", E("mat_wood_polished"), (0.08, 2.25, 0.08), 0.01)
bevel("door_head", E("mat_wood_polished"), (1.2, 0.1, 0.09), 0.01)
sub("knob", "SphereMesh", material=E("mat_brass"), radius=0.03, height=0.05)
N("EntryDoor", "Node3D", position=(-2.6, 0, 4.06))
mesh("Slab", "EntryDoor", "entry_door", (0, 1.075, 0))
N("Moulding", "Node3D", "EntryDoor", position=(0, 1.075, -0.035), rotation_degrees=(0, 180, 0), script=E("panel_frame"),
  size=(0.86, 2.0), width=0.05, depth=0.015, material=E("mat_wood_polished"))
mesh("Knob", "EntryDoor", "knob", (0.38, 1.0, -0.06))
mesh("JambL", "EntryDoor", "jamb", (-0.55, 1.125, -0.04))
mesh("JambR", "EntryDoor", "jamb", (0.55, 1.125, -0.04))
mesh("Head", "EntryDoor", "door_head", (0, 2.25, -0.04))

bevel("card_mesh", E("mat_paper"), (0.09, 0.002, 0.055), 0.00024)
boxshape("card_shape", (0.2, 0.16, 0.18))
N("EntryCan", None, ".", inst="decor_watering_can", position=(-2.0, 0, 3.8), rotation_degrees=(0, -30, 0))
cyl("crate_lid", E("mat_wood"), 0.22, 0.04, 20)
bevel("crate", E("mat_wood"), (0.5, 0.45, 0.4), 0.01)
boxshape("crate_shape", (0.5, 0.5, 0.4))
N("SeedCrate", "Node3D", position=(-3.75, 0, 3.6), rotation_degrees=(0, 10, 0))
mesh("Box", "SeedCrate", "crate", (0, 0.225, 0))
body("Body", "SeedCrate", "crate_shape", (0, 0.25, 0))
N("CallingCard", "Node3D", position=(-3.75, 0.45, 3.6), script=E("readable"), title=q("Calling card"),
  text=q("Charming greenhouse. Shame about the briars all over the trellis: I'd have cut them back for you, but I "
         "dropped the shears in the lily pond.\n\nThe pond won't drain for one, you know. Lucky you're two. And do "
         "water the marigolds: they look filthy.\n\n— R."))
mesh("Card", "CallingCard", "card_mesh", rot=(0, 25, 0))
body("Hitbox", "CallingCard", "card_shape", (0, 0.07, 0), layer=2)

# ---------------------------------------------------------------- west: the lily pond and its stepping stones
PX, PZ = -2.9, -0.6
N("Pond", "CSGCombiner3D", position=(PX, 0, PZ), use_collision=True)
N("Rim", "CSGBox3D", "Pond", position=(0, 0.25, 0), size=(1.9, 0.5, 2.7), material=E("mat_stone"))
N("Basin", "CSGBox3D", "Pond", operation=2, position=(0, 0.3, 0), size=(1.5, 0.5, 2.3), material=E("mat_stone"))
boxmesh("pond_bed", E("mat_soil"), (1.5, 0.02, 2.3))
mesh("PondBed", ".", "pond_bed", (PX, 0.055, PZ))
boxmesh("water_box", E("mat_water"), (1.48, 0.02, 2.28))
sub("lily_mat", "StandardMaterial3D", albedo_color=(0.18, 0.42, 0.15, 1), roughness=0.6)
cyl("lily_pad", S("lily_mat"), 0.13, 0.006, 20)
sub("lily_flower_mat", "StandardMaterial3D", albedo_color=(0.98, 0.95, 0.92, 1), roughness=0.5)
sub("lily_flower", "SphereMesh", material=S("lily_flower_mat"), radius=0.045, height=0.05)
N("PondWater", "Node3D", position=(PX, 0.42, PZ), script=E("mover"), flag=sn("pond_drained"), move_by=(0, -0.37, 0),
  duration=3.5, delay=0.5, sfx=sn("drain"))
mesh("Surface", "PondWater", "water_box", cast_shadow=0)
for i, (x, z) in enumerate([(-0.45, 0.7), (0.3, 0.9), (0.45, -0.6), (-0.3, -0.85), (0.1, 0.1)]):
    mesh(f"Pad{i}", "PondWater", "lily_pad", (x, 0.014, z))
    if i % 2 == 0:
        mesh(f"Flower{i}", "PondWater", "lily_flower", (x + 0.03, 0.035, z - 0.02))
# On the bed of the pond: the shears the rival dropped, and a jade frog.
N("PruningShears", "Node3D", position=(PX + 0.25, 0.075, PZ + 0.35), rotation_degrees=(0, 35, 0), scale=(1.7, 1.7, 1.7),
  script=E("pickup"), requires_flag=sn("pond_drained"), item=E("it_shears"), pick_radius=0.09)
N("JadeFrog", "Node3D", position=(PX - 0.2, 0.066, PZ - 0.7), rotation_degrees=(0, 150, 0), scale=(1.4, 1.4, 1.4),
  script=E("pickup"), requires_flag=sn("pond_drained"), item=E("it_frog"), pick_radius=0.08)

# Sluice plaque on the pond's south rim.
bevel("plaque", E("mat_brass"), (0.42, 0.22, 0.012), 0.004)
boxshape("plaque_shape", (0.44, 0.24, 0.05))
N("SluicePlaque", "Node3D", position=(PX, 0.3, PZ + 1.356), script=E("readable"), title=q("The sluice"),
  text=q("THE SLUICE\n\nThis pond drains only for company. Stand on both stepping stones together and the sluice "
         "opens.\n\nA lone burglar may stand on one stone for as long as he likes.\n\n— W."))
mesh("Plate", "SluicePlaque", "plaque", (0, 0, 0.006))
label("Text", "SluicePlaque", "THE SLUICE\nfor company only", (0, 0, 0.0125), 0.00032, fs=48,
      color=(0.2, 0.13, 0.05, 1))
body("Hitbox", "SluicePlaque", "plaque_shape", (0, 0, 0.02), layer=2)

# Stepping stones: one south of the pond, one far to the north. Too far apart for one person.
cyl("stone_disc", E("mat_stone"), 0.36, 0.06, 32)
sub("inlay", "TorusMesh", material=E("mat_brass_dark"), inner_radius=0.2, outer_radius=0.23, rings=40, ring_segments=6)
sub("plate_shape", "CylinderShape3D", radius=0.34, height=0.6)
for nm, pos, flag in [("StoneSouth", (PX, 0, 2.15), "plate_south"), ("StoneNorth", (PX, 0, -3.3), "plate_north")]:
    N(nm, "Area3D", position=pos, script=E("plate"), pressed_flag=sn(flag))
    N("Stone", "Node3D", nm, position=(0, 0.03, 0))
    mesh("Disc", f"{nm}/Stone", "stone_disc")
    mesh("Inlay", f"{nm}/Stone", "inlay", (0, 0.031, 0))
    N("Shape", "CollisionShape3D", nm, position=(0, 0.3, 0), shape=S("plate_shape"))
N("Sluice", "Node3D", position=(PX, 0.2, PZ), script=E("flag_gate"),
  flags=Raw('Array[StringName]([&"plate_south", &"plate_north"])'), result_flag=sn("pond_drained"))

# Water lily label: a little slate tag on a stake at the pond's corner.
sub("slate_mat", "StandardMaterial3D", albedo_color=(0.13, 0.14, 0.15, 1), roughness=0.7)
cyl("stake", E("mat_wood"), 0.008, 1.0, 8)
bevel("tag", S("slate_mat"), (0.11, 0.07, 0.008), 0.002)
boxshape("tag_shape", (0.16, 0.14, 0.08))


def plant_label(name, pos, yaw, latin, common, hour, parent=".", stake=0.3, requires="", locked=""):
    extra = {"requires_flag": sn(requires), "locked_text": q(locked)} if requires else {}
    N(name, "Node3D", parent, position=pos, rotation_degrees=(0, yaw, 0), script=E("readable"), title=q("Plant label"),
      text=q(f"{latin}\n{common}\n\nOpens at {hour} o'clock."), **extra)
    path = name if parent == "." else f"{parent}/{name}"
    mesh("Stake", path, "stake", (0, 0.05 - stake / 2, 0), scale=(1, stake, 1))
    mesh("Tag", path, "tag", (0, 0.06, 0.01), rot=(-15, 0, 0))
    label("Latin", path, latin, (0, 0.075, 0.016), 0.00018, font="font_hand", fs=64, color=(0.92, 0.92, 0.88, 1),
          rot=(-15, 0, 0))
    label("Common", path, common, (0, 0.045, 0.02), 0.00016, font="font_hand", fs=64, color=(0.92, 0.92, 0.88, 1),
          rot=(-15, 0, 0))
    body("Hitbox", path, "tag_shape", (0, 0.06, 0.01), layer=2)


# The water lily's label has slipped off its stake and lies on the pond bed, under the water.
plant_label("LilyLabel", (PX + 0.35, 0.13, PZ - 0.25), 20, "Nymphaea alba", "White water lily", "seven", stake=0.12,
            requires="pond_drained",
            locked="A slate plant label lies on the bottom of the pond. Through the ripples you can't make out a word.")

# Planter bed along the west wall: ferns.
bevel("bed_wall_w", E("mat_brick"), (0.08, 0.35, 7.6), 0.01)
boxmesh("bed_soil_w", E("mat_soil"), (0.32, 0.02, 7.6))
mesh("BedEdgeW", ".", "bed_wall_w", (-4.06, 0.175, 0))
mesh("BedSoilW", ".", "bed_soil_w", (-4.3, 0.3, 0))
for i, z in enumerate([-3.2, -1.9, -0.5, 0.9, 2.2]):
    N(f"FernW{i}", None, ".", inst="decor_fern", position=(-4.25, 0.3, z), rotation_degrees=(0, i * 67, 0))
N("PalmSW", None, ".", inst="decor_palm", position=(-4.0, 0, 3.0), rotation_degrees=(0, 30, 0))

# ---------------------------------------------------------------- centre: the fountain and its iron flower
FX, FZ = 0.2, 0.3
N("Fountain", "CSGCombiner3D", position=(FX, 0, FZ), use_collision=True)
N("Rim", "CSGCylinder3D", "Fountain", position=(0, 0.22, 0), radius=1.0, height=0.44, sides=40, material=E("mat_stone"))
N("Basin", "CSGCylinder3D", "Fountain", operation=2, position=(0, 0.3, 0), radius=0.88, height=0.44, sides=40,
  material=E("mat_stone"))
cyl("basin_water", E("mat_water"), 0.87, 0.02, 40)
cyl("stem", E("mat_iron_painted"), 0.03, 1.0, 16, 0.05)
cyl("stem_base", E("mat_stone"), 0.2, 0.2, 24, 0.26)
cyl("calyx", E("mat_copper"), 0.09, 0.08, 20, 0.04)
cyl("pistil", E("mat_brass"), 0.06, 0.02, 20)
sub("petal", "SphereMesh", material=E("mat_brass"), radius=0.075, height=0.32, radial_segments=20, rings=10)
sub("leaf", "SphereMesh", material=E("mat_copper"), radius=0.09, height=0.4, radial_segments=16, rings=8)
N("FountainWater", "Node3D", position=(FX, 0.12, FZ), script=E("mover"), flag=sn("pipes_connected"),
  move_by=(0, 0.24, 0), duration=4.0, delay=0.4, sfx=sn("water_flow"))
mesh("Surface", "FountainWater", "basin_water", cast_shadow=0)
N("IronFlower", "Node3D", position=(FX, 0, FZ))
mesh("Base", "IronFlower", "stem_base", (0, 0.2, 0))
mesh("Stem", "IronFlower", "stem", (0, 0.8, 0))
mesh("Calyx", "IronFlower", "calyx", (0, 1.32, 0))
mesh("Pistil", "IronFlower", "pistil", (0, 1.36, 0))
for i, (yaw, tilt) in enumerate([(30, 55), (210, 48)]):
    N(f"Leaf{i}", "Node3D", "IronFlower", position=(0, 0.7 + 0.18 * i, 0), rotation_degrees=(tilt, yaw, 0))
    mesh("Blade", f"IronFlower/Leaf{i}", "leaf", (0, 0.17, 0), scale=(0.7, 0.85, 0.12))
for i in range(6):
    n = f"Petal{i}"
    N(n, "Node3D", "IronFlower", position=(0, 1.34, 0), rotation_degrees=(-12, i * 60, 0), script=E("mover"),
      flag=sn("pipes_connected"), rotate_by_degrees=(88, 0, 0), duration=2.2, delay=2.0 + i * 0.12,
      sfx=sn("reveal") if i == 0 else sn(""))
    mesh("Leaf", f"IronFlower/{n}", "petal", (0, 0.15, 0.035), scale=(1, 1, 0.25))
N("OrchidKey", "Node3D", "IronFlower", position=(0.01, 1.385, 0), rotation_degrees=(0, 40, 0), scale=(1.2, 1.2, 1.2),
  script=E("pickup"), requires_flag=sn("pipes_connected"), item=E("it_orchid_key"), pick_radius=0.07)
# Feed pipe from the pump house: along the floor, up and over the fountain rim.
cyl("feed_pipe", E("mat_copper"), 0.035, 1.0, 16)
sub("elbow", "SphereMesh", material=E("mat_copper"), radius=0.045, height=0.09, radial_segments=16, rings=8)
N("FeedPipe", "Node3D", position=(0, 0, 0.8))
mesh("Run", "FeedPipe", "feed_pipe", (1.625, 0.05, 0), rot=(0, 0, 90), scale=(1, 0.95, 1))
mesh("Riser", "FeedPipe", "feed_pipe", (1.15, 0.3, 0), scale=(1, 0.5, 1))
mesh("Over", "FeedPipe", "feed_pipe", (1.0, 0.55, 0), rot=(0, 0, 90), scale=(1, 0.3, 1))
mesh("Spout", "FeedPipe", "feed_pipe", (0.85, 0.475, 0), scale=(1, 0.15, 1))
mesh("ElbowLow", "FeedPipe", "elbow", (1.15, 0.05, 0))
mesh("ElbowHigh", "FeedPipe", "elbow", (1.15, 0.55, 0))
mesh("ElbowSpout", "FeedPipe", "elbow", (0.85, 0.55, 0))
cyl("trickle", E("mat_water"), 0.008, 0.3, 8, 0.012)
# Hidden under the floor until outlet II runs, then it rises to hang from the spout.
N("Trickle", "Node3D", "FeedPipe", position=(0.85, -0.47, 0), script=E("mover"), flag=sn("fountain_flowing"),
  move_by=(0, 0.72, 0), duration=0.8, delay=0.2, sfx=sn("water_flow"), follow=True)
mesh("Stream", "FeedPipe/Trickle", "trickle", (0, 0, 0), cast_shadow=0)
N("Bench", None, ".", inst="decor_garden_bench", position=(-0.4, 0, 2.55), rotation_degrees=(0, 180, 0))

# ---------------------------------------------------------------- south: potting bench with the almanac
bevel("pb_top", E("mat_wood"), (2.0, 0.05, 0.55), 0.01)
bevel("pb_leg", E("mat_wood"), (0.06, 0.85, 0.06), 0.008)
bevel("pb_shelf", E("mat_wood"), (1.9, 0.03, 0.5), 0.006)
bevel("pb_back", E("mat_wood"), (2.0, 0.5, 0.03), 0.006)
boxshape("pb_shape", (2.0, 0.9, 0.55))
cyl("small_pot", E("mat_terracotta"), 0.075, 0.13, 20, 0.055)
cyl("pot_soil", E("mat_soil"), 0.068, 0.01, 20)
sub("marigold_mat", "StandardMaterial3D", albedo_color=(1.0, 0.55, 0.08, 1), roughness=0.6)
sub("marigold", "SphereMesh", material=S("marigold_mat"), radius=0.03, height=0.035, radial_segments=12, rings=6)
sub("foliage_mat", "StandardMaterial3D", albedo_color=(0.2, 0.4, 0.14, 1), roughness=0.8)
sub("foliage", "SphereMesh", material=S("foliage_mat"), radius=0.07, height=0.08, radial_segments=12, rings=6)
bevel("almanac", E("mat_leather"), (0.22, 0.03, 0.29), 0.004)
bevel("almanac_page", E("mat_paper"), (0.2, 0.026, 0.27), 0.002)
boxshape("almanac_shape", (0.26, 0.1, 0.32))
N("PottingBench", "Node3D", position=(0.9, 0, 3.7))
mesh("Top", "PottingBench", "pb_top", (0, 0.875, 0))
mesh("Shelf", "PottingBench", "pb_shelf", (0, 0.25, 0))
mesh("Back", "PottingBench", "pb_back", (0, 1.12, 0.26))
for i, (x, z) in enumerate([(-0.95, -0.24), (0.95, -0.24), (-0.95, 0.24), (0.95, 0.24)]):
    mesh(f"Leg{i}", "PottingBench", "pb_leg", (x, 0.425, z))
body("Body", "PottingBench", "pb_shape", (0, 0.45, 0))
for i, x in enumerate([-0.75, -0.45, 0.55, 0.8]):
    N(f"Pot{i}", "Node3D", "PottingBench", position=(x, 0.965, 0.05 * (i % 2)))
    mesh("Clay", f"PottingBench/Pot{i}", "small_pot")
    mesh("Soil", f"PottingBench/Pot{i}", "pot_soil", (0, 0.06, 0))
    if i < 2:
        mesh("Leaves", f"PottingBench/Pot{i}", "foliage", (0, 0.1, 0))
    for k in range(3 if i < 2 else 0):
        mesh(f"Bloom{k}", f"PottingBench/Pot{i}", "marigold", (-0.03 + 0.03 * k, 0.15 + 0.01 * (k % 2), 0.02 * (k - 1)))
for i, x in enumerate([-0.6, 0.0, 0.6]):
    N(f"ShelfPot{i}", None, "PottingBench", inst="decor_terracotta_pot", position=(x, 0.265, 0), scale=(0.4, 0.4, 0.4))
N("Almanac", "Node3D", "PottingBench", position=(0.1, 0.915, -0.05), rotation_degrees=(0, -12, 0), script=E("readable"),
  title=q("The gardener's almanac"),
  text=q("THE GARDENER'S ALMANAC\nwith notes by Lord Whitlock\n\n\"A flower clock keeps time without a spring: each "
         "bloom opens at its own hour of the morning.\"\n\nIn the margin: \"Mine keeps the valve wheel for the water "
         "main. Set each ring to the hour its flower opens. Which flower grows in which ring I painted on the planting "
         "plan, and the hours are on the labels in the beds: a burglar would need both.\""))
mesh("Cover", "PottingBench/Almanac", "almanac")
mesh("Pages", "PottingBench/Almanac", "almanac_page", (0.005, 0.002, 0))
label("Title", "PottingBench/Almanac", "The Gardener's\nAlmanac", (0, 0.016, 0), 0.00028, fs=56,
      color=(0.92, 0.82, 0.55, 1), rot=(-90, 0, 0))
body("Hitbox", "PottingBench/Almanac", "almanac_shape", (0, 0.03, 0), layer=2)
N("WateringCan", None, "PottingBench", inst="decor_watering_can", position=(0.8, 0.9, -0.1), rotation_degrees=(0, 200, 0))
# The planting plan, pinned to the wall over the bench: the flower clock's huddle hint.
sub("plan_mat", "StandardMaterial3D", albedo_texture=E("tex_plan"), roughness=0.9)
sub("plan_face", "QuadMesh", material=S("plan_mat"), size=Raw("Vector2(0.64, 0.45)"))
bevel("plan_frame", E("mat_wood_polished"), (0.72, 0.53, 0.025), 0.008)
boxshape("plan_shape", (0.72, 0.53, 0.05))
N("PlantingPlan", "Node3D", position=(1.15, 1.62, 3.975), rotation_degrees=(0, 180, 0), script=E("inspectable"),
  view_offset=(0, 0, 0.85), prompt=q("Look at the planting plan"), clue_title=q("Planting plan: the clock bed"),
  clue_text=q("A watercolour plan of a round bed in three rings, each painted with its own flower but none of them "
              "named. Outer ring: purple trumpet flowers. Middle ring: orange daisy-like flowers. Inner ring: white "
              "flowers sitting on green pads."))
mesh("Frame", "PlantingPlan", "plan_frame")
mesh("Face", "PlantingPlan", "plan_face", (0, 0, 0.0135))
body("Shell", "PlantingPlan", "plan_shape", layer=3)

# ---------------------------------------------------------------- north: the flower clock and the trellis
CX, CZ = 0.4, -3.2
cyl("clock_column", E("mat_iron_painted"), 0.1, 0.3, 20, 0.12)
cyl("clock_foot", E("mat_stone"), 0.3, 0.1, 24)
bevel("clock_box", E("mat_iron_painted"), (0.36, 0.32, 0.2), 0.02)
bevel("recess_h", E("mat_iron_painted"), (0.32, 0.03, 0.1), 0.005)
bevel("recess_v", E("mat_iron_painted"), (0.03, 0.25, 0.1), 0.005)
bevel("clock_face", E("mat_iron_painted"), (0.6, 0.6, 0.05), 0.02)
bevel("clock_door", E("mat_brass_dark"), (0.24, 0.2, 0.012), 0.004)
bevel("cubby", E("mat_void"), (0.26, 0.22, 0.02), 0.002)
boxshape("clock_body_shape", (0.24, 0.95, 0.24))
boxshape("clock_shell", (0.6, 0.6, 0.06))
boxshape("door_shape", (0.26, 0.22, 0.04))
N("ClockPedestal", "Node3D", position=(CX, 0, CZ))
mesh("Foot", "ClockPedestal", "clock_foot", (0, 0.05, 0))
mesh("Column", "ClockPedestal", "clock_column", (0, 0.2, -0.03))
mesh("Neck", "ClockPedestal", "clock_column", (0, 0.81, -0.03), scale=(0.8, 1, 0.8))
mesh("Box", "ClockPedestal", "clock_box", (0, 0.5, -0.04))
mesh("Cubby", "ClockPedestal", "cubby", (0, 0.5, 0.062))
mesh("RecessTop", "ClockPedestal", "recess_h", (0, 0.625, 0.105))
mesh("RecessLow", "ClockPedestal", "recess_h", (0, 0.375, 0.105))
mesh("RecessL", "ClockPedestal", "recess_v", (-0.145, 0.5, 0.105))
mesh("RecessR", "ClockPedestal", "recess_v", (0.145, 0.5, 0.105))
body("Body", "ClockPedestal", "clock_body_shape", (0, 0.475, -0.02))
N("CubbyDoor", "Node3D", "ClockPedestal", position=(-0.13, 0.5, 0.157), script=E("mover"), flag=sn("flower_clock_open"),
  rotate_by_degrees=(0, -105, 0), duration=0.9, delay=0.3, sfx=sn("reveal"))
mesh("Door", "ClockPedestal/CubbyDoor", "clock_door", (0.13, 0, 0))
mesh("Knob", "ClockPedestal/CubbyDoor", "knob", (0.22, 0, 0.012), scale=(0.4, 0.4, 0.4))
N("ValveWheel", "Node3D", "ClockPedestal", position=(0, 0.5, 0.1), rotation_degrees=(0, 0, 0), script=E("pickup"),
  requires_flag=sn("flower_clock_open"), item=E("it_valve"), pick_radius=0.07)
HOURS = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"]
rings = "Array[PackedStringArray]([%s])" % ", ".join(
    "PackedStringArray(%s)" % ", ".join('"%s"' % h for h in HOURS) for _ in range(3))
N("FlowerClock", "Node3D", position=(CX, 1.2, CZ + 0.02), rotation_degrees=(-35, 0, 0), script=E("inspectable"),
  view_offset=(0, 0.04, 0.62), focus_offset=(0, -0.02, 0), prompt=q("Inspect the flower clock"),
  clue_title=q("The flower clock"),
  clue_text=q("Three rings of hours, I to XII. Each ring once had a flower painted on it, but the paint has flaked "
              "away to bare iron. A valve-wheel shape shows through the little door beneath."))
mesh("Face", "FlowerClock", "clock_face", (0, 0, -0.025))
N("Rings", "Node3D", "FlowerClock", position=(0, 0.02, 0.002), script=E("ring_stack"), rings=Raw(rings),
  outer_radius=0.24, ring_width=0.055)
N("Lock", "Node", "FlowerClock/Rings", script=E("code_lock"), code=Raw("PackedInt32Array(4, 8, 6)"),
  solved_flag=sn("flower_clock_open"))
body("Shell", "FlowerClock", "clock_shell", (0, 0, -0.03), layer=3)

# Trellis with the morning glory, against the north glass.
sub("glory_mat", "StandardMaterial3D", albedo_color=(0.45, 0.22, 0.75, 1), roughness=0.5)
sub("glory", "SphereMesh", material=S("glory_mat"), radius=0.012, height=0.008, radial_segments=12, rings=4)
bevel("trellis_slat", E("mat_wood"), (0.03, 1.8, 0.02), 0.004)
bevel("trellis_rail", E("mat_wood"), (0.9, 0.03, 0.02), 0.004)
N("Trellis", "Node3D", position=(1.7, 0.86, -3.86))
for i in range(5):
    mesh(f"Slat{i}", "Trellis", "trellis_slat", (-0.4 + 0.2 * i, 0.9, 0))
for i in range(6):
    mesh(f"Rail{i}", "Trellis", "trellis_rail", (0, 0.15 + 0.3 * i, 0.02))
rnd = random.Random(4)
for i in range(44):
    x, y = rnd.uniform(-0.42, 0.42), rnd.uniform(0.1, 1.75)
    mesh(f"Vine{i}", "Trellis", "foliage", (round(x, 3), round(y, 3), 0.05), scale=(0.5, 0.5, 0.3))
    if i % 2 == 0:
        mesh(f"Glory{i}", "Trellis", "glory", (round(x + 0.04, 3), round(y + 0.03, 3), 0.085), rot=(90, 0, 0),
             scale=(2.2, 2.2, 2.2))
plant_label("GloryLabel", (1.45, 1.05, -3.72), 0, "Ipomoea purpurea", "Morning glory", "five", requires="briars_cut",
            locked="There's a plant label on the trellis, but the briars are too thick to read it through.")
boxmesh("bed_n", E("mat_soil"), (3.6, 0.02, 0.34))
bevel("bed_wall_n", E("mat_brick"), (3.6, 0.35, 0.08), 0.01)
mesh("BedSoilN", ".", "bed_n", (-2.0, 0.3, -3.8))
mesh("BedEdgeN", ".", "bed_wall_n", (-2.0, 0.175, -3.58))
for i, x in enumerate([-3.6, -1.6, -0.6]):
    N(f"FernN{i}", None, ".", inst="decor_fern", position=(x, 0.3, -3.8), rotation_degrees=(0, 40 + i * 50, 0))
N("ShrubN", None, ".", inst="decor_shrub", position=(-0.55, 0, -2.45))
for i, x in enumerate([-3.8, -2.2, -0.9, 0.9]):
    N(f"SillPlant{i}", None, ".", inst="decor_potted_plant", position=(x, 0.86, -4.0), scale=(0.55, 0.55, 0.55),
      rotation_degrees=(0, i * 77, 0))

# ---------------------------------------------------------------- east: the pump house
bevel("gate_bar", E("mat_iron_painted"), (0.025, 2.0, 0.025), 0.004)
bevel("gate_rail", E("mat_iron_painted"), (0.025, 0.04, 0.95), 0.004)
boxshape("gate_shape", (0.08, 2.05, 0.95))
N("PumpGate", "Node3D", position=(2.15, 0, 2.02), rotation_degrees=(0, 100, 0))
for i in range(7):
    mesh(f"Bar{i}", "PumpGate", "gate_bar", (0, 1.0, round(0.06 + 0.14 * i, 3)))
for i, y in enumerate([0.15, 1.05, 1.95]):
    mesh(f"Rail{i}", "PumpGate", "gate_rail", (0, y, 0.475))
body("Body", "PumpGate", "gate_shape", (0, 1.02, 0.475))
# Briars: tangled thorny canes grown over the trellis and its label. Cut them and they fall away.
sub("briar_mat", "StandardMaterial3D", albedo_color=(0.24, 0.2, 0.1, 1), roughness=0.85)
cyl("cane", S("briar_mat"), 0.005, 1.0, 6, 0.009)
sub("rose_mat", "StandardMaterial3D", albedo_color=(0.6, 0.05, 0.1, 1), roughness=0.6)
sub("rose", "SphereMesh", material=S("rose_mat"), radius=0.025, height=0.04, radial_segments=10, rings=5)
N("Briars", "Node3D", position=(1.55, 0, -3.6), rotation_degrees=(0, 90, 0), script=E("mover"), flag=sn("briars_cut"),
  rotate_by_degrees=(0, 0, 82), move_by=(0, 0, 0.12), duration=1.0, delay=0.5, sfx=sn("snip"))
rnd = random.Random(11)
for i in range(70):
    y, z = rnd.uniform(0.15, 1.95), rnd.uniform(-0.48, 0.48)
    mesh(f"Cane{i}", "Briars", "cane", (round(rnd.uniform(-0.05, 0.03), 3), round(y, 3), round(z, 3)),
         rot=(round(rnd.uniform(-80, 80)), 0, round(rnd.uniform(-25, 25))), scale=(1, round(rnd.uniform(0.35, 0.8), 2), 1))
    for k in range(2):
        mesh(f"Leaf{i}_{k}", "Briars", "foliage", (round(rnd.uniform(-0.06, 0.02), 3), round(y + rnd.uniform(-0.15, 0.15), 3),
                                               round(z + rnd.uniform(-0.15, 0.15), 3)), scale=(0.2, 0.3, 0.38))
    if i % 4 == 0:
        mesh(f"Rose{i}", "Briars", "rose", (-0.06, round(y + 0.05, 3), round(z, 3)))
boxshape("briar_shape", (0.12, 1.9, 0.95))
N("Snip", "Node3D", "Briars", position=(-0.06, 1.15, 0), script=E("socket"), require_inspect=False,
  accepts=sn("pruning_shears"), filled_flag=sn("briars_cut"),
  empty_hint=q("Thorny briars, woven right through the trellis. Something sharp would cut them"))
N("Anchor", "Node3D", "Briars/Snip", position=(-0.04, 0, 0), rotation_degrees=(0, -90, 20))
body("Hitbox", "Briars/Snip", "briar_shape", (0, -0.15, 0), layer=2)

# Inside: the water main with its valve stem, the pipe panel, a tank, a shelf.
cyl("main_pipe", E("mat_copper"), 0.05, 1.0, 16)
cyl("stem_pipe", E("mat_iron"), 0.012, 0.12, 12)
boxshape("valve_shape", (0.16, 0.16, 0.12))
mesh("MainRiser", ".", "main_pipe", (4.42, 0.6, 1.35), scale=(1, 1.2, 1))
mesh("MainTop", ".", "main_pipe", (4.42, 1.2, 1.7), rot=(90, 0, 0), scale=(1, 0.7, 1))
N("ValveStem", "Node3D", position=(4.36, 1.2, 1.62), rotation_degrees=(0, -90, 0), script=E("socket"),
  require_inspect=False, accepts=sn("valve_wheel"), filled_flag=sn("valve_fitted"),
  empty_hint=q("A bare valve stem on the water main. Its wheel is missing"))
mesh("Stem", "ValveStem", "stem_pipe", (0, 0, 0.05), rot=(90, 0, 0))
N("Anchor", "Node3D", "ValveStem", position=(0, 0, 0.1))
body("Hitbox", "ValveStem", "valve_shape", (0, 0, 0.06), layer=2)

bevel("pipe_board", E("mat_wood"), (0.78, 0.56, 0.03), 0.008)
boxshape("pipe_shell", (0.8, 0.58, 0.06))
N("PipePanel", "Node3D", position=(4.47, 1.3, 2.55), rotation_degrees=(0, -90, 0), script=E("inspectable"),
  view_offset=(0, 0.02, 0.75), focus_offset=(0, 0, 0), prompt=q("Inspect the pipework"),
  clue_title=q("The pipework"),
  clue_text=q("A panel of turnable pipe sections. The water main comes in on the left; two pipes leave on the "
              "right, stamped only I and II. Little sight glasses show where the water reaches. Where do they go?"))
mesh("Board", "PipePanel", "pipe_board", (0, 0, 0.015))
N("Frame", "Node3D", "PipePanel", position=(0, 0, 0.03), script=E("panel_frame"), size=(0.78, 0.56), width=0.04,
  depth=0.02, material=E("mat_brass_dark"))
GRID = ["ILILI", "ILTIL", "LLTLI"]
GRID_FIXED = ["ILILi", "iLTIL", "LLTLI"]
START = [2, 3, 1, 3, 1,
         1, 0, 2, 1, 0,
         1, 2, 1, 1, 2]
N("Pipes", "Node3D", "PipePanel", position=(0, -0.01, 0.03), script=E("pipe_grid"),
  layout=Raw("PackedStringArray(%s)" % ", ".join('"%s"' % r for r in GRID_FIXED)),
  rotations=Raw("PackedInt32Array(%s)" % ", ".join(map(str, START))), tile_size=0.1, source_cell=Raw("Vector2i(0, 1)"),
  source_side=8, sink_cell=Raw("Vector2i(4, 2)"), sink_side=2, solve_requires=sn("valve_fitted"),
  solved_flag=sn("pipes_connected"), outlets=Raw("Array[Vector2i]([Vector2i(4, 0), Vector2i(4, 2)])"),
  outlet_sides=Raw("PackedInt32Array(2, 2)"),
  outlet_flags=Raw('Array[StringName]([&"beds_flowing", &"fountain_flowing"])'))
label("In", "PipePanel", "MAIN", (-0.33, 0.21, 0.035), 0.00026, fs=48, color=(0.92, 0.8, 0.5, 1))
label("Out1", "PipePanel", "I", (0.34, 0.135, 0.035), 0.00034, fs=48, color=(0.92, 0.8, 0.5, 1))
label("Out2", "PipePanel", "II", (0.34, -0.065, 0.035), 0.00034, fs=48, color=(0.92, 0.8, 0.5, 1))
label("Gauge", "PipePanel", "THE VALVE ON THE MAIN GIVES FULL PRESSURE", (0, -0.235, 0.035), 0.00018, fs=48,
      color=(0.92, 0.8, 0.5, 1))
body("Shell", "PipePanel", "pipe_shell", (0, 0, 0.01), layer=3)

cyl("tank", E("mat_copper"), 0.38, 1.5, 32)
cyl("tank_cap", E("mat_copper"), 0.2, 0.2, 32, 0.38)
sub("tank_shape", "CylinderShape3D", radius=0.4, height=1.7)
N("Tank", "Node3D", position=(3.95, 0, 3.55))
mesh("Drum", "Tank", "tank", (0, 0.75, 0))
mesh("Cap", "Tank", "tank_cap", (0, 1.6, 0))
body("Body", "Tank", "tank_shape", (0, 0.85, 0))
bevel("shelf", E("mat_wood"), (0.3, 0.03, 0.9), 0.006)
sub("jar_mat", "StandardMaterial3D", albedo_color=(0.55, 0.7, 0.6, 0.5), transparency=1, roughness=0.1)
cyl("jar", S("jar_mat"), 0.05, 0.14, 16)
mesh("Shelf", ".", "shelf", (4.35, 1.65, 0.95))
for i, z in enumerate([0.65, 0.8, 1.25]):
    mesh(f"Jar{i}", ".", "jar", (4.35, 1.735, z))
N("GildedScarab", "Node3D", position=(4.33, 1.672, 1.02), rotation_degrees=(0, -70, 0), scale=(1.3, 1.3, 1.3),
  script=E("pickup"), item=E("it_scarab"), pick_radius=0.05)
N("PumpCan", None, ".", inst="decor_watering_can", position=(2.6, 0, 3.7), rotation_degrees=(0, 80, 0))

# ---------------------------------------------------------------- north-east: the orchid house
# A glass room inside the glasshouse. Glass door in its south face, keyhole for the orchid key.
OX0, OZ1 = 2.2, -1.0
boxmesh("oh_pane_w", E("mat_glass"), (0.012, 2.4, 3.1))
boxmesh("oh_pane_s1", E("mat_glass"), (0.75, 2.4, 0.012))
boxmesh("oh_pane_s2", E("mat_glass"), (0.55, 2.4, 0.012))
boxmesh("oh_roof", E("mat_glass"), (2.4, 0.012, 3.1))
bevel("oh_post", E("mat_iron_painted"), (0.05, 2.45, 0.05), 0.006)
bevel("oh_beam_x", E("mat_iron_painted"), (2.4, 0.05, 0.05), 0.006)
bevel("oh_beam_z", E("mat_iron_painted"), (0.05, 0.05, 3.1), 0.006)
boxshape("oh_w_shape", (0.08, 2.45, 3.1))
boxshape("oh_s1_shape", (0.75, 2.45, 0.08))
boxshape("oh_s2_shape", (0.55, 2.45, 0.08))
N("OrchidHouse", "Node3D")
mesh("PaneW", "OrchidHouse", "oh_pane_w", (OX0, 1.2, -2.55), cast_shadow=0)
mesh("PaneS1", "OrchidHouse", "oh_pane_s1", (OX0 + 0.375, 1.2, OZ1), cast_shadow=0)
mesh("PaneS2", "OrchidHouse", "oh_pane_s2", (4.225, 1.2, OZ1), cast_shadow=0)
mesh("Roof", "OrchidHouse", "oh_roof", (3.4, 2.45, -2.55), cast_shadow=0)
for i, (x, z) in enumerate([(OX0, OZ1), (OX0, -2.55), (OX0, -4.0), (2.95, OZ1), (3.95, OZ1), (4.5, OZ1)]):
    mesh(f"Post{i}", "OrchidHouse", "oh_post", (x, 1.225, z))
mesh("BeamS", "OrchidHouse", "oh_beam_x", (3.4, 2.45, OZ1))
mesh("BeamW", "OrchidHouse", "oh_beam_z", (OX0, 2.45, -2.55))
mesh("BeamMid", "OrchidHouse", "oh_beam_x", (3.4, 2.45, -2.55))
body("BodyW", "OrchidHouse", "oh_w_shape", (OX0, 1.225, -2.55))
body("BodyS1", "OrchidHouse", "oh_s1_shape", (OX0 + 0.375, 1.225, OZ1))
body("BodyS2", "OrchidHouse", "oh_s2_shape", (4.225, 1.225, OZ1))
label("Sign", "OrchidHouse", "ORCHIDACEAE", (3.45, 2.3, OZ1 + 0.03), 0.0005, fs=56, color=(0.92, 0.82, 0.5, 1))
bevel("od_frame_v", E("mat_iron_painted"), (0.04, 2.3, 0.04), 0.005)
bevel("od_frame_h", E("mat_iron_painted"), (0.98, 0.04, 0.04), 0.005)
boxmesh("od_glass", E("mat_glass"), (0.94, 2.26, 0.01))
bevel("od_lock", E("mat_brass"), (0.08, 0.14, 0.03), 0.006)
boxshape("od_shape", (1.0, 2.3, 0.06))
boxshape("od_lock_shape", (0.12, 0.18, 0.08))
N("OrchidDoor", "Node3D", position=(2.95, 0, OZ1), script=E("mover"), flag=sn("orchid_unlocked"),
  rotate_by_degrees=(0, -100, 0), duration=1.6, delay=0.4, sfx=sn("door"))
mesh("Glass", "OrchidDoor", "od_glass", (0.5, 1.17, 0), cast_shadow=0)
mesh("StileL", "OrchidDoor", "od_frame_v", (0.02, 1.17, 0))
mesh("StileR", "OrchidDoor", "od_frame_v", (0.98, 1.17, 0))
mesh("RailTop", "OrchidDoor", "od_frame_h", (0.5, 2.3, 0))
mesh("RailMid", "OrchidDoor", "od_frame_h", (0.5, 1.0, 0))
mesh("RailLow", "OrchidDoor", "od_frame_h", (0.5, 0.04, 0))
body("Body", "OrchidDoor", "od_shape", (0.5, 1.17, 0))
N("Keyhole", "Node3D", "OrchidDoor", position=(0.88, 1.05, 0.035), script=E("socket"), require_inspect=False,
  accepts=sn("orchid_key"), filled_flag=sn("orchid_unlocked"),
  empty_hint=q("The orchid house is locked. A keyhole with an orchid engraved round it"))
mesh("Plate", "OrchidDoor/Keyhole", "od_lock")
N("Anchor", "Node3D", "OrchidDoor/Keyhole", position=(0, 0, 0.02), rotation_degrees=(0, 90, 0))
body("Hitbox", "OrchidDoor/Keyhole", "od_lock_shape", layer=2)

cyl("plinth_col", E("mat_stone"), 0.16, 0.85, 24, 0.19)
cyl("plinth_top", E("mat_stone"), 0.24, 0.06, 24)
sub("plinth_shape", "CylinderShape3D", radius=0.24, height=0.9)
N("PrizePlinth", "Node3D", position=(3.45, 0, -2.6))
mesh("Column", "PrizePlinth", "plinth_col", (0, 0.425, 0))
mesh("Top", "PrizePlinth", "plinth_top", (0, 0.88, 0))
body("Body", "PrizePlinth", "plinth_shape", (0, 0.45, 0))
N("PrizeOrchid", None, "PrizePlinth", inst="decor_orchid", position=(-0.05, 0.91, -0.05))
N("DewdropPendant", "Node3D", "PrizePlinth", position=(0.1, 0.92, 0.12), rotation_degrees=(0, 20, 0),
  script=E("pickup"), requires_flag=sn("orchid_unlocked"), item=E("it_pendant"), pick_radius=0.07)
N("FinalCard", "Node3D", "PrizePlinth", position=(-0.13, 0.912, 0.13), script=E("readable"), title=q("Calling card"),
  read_flag=sn("greenhouse_card_read"),
  text=q("You found the orchid. I found what was under its pot: the Engine's next set of plans.\n\nThey lead out into "
         "the hedge maze. Do try not to get lost.\n\n— R.\n\n(To be continued: this is the end of the current "
         "build.)"))
mesh("Card", "PrizePlinth/FinalCard", "card_mesh", rot=(0, -20, 0))
body("Hitbox", "PrizePlinth/FinalCard", "card_shape", (0, 0.07, 0), layer=2)
N("OrchidPalm", None, ".", inst="decor_palm", position=(4.1, 0, -3.6), rotation_degrees=(0, 80, 0))
N("OrchidFern", None, ".", inst="decor_fern", position=(2.6, 0, -3.6), rotation_degrees=(0, 10, 0))
N("OrchidPot", None, ".", inst="decor_potted_plant", position=(4.2, 0, -1.5), scale=(0.8, 0.8, 0.8))
N("OrchidLight", "OmniLight3D", position=(3.4, 2.1, -2.6), light_color=(1, 0.9, 0.95, 1), light_energy=0.4,
  omni_range=2.2)


# ---------------------------------------------------------------- entry: the marble maze on its stand
# A tilting marble maze in a glass-topped box; four knobs tilt it, a fifth starts again. Roll the
# marble into the hole and the stand's drawer slides open on the sprinkler rose.
MAZE = ["########",
        "#o.#...#",
        "#......#",
        "##.#..##",
        "#...#..#",
        "#...#.x#",
        "#.##...#",
        "########"]
bevel("ms_top", E("mat_wood_polished"), (0.5, 0.04, 0.5), 0.008)
bevel("ms_body", E("mat_wood_polished"), (0.44, 0.5, 0.42), 0.01)
bevel("ms_leg", E("mat_wood_polished"), (0.05, 0.3, 0.05), 0.008)
bevel("ms_drawer", E("mat_wood"), (0.3, 0.1, 0.36), 0.006)
bevel("ms_rim", E("mat_brass_dark"), (0.42, 0.03, 0.42), 0.006)
boxshape("ms_shape", (0.5, 0.86, 0.5))
boxshape("maze_shell", (0.44, 0.06, 0.44))
cyl("knob_cap", E("mat_brass"), 0.018, 0.022, 16)
cyl("reset_cap", E("mat_copper"), 0.014, 0.018, 16)
boxshape("knob_shape", (0.045, 0.04, 0.045))
N("MazeStand", "Node3D", position=(-1.3, 0, 3.6), rotation_degrees=(0, 180, 0))
for i, (x, z) in enumerate([(-0.19, -0.18), (0.19, -0.18), (-0.19, 0.18), (0.19, 0.18)]):
    mesh(f"Leg{i}", "MazeStand", "ms_leg", (x, 0.15, z))
mesh("Body", "MazeStand", "ms_body", (0, 0.55, 0))
mesh("Top", "MazeStand", "ms_top", (0, 0.82, 0))
body("Collider", "MazeStand", "ms_shape", (0, 0.43, 0))
N("Drawer", "Node3D", "MazeStand", position=(0, 0.6, 0.04), script=E("mover"), flag=sn("maze_solved"),
  move_by=(0, 0, 0.24), duration=0.8, delay=1.0, sfx=sn("slide"))
mesh("Box", "MazeStand/Drawer", "ms_drawer")
mesh("Pull", "MazeStand/Drawer", "knob", (0, 0, 0.19), scale=(0.5, 0.5, 0.5))
N("SprinklerRose", "Node3D", "MazeStand/Drawer", position=(0, 0.05, 0.08), rotation_degrees=(90, 0, 0),
  script=E("pickup"), requires_flag=sn("maze_solved"), item=E("it_rose"), pick_radius=0.06)
N("MarbleMaze", "Node3D", "MazeStand", position=(0, 0.86, 0), script=E("inspectable"),
  view_offset=(0, 0.46, 0.24), focus_offset=(0, 0, 0.02), prompt=q("Inspect the marble maze"),
  clue_title=q("The marble maze"),
  clue_text=q("A glass marble in a little walled maze. Knobs on each side tilt the board, and the marble rolls "
              "until a wall stops it. There's a hole in the far corner, and something rattles in the drawer below."))
mesh("Rim", "MazeStand/MarbleMaze", "ms_rim", (0, -0.015, 0))
N("Maze", "Node3D", "MazeStand/MarbleMaze", position=(0, 0.004, 0), script=E("tilt_maze"),
  layout=Raw("PackedStringArray(%s)" % ", ".join('"%s"' % r for r in MAZE)), cell=0.045,
  solved_flag=sn("maze_solved"), wall_material=E("mat_wood_polished"), floor_material=E("mat_paper"))
for nm, d, pos in [("KnobN", "N", (0, 0.0, -0.225)), ("KnobS", "S", (0, 0.0, 0.225)),
                   ("KnobE", "E", (0.225, 0.0, 0)), ("KnobW", "W", (-0.225, 0.0, 0)),
                   ("KnobR", "R", (0.19, 0.0, 0.225))]:
    N(nm, "Node3D", "MazeStand/MarbleMaze", position=pos, script=E("tilt_knob"), dir=q(d), maze_path=Raw('NodePath("../Maze")'))
    mesh("Cap", f"MazeStand/MarbleMaze/{nm}", "reset_cap" if d == "R" else "knob_cap", (0, 0.011, 0))
    body("Hitbox", f"MazeStand/MarbleMaze/{nm}", "knob_shape", (0, 0.011, 0), layer=2)
body("Shell", "MazeStand/MarbleMaze", "maze_shell", (0, -0.01, 0), layer=3)

# ---------------------------------------------------------------- west of the fountain: the marigold bed
# A raised bed of marigolds with a standpipe. Fit the sprinkler rose and send water out of pipe I
# in the pump house, and the sprinkler rinses the mud off the marigold's label.
bevel("mb_wall", E("mat_brick"), (1.1, 0.34, 0.6), 0.01)
boxmesh("mb_soil", E("mat_soil"), (1.0, 0.02, 0.5))
boxshape("mb_shape", (1.1, 0.34, 0.6))
cyl("standpipe", E("mat_copper"), 0.02, 0.5, 12)
cyl("stand_cap", E("mat_brass_dark"), 0.026, 0.02, 12)
boxshape("standpipe_shape", (0.12, 0.14, 0.12))
cyl("dribble", E("mat_water"), 0.006, 0.42, 8, 0.01)
cyl("spray_jet", E("mat_water"), 0.007, 0.5, 8, 0.022)
bevel("mud", E("mat_soil"), (0.15, 0.095, 0.012), 0.003)
N("MarigoldBed", "Node3D", position=(-1.3, 0, 1.4))
mesh("Wall", "MarigoldBed", "mb_wall", (0, 0.17, 0))
mesh("Soil", "MarigoldBed", "mb_soil", (0, 0.33, 0))
body("Body", "MarigoldBed", "mb_shape", (0, 0.17, 0))
rnd = random.Random(7)
for i in range(9):
    x, z = -0.4 + 0.1 * i, rnd.uniform(-0.15, 0.15)
    if x > 0.28:
        continue
    mesh(f"Leaves{i}", "MarigoldBed", "foliage", (round(x, 3), 0.39, round(z, 3)))
    for k in range(3):
        mesh(f"Bloom{i}_{k}", "MarigoldBed", "marigold",
             (round(x - 0.03 + 0.03 * k, 3), 0.45 + 0.01 * (k % 2), round(z + 0.02 * (k - 1), 3)))
mesh("Standpipe", "MarigoldBed", "standpipe", (0.42, 0.55, 0))
mesh("Cap", "MarigoldBed", "stand_cap", (0.42, 0.8, 0))
N("Socket", "Node3D", "MarigoldBed", position=(0.42, 0.82, 0), script=E("socket"), require_inspect=False,
  accepts=sn("sprinkler_rose"), filled_flag=sn("rose_fitted"),
  empty_hint=q("A standpipe with a bare threaded end. Something screws on here"))
N("Anchor", "Node3D", "MarigoldBed/Socket", position=(0, -0.005, 0))
body("Hitbox", "MarigoldBed/Socket", "standpipe_shape", (0, 0.0, 0), layer=2)
# While pipe I runs: a dribble from the bare pipe end (or from the rose) down into the bed.
N("Dribble", "Node3D", "MarigoldBed", position=(0.47, -0.4, 0), script=E("mover"), flag=sn("beds_flowing"),
  move_by=(0, 0.98, 0), duration=0.8, delay=0.2, sfx=sn("water_flow"), follow=True)
mesh("Stream", "MarigoldBed/Dribble", "dribble", cast_shadow=0)
N("Sprinklers", "Node3D", "MarigoldBed", script=E("flag_gate"),
  flags=Raw('Array[StringName]([&"beds_flowing", &"rose_fitted"])'), result_flag=sn("beds_watered"),
  sfx=sn("water_flow"))
N("Spray", "Node3D", "MarigoldBed", position=(0.42, -0.6, 0), script=E("mover"), flag=sn("beds_watered"),
  move_by=(0, 1.5, 0), duration=1.2, delay=0.3, sfx=sn(""))
for i in range(10):
    yaw = i * 360 / 10
    N(f"Jet{i}", "Node3D", "MarigoldBed/Spray", rotation_degrees=(0, round(yaw, 1), 0))
    mesh("Arc", f"MarigoldBed/Spray/Jet{i}", "spray_jet", (0, 0.1, 0.2), rot=(55, 0, 0), cast_shadow=0)
plant_label("MarigoldLabel", (-0.25, 0.42, 0.24), 0, "Calendula officinalis", "Pot marigold", "nine", "MarigoldBed",
            requires="beds_watered",
            locked="A plant label stuck in the marigold bed, caked in dried mud. It could do with a good watering.")
N("Mud", "Node3D", "MarigoldBed", position=(-0.25, 0.482, 0.276), rotation_degrees=(-15, 0, 0), script=E("mover"),
  flag=sn("beds_watered"), move_by=(0, -0.35, -0.1), duration=1.5, delay=1.8, sfx=sn(""))
mesh("Cake", "MarigoldBed/Mud", "mud")

# ---------------------------------------------------------------- dressing
N("Decor", "Node3D")
N("PalmE", None, "Decor", inst="decor_palm", position=(1.8, 0, 0.0), rotation_degrees=(0, 140, 0))
N("PotE", None, "Decor", inst="decor_terracotta_pot", position=(1.8, 0, -0.55), scale=(0.6, 0.6, 0.6))
N("ShrubSE", None, "Decor", inst="decor_shrub", position=(1.65, 0, 3.55), rotation_degrees=(0, 30, 0))
N("ShrubW", None, "Decor", inst="decor_shrub", position=(-1.45, 0, -2.4), rotation_degrees=(0, 90, 0))
N("PlantS", None, "Decor", inst="decor_potted_plant", position=(-0.6, 0, 3.7))
N("Dust", None, "Decor", inst="fx_dust", position=(0, 1.6, 0))

# ---------------------------------------------------------------- hints
N("Hints", "Node")
hints = [
    ("Pond", "The lily pond", "", "pond_drained",
     ["The brass plaque on the pond says it drains only for company.",
      "Two flat stepping stones sink when stood on: one south of the pond, one north of it.",
      "Both of you stand on a stone at the same time.",
      "Playing alone? Each stone catches and stays down once you step on it."]),
    ("Maze", "The marble maze", "", "maze_solved",
     ["The knobs round the marble maze by the door tilt it. The marble rolls until a wall stops it.",
      "Work backwards from the hole: what could stop the marble right on it?",
      "From the start: toward you, right, away, left, toward you, right, toward you, right, away."]),
    ("Sprinklers", "The marigold bed", "", "beds_watered",
     ["The label in the marigold bed is caked in mud. The bed's standpipe needs a sprinkler rose, and water.",
      "The sprinkler rose is in the drawer under the marble maze. Screw it onto the standpipe.",
      "The standpipe is fed by pipe I of the pipework in the pump house. Turn the sections so water leaves by I: "
      "whoever is at the bed will see it dribble."]),
    ("Briars", "The briars on the trellis", "", "briars_cut",
     ["Briars have grown over the trellis on the north side, hiding a plant label.",
      "The calling card by the door says the shears are in the lily pond.",
      "Drain the pond, take the pruning shears from its bed, and use them on the briars."]),
    ("Clock", "The flower clock", "", "flower_clock_open",
     ["The flower clock's rings have lost their paint. Which flower belongs to which ring?",
      "The planting plan over the potting bench paints the clock bed: purple trumpets outside, orange in the middle, "
      "white lilies inside. The almanac says the hours are on the plant labels.",
      "Purple trumpets: the morning glory on the trellis. Orange: the marigold bed. White: the water lily in the pond.",
      "Outer ring V, middle ring IX, inner ring VII."]),
    ("Valve", "The water main", "flower_clock_open", "valve_fitted",
     ["The valve wheel from the flower clock fits something in the pump house.",
      "Hold the valve wheel and use it on the bare stem of the water main, left of the pipework."]),
    ("Pipes", "The fountain", "valve_fitted", "pipes_connected",
     ["Full pressure is on. Where does pipe II go? Watch the fountain's spout while someone turns the pipework.",
      "Pipe II feeds the fountain. Turn the sections so the water runs from MAIN out by II.",
      "From the main: into the corner, up, right along the top row, down the fourth column, then right out of II."]),
    ("Orchid", "The orchid house", "pipes_connected", "orchid_unlocked",
     ["Water in the fountain opened the iron flower. Look inside it.",
      "The orchid key opens the glass door of the orchid house in the north-east corner."]),
]
for nm, title, req, done, tiers in hints:
    p = {"script": E("hint"), "title": q(title)}
    if req:
        p["requires_flag"] = sn(req)
    p["done_flag"] = sn(done)
    p["tiers"] = Raw("PackedStringArray(%s)" % ", ".join('"%s"' % t.replace('"', '\\"') for t in tiers))
    N(nm, "Node", "Hints", **p)

N("Spawns", "Node3D")
N("Spawn1", "Marker3D", "Spawns", position=(-2.9, 0, 3.3), rotation_degrees=(0, 0, 0))
N("Spawn2", "Marker3D", "Spawns", position=(-1.9, 0, 3.1), rotation_degrees=(0, 20, 0))

# ---------------------------------------------------------------- write
ext = "".join(f'[ext_resource type="{t}" path="{p}" id="{i}"]\n' for t, p, i in EXT)
with open(OUT, "w") as f:
    f.write("[gd_scene format=3]\n\n" + ext + "\n" + "\n".join(SUBS) + "\n" + "\n".join(NODES))
print("wrote", OUT, len(NODES), "nodes")
