#!/usr/bin/env python3
"""Writes scenes/levels/music_room.tscn (one-off generator; the .tscn is the source of truth)."""
import math
import sys

OUT = sys.argv[1]

EXT = [
    ("Script", "res://scripts/levels/level.gd", "level"),
    ("Script", "res://scripts/interaction/inspectable.gd", "inspectable"),
    ("Script", "res://scripts/interaction/item_socket.gd", "socket"),
    ("Script", "res://scripts/interaction/flag_mover.gd", "mover"),
    ("Script", "res://scripts/interaction/pickup.gd", "pickup"),
    ("Script", "res://scripts/interaction/drawer.gd", "drawer"),
    ("Script", "res://scripts/interaction/readable.gd", "readable"),
    ("Script", "res://scripts/interaction/hint.gd", "hint"),
    ("Script", "res://scripts/levels/level_exit.gd", "level_exit"),
    ("Script", "res://scripts/puzzles/code_lock.gd", "code_lock"),
    ("Script", "res://scripts/puzzles/music_box.gd", "music_box"),
    ("Script", "res://scripts/puzzles/note_keys.gd", "note_keys"),
    ("Script", "res://scripts/puzzles/harp_strings.gd", "harp_strings"),
    ("Script", "res://scripts/puzzles/gramophone.gd", "gramophone"),
    ("Script", "res://scripts/puzzles/duet.gd", "duet"),
    ("Resource", "res://items/gramophone_needle.tres", "it_needle"),
    ("Resource", "res://items/fallboard_key.tres", "it_fallkey"),
    ("Texture2D", "res://assets/textures/generated/bird_silhouettes.png", "tex_birds"),
    ("Texture2D", "res://assets/textures/generated/bird_print.png", "tex_print"),
    ("Script", "res://scripts/art/bevel_box_mesh.gd", "bevel"),
    ("Script", "res://scripts/art/panel_frame.gd", "panel_frame"),
    ("PackedScene", "res://scenes/props/dial.tscn", "dial"),
    ("PackedScene", "res://scenes/props/lever.tscn", "lever"),
    ("Resource", "res://items/music_cylinder.tres", "it_cylinder"),
    ("Resource", "res://items/winding_key.tres", "it_winding"),
    ("Resource", "res://items/cabinet_key.tres", "it_cabkey"),
    ("Resource", "res://items/pearl_necklace.tres", "it_pearls"),
    ("Resource", "res://items/emerald_brooch.tres", "it_brooch"),
    ("Resource", "res://items/silver_baton.tres", "it_baton"),
    ("Material", "res://materials/ceiling.tres", "mat_ceiling"),
    ("Material", "res://materials/floor_parquet.tres", "mat_floor"),
    ("Material", "res://materials/wall_music.tres", "mat_wall"),
    ("Material", "res://materials/wainscot.tres", "mat_wainscot"),
    ("Material", "res://materials/wood.tres", "mat_wood"),
    ("Material", "res://materials/wood_world.tres", "mat_wood_world"),
    ("Material", "res://materials/wood_polished.tres", "mat_wood_polished"),
    ("Material", "res://materials/brass.tres", "mat_brass"),
    ("Material", "res://materials/brass_dark.tres", "mat_brass_dark"),
    ("Material", "res://materials/iron.tres", "mat_iron"),
    ("Material", "res://materials/stone.tres", "mat_stone"),
    ("Material", "res://materials/void.tres", "mat_void"),
    ("Material", "res://materials/paper.tres", "mat_paper"),
    ("Material", "res://materials/velvet.tres", "mat_velvet"),
    ("Material", "res://materials/leather.tres", "mat_leather"),
    ("FontFile", "res://assets/fonts/NothingYouCouldDo-Regular.ttf", "font_hand"),
    ("FontFile", "res://assets/fonts/LibreBaskerville-Regular.ttf", "font_serif"),
    ("PackedScene", "res://scenes/decor/piano.tscn", "decor_piano"),
    ("PackedScene", "res://scenes/decor/gramophone.tscn", "decor_gramophone"),
    ("PackedScene", "res://scenes/decor/harp.tscn", "decor_harp"),
    ("PackedScene", "res://scenes/decor/side_table.tscn", "decor_side_table"),
    ("PackedScene", "res://scenes/decor/portrait.tscn", "decor_portrait"),
    ("PackedScene", "res://scenes/decor/chandelier.tscn", "decor_chandelier"),
    ("PackedScene", "res://scenes/decor/rug.tscn", "decor_rug"),
    ("PackedScene", "res://scenes/decor/armchair.tscn", "decor_armchair"),
    ("PackedScene", "res://scenes/decor/fireplace.tscn", "decor_fireplace"),
    ("PackedScene", "res://scenes/decor/candlestick.tscn", "decor_candlestick"),
    ("PackedScene", "res://scenes/decor/old_books.tscn", "decor_old_books"),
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
W, D, H = 8.0, 7.0, 3.2   # interior: x -4..4, z -3.5..3.5
ROOT = "MusicRoom"
N(ROOT, "Node3D", None, script=E("level"), title=q("The Music Room"))

sub("env", "Environment", background_mode=1, background_color=(0.02, 0.03, 0.07, 1), ambient_light_source=2,
    ambient_light_color=(0.45, 0.38, 0.36, 1), ambient_light_energy=0.35, tonemap_mode=4, tonemap_exposure=1.1,
    ssao_enabled=True, ssao_radius=0.8, ssao_intensity=2.5, ssil_enabled=True, ssil_radius=3.0, ssil_intensity=1.2,
    glow_enabled=True, glow_intensity=0.7, glow_bloom=0.05, volumetric_fog_enabled=True,
    volumetric_fog_density=0.012, volumetric_fog_albedo=(0.9, 0.85, 0.75, 1), adjustment_enabled=True,
    adjustment_saturation=1.05)
N("WorldEnvironment", "WorldEnvironment", environment=S("env"))

N("Room", "CSGCombiner3D", use_collision=True)
csg("Floor", (0, -0.1, -0.8), (8.4, 0.2, 8.8), "mat_floor")
csg("Ceiling", (0, H + 0.1, -0.8), (8.4, 0.2, 8.8), "mat_ceiling")
csg("WallN", (0, H / 2, -3.6), (8.4, H, 0.2), "mat_wall")
csg("ConservatoryDoorway", (2.9, 1.15, -3.6), (1.0, 2.3, 0.4), "mat_wood", "2")
csg("WallS", (0, H / 2, 3.6), (8.4, H, 0.2), "mat_wall")
csg("WallW", (-4.1, H / 2, 0), (0.2, H, 7.0), "mat_wall")
csg("PortraitNiche", (-4.02, 1.45, 1.9), (0.2, 0.36, 0.3), "mat_wood", "2")
csg("WallE", (4.1, H / 2, 0), (0.2, H, 7.0), "mat_wall")
# Wainscot, dado rail, cornice.
for nm, pos, size in [("WainscotN1", (-0.8, 0.5, -3.475), (6.4, 1, 0.05)), ("WainscotN2", (3.7, 0.5, -3.475), (0.6, 1, 0.05)),
                      ("WainscotS", (0, 0.5, 3.475), (8.0, 1, 0.05)), ("WainscotW", (-3.975, 0.5, 0), (0.05, 1, 7.0)),
                      ("WainscotE", (3.975, 0.5, 0), (0.05, 1, 7.0))]:
    csg(nm, pos, size, "mat_wainscot")
for nm, pos, size in [("RailN1", (-0.8, 1.0, -3.44), (6.4, 0.05, 0.06)), ("RailN2", (3.7, 1.0, -3.44), (0.6, 0.05, 0.06)),
                      ("RailS", (0, 1.0, 3.44), (8.0, 0.05, 0.06)), ("RailW", (-3.94, 1.0, 0), (0.06, 0.05, 7.0)),
                      ("RailE", (3.94, 1.0, 0), (0.06, 0.05, 7.0)),
                      ("CorniceN", (0, H - 0.07, -3.45), (8.0, 0.14, 0.1)), ("CorniceS", (0, H - 0.07, 3.45), (8.0, 0.14, 0.1)),
                      ("CorniceW", (-3.95, H - 0.07, 0), (0.1, 0.14, 7.0)), ("CorniceE", (3.95, H - 0.07, 0), (0.1, 0.14, 7.0))]:
    csg(nm, pos, size, "mat_wood")

# Conservatory vestibule beyond the north doors (end of the current content).
csg("VestFloor", (2.9, -0.1, -4.6), (1.8, 0.2, 2.0), "mat_stone")
csg("VestCeiling", (2.9, 2.6, -4.6), (1.8, 0.2, 2.0), "mat_stone")
csg("VestW", (1.9, 1.25, -4.6), (0.2, 2.5, 2.0), "mat_stone")
csg("VestE", (3.9, 1.25, -4.6), (0.2, 2.5, 2.0), "mat_stone")
csg("VestN", (2.9, 1.25, -5.6), (1.8, 2.5, 0.2), "mat_stone")
csg("VestWindow", (2.9, 1.4, -5.6), (1.0, 1.4, 0.4), "mat_stone", "2")

# ---------------------------------------------------------------- lights
N("CeilingLight", "OmniLight3D", position=(0, 2.4, 0), light_color=(1, 0.85, 0.65, 1), light_energy=1.0,
  shadow_enabled=True, omni_range=7.0)
N("OrganLight", "OmniLight3D", position=(-0.6, 2.2, -2.5), light_color=(1, 0.8, 0.55, 1), light_energy=0.9,
  shadow_enabled=True, omni_range=3.5)
N("WestLight", "OmniLight3D", position=(-3.0, 1.9, 0.0), light_color=(1, 0.78, 0.5, 1), light_energy=0.9,
  shadow_enabled=True, omni_range=3.2)
N("EastLight", "OmniLight3D", position=(2.8, 1.9, 0.4), light_color=(1, 0.78, 0.5, 1), light_energy=0.9,
  shadow_enabled=True, omni_range=3.4)
N("FireLight", "OmniLight3D", position=(-2.0, 0.5, 3.0), light_color=(1, 0.55, 0.25, 1), light_energy=1.2,
  omni_range=3.0)
N("VestLight", "OmniLight3D", position=(2.9, 2.0, -4.6), light_color=(0.6, 0.85, 0.75, 1), light_energy=0.7,
  omni_range=2.2)
N("Moonlight", "DirectionalLight3D", rotation_degrees=(-40, 160, 0), light_color=(0.5, 0.6, 1, 1), light_energy=0.25)
N("ReflectionProbe", "ReflectionProbe", position=(0, 1.6, 0), size=(7.9, 3.1, 6.9), box_projection=True,
  interior=True, enable_shadows=True, cull_mask=1023)

# ---------------------------------------------------------------- entry: the trapdoor from the vault
bevel("trapdoor", E("mat_wood"), (0.7, 0.04, 0.6))
boxmesh("trap_band", E("mat_iron"), (0.04, 0.045, 0.6))
sub("ring", "TorusMesh", material=E("mat_iron"), inner_radius=0.025, outer_radius=0.035, rings=24, ring_segments=8)
N("Trapdoor", "Node3D", position=(2.7, 0, 2.75))
mesh("Lid", "Trapdoor", "trapdoor", (0, 0.02, 0))
mesh("BandL", "Trapdoor", "trap_band", (-0.22, 0.022, 0))
mesh("BandR", "Trapdoor", "trap_band", (0.22, 0.022, 0))
mesh("Ring", "Trapdoor", "ring", (0, 0.045, 0.18))

bevel("card_mesh", E("mat_paper"), (0.09, 0.002, 0.055), 0.00024)
boxshape("card_shape", (0.2, 0.16, 0.18))
N("CallingCard", "Node3D", position=(3.5, 0.73, 3.05), script=E("readable"), title=q("Calling card"),
  text=q("Up the ladder at last? I was starting to worry.\n\nThe old man's organ won't play alone: it wants a "
         "partner at the piano, and quick about it. My hands were full of his silver.\n\n— R."))
mesh("Card", "CallingCard", "card_mesh", rot=(0, 20, 0))
body("Hitbox", "CallingCard", "card_shape", (0, 0.07, 0), layer=2)

# ---------------------------------------------------------------- north: the organ
ORG_X = -0.6
bevel("organ_case", E("mat_wood_polished"), (2.5, 0.85, 0.62), 0.02)
bevel("organ_desk", E("mat_wood_polished"), (2.6, 0.06, 0.8), 0.015)
bevel("organ_back", E("mat_wood"), (2.4, 2.0, 0.08), 0.02)
bevel("organ_cap", E("mat_wood_polished"), (2.6, 0.12, 0.3), 0.02)
bevel("key_bed", E("mat_wood"), (0.56, 0.05, 0.22), 0.008)
bevel("key_cheek", E("mat_wood_polished"), (0.05, 0.12, 0.24), 0.008)
bevel("stop_rail", E("mat_wood"), (0.6, 0.12, 0.04), 0.008)
bevel("drawer_front_s", E("mat_wood"), (0.34, 0.1, 0.02), 0.003)
bevel("drawer_pull_s", E("mat_brass"), (0.07, 0.012, 0.016), 0.002)
boxmesh("drawer_tray_s", E("mat_velvet"), (0.32, 0.015, 0.26))
boxshape("drawer_shape_s", (0.34, 0.1, 0.04))
boxshape("organ_shape", (2.5, 1.0, 0.62))
boxshape("organ_back_shape", (2.4, 2.0, 0.1))
boxshape("keys_shell", (0.6, 0.12, 0.26))
N("Organ", "Node3D", position=(ORG_X, 0, -3.15))
mesh("Case", "Organ", "organ_case", (0, 0.425, 0))
mesh("Desk", "Organ", "organ_desk", (0, 0.88, 0.05))
mesh("Back", "Organ", "organ_back", (0, 1.9, -0.25))
mesh("Cap", "Organ", "organ_cap", (0, 2.92, -0.2))
N("BackFrame", "Node3D", "Organ", position=(0, 1.9, -0.2), script=E("panel_frame"), size=(2.4, 2.0), width=0.08,
  depth=0.03, material=E("mat_wood_polished"))
# Pipes: a symmetric rank, tallest in the middle.
pipe_xs = [i * 0.15 for i in range(-7, 8)]
for i, x in enumerate(pipe_xs):
    h = 1.75 - abs(x) * 0.75 + (0.08 if i % 2 else 0)
    r = 0.045 - abs(x) * 0.012
    pid = f"pipe_{i}"
    cyl(pid, E("mat_brass"), round(r, 4), round(h, 3), 20)
    mesh(f"Pipe{i}", "Organ", pid, (round(x, 3), round(0.95 + h / 2, 3), -0.15))
    mid = f"mouth_{i}"
    boxmesh(mid, E("mat_void"), (round(r * 1.1, 4), 0.04, 0.01))
    mesh(f"Mouth{i}", "Organ", mid, (round(x, 3), 1.12, round(-0.15 + r - 0.002, 4)))
body("Body", "Organ", "organ_shape", (0, 0.5, 0))
body("BackBody", "Organ", "organ_back_shape", (0, 1.9, -0.25))
# Candles on the organ desk.
N("CandleL", "Node3D", "Organ", inst="decor_candlestick", position=(-1.05, 0.91, 0.25))
N("CandleR", "Node3D", "Organ", inst="decor_candlestick", position=(1.05, 0.91, 0.25))

# The manual: six jewel keys, played only while the bellows are pumped.
TUNE = [4, 2, 3, 1, 2, 0]
N("OrganKeys", "Node3D", position=(ORG_X, 0.92, -2.86), script=E("inspectable"), view_offset=(0, 0.42, 0.42),
  focus_offset=(0, 0.0, 0.08), prompt=q("Sit at the organ"), clue_title=q("The organ"),
  clue_text=q("Six keys, each enamelled the colour of a gem: ruby, amber, emerald, sapphire, amethyst, pearl. "
              "A brass plate reads: \"A duet. The organ leads; the piano answers.\""))
mesh("Bed", "OrganKeys", "key_bed", (0, -0.025, 0.08))
mesh("CheekL", "OrganKeys", "key_cheek", (-0.3, 0.02, 0.08))
mesh("CheekR", "OrganKeys", "key_cheek", (0.3, 0.02, 0.08))
mesh("StopRail", "OrganKeys", "stop_rail", (0, 0.07, -0.04))
label("Plate", "OrganKeys", "THE ORGAN LEADS, THE PIANO ANSWERS", (0, 0.08, -0.018), 0.00024, fs=48)
N("Keys", "Node3D", "OrganKeys", position=(0, 0, 0.0), script=E("note_keys"))
body("Shell", "OrganKeys", "keys_shell", (0, 0.02, 0.08), layer=3)

# Music drawer in the organ console (valuable: emerald brooch).
N("OrganDrawer", "Node3D", position=(ORG_X + 0.75, 0.7, -2.82), script=E("drawer"), require_inspect=False,
  travel=0.25, open_flag=sn("organ_drawer_open"))
N("Moving", "Node3D", "OrganDrawer")
mesh("Front", "OrganDrawer/Moving", "drawer_front_s", (0, 0, 0.01))
mesh("Pull", "OrganDrawer/Moving", "drawer_pull_s", (0, 0, 0.026))
mesh("Tray", "OrganDrawer/Moving", "drawer_tray_s", (0, -0.04, -0.13))
N("EmeraldBrooch", "Node3D", "OrganDrawer/Moving", position=(0.06, -0.025, -0.12), rotation_degrees=(-90, 0, 0),
  script=E("pickup"), item=E("it_brooch"), pick_radius=0.04)
body("Hitbox", "OrganDrawer/Moving", "drawer_shape_s", (0, 0, 0.01), layer=2)

# Conservatory doors: open when the organ and the piano play the tune together.
bevel("cdoor_frame", E("mat_wood_polished"), (0.48, 2.28, 0.05), 0.01)
boxshape("cdoor_shape", (0.48, 2.28, 0.06))
for side, sx, rot in [("L", -1, 100), ("R", 1, -100)]:
    hinge = (round(2.9 + sx * 0.49, 3), 0, -3.52)
    n = f"ConservatoryDoor{side}"
    N(n, "Node3D", position=hinge, script=E("mover"), flag=sn("organ_solved"), rotate_by_degrees=(0, rot, 0),
      duration=2.0, delay=0.6, sfx=sn("door"))
    off = -sx * 0.245
    mesh("Frame", n, "cdoor_frame", (round(off, 3), 1.14, 0))
    N(f"Moulding", "Node3D", n, position=(round(off, 3), 1.14, 0.03), script=E("panel_frame"), size=(0.36, 2.0),
      width=0.04, depth=0.015, material=E("mat_wood_polished"))
    mesh("Knob", n, "knob", (round(off - sx * 0.19, 3), 1.05, 0.04))
    body("Body", n, "cdoor_shape", (round(off, 3), 1.14, 0))
sub("knob", "SphereMesh", material=E("mat_brass"), radius=0.025, height=0.04)
bevel("door_jamb", E("mat_wood_polished"), (0.1, 2.4, 0.06), 0.01)
bevel("door_head", E("mat_wood_polished"), (1.2, 0.12, 0.07), 0.012)
mesh("JambL", ".", "door_jamb", (2.36, 1.2, -3.47))
mesh("JambR", ".", "door_jamb", (3.44, 1.2, -3.47))
mesh("DoorHead", ".", "door_head", (2.9, 2.36, -3.46))

# Beyond the doors: the rival's card, then on into the greenhouse.
sub("vest_glass", "StandardMaterial3D", albedo_color=(0.3, 0.5, 0.55, 0.25), transparency=1, roughness=0.05)
bevel("vest_pane", S("vest_glass"), (1.0, 1.4, 0.02), 0.002)
mesh("VestGlass", ".", "vest_pane", (2.9, 1.4, -5.52))
cyl("pedestal", E("mat_stone"), 0.14, 1.0, 24)
cyl("plinth", E("mat_stone"), 0.22, 0.08, 24)
N("FinalCard", "Node3D", position=(2.9, 1.0, -4.7), script=E("readable"), title=q("Calling card"),
  read_flag=sn("music_card_read"),
  text=q("Lovely playing. Pity about the audience.\n\nThe Engine's plans lead through the greenhouse. The old man's "
         "lily pond keeps a secret, but it only gives it up to company. Do keep up.\n\n— R."))
mesh("Pedestal", "FinalCard", "pedestal", (0, -0.5, 0))
mesh("Plinth", "FinalCard", "plinth", (0, -0.96, 0))
mesh("Card", "FinalCard", "card_mesh", (0, 0.002, 0), rot=(0, -15, 0))
body("Hitbox", "FinalCard", "card_shape", (0, 0.07, 0), layer=2)
sub("pedestal_shape", "CylinderShape3D", radius=0.2, height=1.0)
body("Body", "FinalCard", "pedestal_shape", (0, -0.5, 0))
boxshape("greenhouse_exit", (1.6, 2.0, 1.4))
N("GreenhouseExit", "Area3D", position=(2.9, 1.0, -4.75), script=E("level_exit"),
  next_level=q("res://scenes/levels/greenhouse.tscn"), requires_flag=sn("music_card_read"))
N("Shape", "CollisionShape3D", "GreenhouseExit", shape=S("greenhouse_exit"))

# ---------------------------------------------------------------- west: music box, programme, portrait
N("SideTable", None, ".", inst="decor_side_table", position=(-3.35, 0, 0.3), scale=(1.29, 1.29, 1.29))
bevel("mb_base", E("mat_wood_polished"), (0.28, 0.1, 0.18), 0.008)
bevel("mb_lid", E("mat_wood_polished"), (0.28, 0.018, 0.18), 0.004)
boxmesh("mb_lining", E("mat_velvet"), (0.25, 0.004, 0.15))
boxmesh("mb_well", E("mat_void"), (0.24, 0.004, 0.14))
bevel("mb_comb", E("mat_brass"), (0.15, 0.012, 0.03), 0.002)
bevel("mb_bed", E("mat_brass_dark"), (0.14, 0.01, 0.05), 0.002)
bevel("mb_jewel_band", E("mat_brass_dark"), (0.22, 0.03, 0.006), 0.002)
cyl("mb_shaft", E("mat_brass_dark"), 0.008, 0.02, 12)
bevel("mb_drawer", E("mat_wood"), (0.2, 0.03, 0.012), 0.002)
boxmesh("mb_drawer_tray", E("mat_velvet"), (0.18, 0.006, 0.13))
boxshape("mb_shell", (0.3, 0.12, 0.2))
boxshape("mb_bed_shape", (0.15, 0.05, 0.07))
boxshape("mb_crank_shape", (0.05, 0.06, 0.06))
N("MusicBox", "Node3D", position=(-3.3, 0.725, 0.3), rotation_degrees=(0, 90, 0), script=E("inspectable"),
  view_offset=(0.05, 0.32, 0.42), focus_offset=(0.05, 0.05, 0), prompt=q("Inspect music box"),
  clue_title=q("The music box"),
  clue_text=q("An inlaid music box with a row of six jewels across its front. Its pinned cylinder is gone, "
              "and so is the key that winds it."))
mesh("Base", "MusicBox", "mb_base", (0, 0.05, 0))
mesh("Well", "MusicBox", "mb_well", (0, 0.099, 0))
N("LidHinge", "Node3D", "MusicBox", position=(0, 0.1, -0.09), rotation_degrees=(-105, 0, 0))
mesh("Lid", "MusicBox/LidHinge", "mb_lid", (0, 0.009, 0.09))
mesh("Lining", "MusicBox/LidHinge", "mb_lining", (0, -0.002, 0.09))
mesh("Comb", "MusicBox", "mb_comb", (0, 0.104, 0.045))
mesh("JewelBand", "MusicBox", "mb_jewel_band", (0, 0.06, 0.092))
N("Jewels", "Node3D", "MusicBox", position=(0, 0.06, 0.097))
N("CylinderBed", "Node3D", "MusicBox", position=(0, 0.13, -0.015), script=E("socket"), accepts=sn("music_cylinder"),
  filled_flag=sn("cylinder_placed"), empty_hint=q("An empty cradle for a pinned cylinder"))
mesh("Bed", "MusicBox/CylinderBed", "mb_bed", (0, -0.03, 0))
N("Anchor", "Node3D", "MusicBox/CylinderBed")
body("Hitbox", "MusicBox/CylinderBed", "mb_bed_shape", layer=2)
mesh("Shaft", "MusicBox", "mb_shaft", (0.15, 0.05, 0), rot=(0, 0, 90))
N("Winder", "Node3D", "MusicBox", position=(0.17, 0.05, 0), script=E("music_box"), requires_flag=sn("crank_fitted"),
  tune=Raw("PackedInt32Array(%s)" % ", ".join(map(str, TUNE))), cylinder_flag=sn("cylinder_placed"),
  heard_flag=sn("tune_heard"))
N("Crank", "Node3D", "MusicBox/Winder")
N("KeyHole", "Node3D", "MusicBox/Winder/Crank", script=E("socket"), accepts=sn("winding_key"),
  filled_flag=sn("crank_fitted"), empty_hint=q("A square keyhole for a winding key"))
N("Anchor", "Node3D", "MusicBox/Winder/Crank/KeyHole", position=(0.02, 0, 0), rotation_degrees=(0, 0, -90))
body("Hitbox", "MusicBox/Winder/Crank/KeyHole", "mb_crank_shape", layer=2)
body("Hitbox", "MusicBox/Winder", "mb_crank_shape", (0.01, 0, 0), layer=2)
# The little drawer under the jewels springs open once the tune has played (valuable: pearls).
N("TuneDrawer", "Node3D", "MusicBox", position=(0, 0.02, 0.086), script=E("mover"), flag=sn("tune_heard"),
  move_by=(0, 0, 0.12), duration=0.6, delay=0.4, sfx=sn("slide"))
mesh("Front", "MusicBox/TuneDrawer", "mb_drawer", (0, 0, 0.006))
mesh("Tray", "MusicBox/TuneDrawer", "mb_drawer_tray", (0, -0.008, -0.065))
N("PearlNecklace", "Node3D", "MusicBox/TuneDrawer", position=(0, -0.003, -0.065), scale=(0.75, 0.75, 0.75),
  script=E("pickup"), require_inspect=True, requires_flag=sn("tune_heard"), item=E("it_pearls"), pick_radius=0.05)
body("Shell", "MusicBox", "mb_shell", (0, 0.06, 0), layer=3)

# Music stand with the soirée programme.
cyl("stand_post", E("mat_brass_dark"), 0.014, 1.0, 12)
cyl("stand_foot", E("mat_brass_dark"), 0.12, 0.03, 20, 0.16)
bevel("stand_desk", E("mat_wood_polished"), (0.5, 0.36, 0.02), 0.004)
bevel("stand_lip", E("mat_wood_polished"), (0.5, 0.025, 0.04), 0.004)
bevel("programme", E("mat_paper"), (0.21, 0.297, 0.002), 0.0003)
boxshape("stand_shape", (0.5, 0.4, 0.12))
N("MusicStand", "Node3D", position=(-3.0, 0, -1.7), rotation_degrees=(0, 70, 0))
mesh("Foot", "MusicStand", "stand_foot", (0, 0.015, 0))
mesh("Post", "MusicStand", "stand_post", (0, 0.5, 0))
N("Desk", "Node3D", "MusicStand", position=(0, 1.15, 0), rotation_degrees=(-20, 0, 0))
mesh("Board", "MusicStand/Desk", "stand_desk", (0, 0, 0))
mesh("Lip", "MusicStand/Desk", "stand_lip", (0, -0.18, 0.02))
N("Programme", "Node3D", "MusicStand/Desk", position=(0, 0.01, 0.012), script=E("readable"),
  title=q("Concert programme"),
  text=q("A SOIRÉE OF BIRDSONG\nNew music by Lord Whitlock\n\nI.   The Lark at Morning — three verses\n"
         "II.  The Owl's Lullaby — one verse\nIII. The Nightingale — four verses\n\n"
         "In the margin, in a cramped hand: \"Every bird keeps its number. The piano bench knows them only by "
         "their shapes.\""))
mesh("Sheet", "MusicStand/Desk/Programme", "programme")
label("Heading", "MusicStand/Desk/Programme", "A Soirée of\nBirdsong", (0, 0.08, 0.002), 0.00035, fs=56,
      color=(0.15, 0.1, 0.07, 1))
body("Hitbox", "MusicStand/Desk/Programme", "stand_shape", layer=2)

# The composer's portrait slides aside on its rail; behind it, the cabinet key.
boxmesh("niche_back", E("mat_velvet"), (0.02, 0.34, 0.28))
bevel("rail", E("mat_brass_dark"), (0.03, 0.03, 1.4), 0.004)
boxshape("portrait_shape", (0.08, 0.95, 0.8))
mesh("NicheBack", ".", "niche_back", (-4.1, 1.45, 1.9))
mesh("PortraitRail", ".", "rail", (-3.97, 1.99, 2.2))
N("PortraitSlide", "Node3D", position=(-3.94, 1.5, 1.9), script=E("drawer"), require_inspect=False,
  axis=(0, 0, 1), travel=0.6, drag_direction=(1, 0), open_flag=sn("portrait_moved"))
N("Moving", "Node3D", "PortraitSlide")
N("Portrait", None, "PortraitSlide/Moving", inst="decor_portrait", position=(0, -0.3, 0), rotation_degrees=(0, 90, 0))
body("Hitbox", "PortraitSlide/Moving", "portrait_shape", (0.02, 0.05, 0), layer=2)
N("CabinetKey", "Node3D", position=(-4.0, 1.42, 1.9), rotation_degrees=(0, 90, 0), scale=(1.6, 1.6, 1.6), script=E("pickup"),
  requires_flag=sn("portrait_moved"), item=E("it_cabkey"), pick_radius=0.05)

# The harp: five coloured strings among the plain ones. It answers only to the phrase Whitlock hums
# on his gramophone record; then the little case at its foot springs open on the fallboard key.
HARP_TUNE = [2, 4, 0, 3]  # keep in step with the "gramophone" sound in tools/gen_placeholder_sfx.py
HARP_COLOURS = [(0.8, 0.15, 0.12, 1), (0.86, 0.86, 0.9, 1), (0.95, 0.75, 0.3, 1), (0.2, 0.35, 0.9, 1),
                (0.2, 0.7, 0.35, 1)]
HARP_NAMES = ["red string", "silver string", "gold string", "blue string", "green string"]
boxshape("harp_shell", (0.5, 1.45, 0.85))
N("Harp", "Node3D", position=(-3.45, 0, -2.8), rotation_degrees=(0, 40, 0), script=E("inspectable"),
  view_offset=(0.95, 0.95, 0.15), focus_offset=(0, 0.85, 0.05), prompt=q("Inspect harp"), clue_title=q("The harp"),
  clue_text=q("A concert harp. Five of its strings are coloured: red, silver, gold, blue and green, longest to "
              "shortest. A little brass case is fixed at its foot, shut tight."))
N("Model", None, "Harp", inst="decor_harp")
# Each string runs from the soundboard (low for the long strings) up to the curve of the neck.
HARP_Z = [-0.16, -0.07, 0.02, 0.11, 0.2]
HARP_BOTTOM = [0.16, 0.28, 0.44, 0.62, 0.8]
HARP_TOP = [1.08, 0.98, 0.9, 0.88, 0.96]
bottoms = [(0.012, HARP_BOTTOM[i], HARP_Z[i]) for i in range(5)]
tops = [(0.012, HARP_TOP[i], HARP_Z[i]) for i in range(5)]
N("Strings", "Node3D", "Harp", script=E("harp_strings"), tune=Raw("PackedInt32Array(%s)" % ", ".join(map(str, HARP_TUNE))),
  solved_flag=sn("harp_solved"), bottoms=Raw("PackedVector3Array(%s)" % ", ".join(fmt(c)[8:-1] for c in bottoms)),
  tops=Raw("PackedVector3Array(%s)" % ", ".join(fmt(c)[8:-1] for c in tops)),
  colors=Raw("PackedColorArray(%s)" % ", ".join(fmt(c)[6:-1] for c in HARP_COLOURS)),
  names=Raw("PackedStringArray(%s)" % ", ".join('"%s"' % n for n in HARP_NAMES)))
body("Shell", "Harp", "harp_shell", (0, 0.72, 0.08), layer=3)
bevel("hcase", E("mat_brass_dark"), (0.14, 0.06, 0.1), 0.004)
bevel("hcase_lid", E("mat_brass"), (0.14, 0.012, 0.1), 0.003)
boxmesh("hcase_lining", E("mat_velvet"), (0.12, 0.004, 0.08))
N("HarpCase", "Node3D", position=(-3.12, 0, -2.5), rotation_degrees=(0, 40, 0))
mesh("Box", "HarpCase", "hcase", (0, 0.03, 0))
mesh("Lining", "HarpCase", "hcase_lining", (0, 0.059, 0))
N("LidHinge", "Node3D", "HarpCase", position=(0, 0.06, -0.05), script=E("mover"), flag=sn("harp_solved"),
  rotate_by_degrees=(-110, 0, 0), duration=0.7, delay=0.2, sfx=sn("latch"))
mesh("Lid", "HarpCase/LidHinge", "hcase_lid", (0, 0.006, 0.05))
N("FallboardKey", "Node3D", "HarpCase", position=(0, 0.065, 0), rotation_degrees=(-90, 0, 0), scale=(1.4, 1.4, 1.4),
  script=E("pickup"), requires_flag=sn("harp_solved"), item=E("it_fallkey"), pick_radius=0.06)

# ---------------------------------------------------------------- east: piano, bird-lock bench, cabinet
N("Piano", None, ".", inst="decor_piano", position=(3.62, 0, -0.6), rotation_degrees=(0, -90, 0))
# Whitlock fitted his piano with six jewel keys to answer the organ. A locked fallboard covers them.
bevel("pk_bed", E("mat_wood_polished"), (0.52, 0.03, 0.2), 0.006)
bevel("pk_cheek", E("mat_wood_polished"), (0.03, 0.07, 0.2), 0.006)
bevel("fallboard", E("mat_wood_polished"), (0.56, 0.018, 0.22), 0.005)
boxshape("pk_shell", (0.58, 0.1, 0.22))
boxshape("fall_keyhole", (0.08, 0.05, 0.05))
cyl("fall_escutcheon", E("mat_brass"), 0.012, 0.004, 16)
N("PianoKeys", "Node3D", position=(3.5, 0.755, -0.6), rotation_degrees=(0, -90, 0), script=E("inspectable"),
  view_offset=(0, 0.42, 0.42), focus_offset=(0, 0.0, 0.08), prompt=q("Sit at the piano"), clue_title=q("The piano"),
  clue_text=q("Six jewel-coloured keys are set into the middle of the keyboard, the same gems as the organ's."))
mesh("Bed", "PianoKeys", "pk_bed", (0, -0.015, 0.09))
mesh("CheekL", "PianoKeys", "pk_cheek", (-0.27, 0.02, 0.09))
mesh("CheekR", "PianoKeys", "pk_cheek", (0.27, 0.02, 0.09))
N("Keys", "Node3D", "PianoKeys", position=(0, 0, 0.0), script=E("note_keys"), sound_prefix=q("piano_"),
  requires_flag=sn("fallboard_open"), silent_hint=q("The fallboard is locked over the keys"))
N("Fallboard", "Node3D", "PianoKeys", position=(0, 0.06, -0.02), script=E("mover"), flag=sn("fallboard_open"),
  rotate_by_degrees=(-95, 0, 0), duration=0.8, delay=0.3, sfx=sn("slide"))
mesh("Lid", "PianoKeys/Fallboard", "fallboard", (0, 0, 0.11))
mesh("Escutcheon", "PianoKeys/Fallboard", "fall_escutcheon", (0, -0.005, 0.222), rot=(90, 0, 0))
N("Keyhole", "Node3D", "PianoKeys/Fallboard", position=(0, -0.005, 0.23), script=E("socket"), require_inspect=False,
  accepts=sn("fallboard_key"), filled_flag=sn("fallboard_open"), empty_hint=q("The fallboard is locked. A small keyhole"))
N("Anchor", "Node3D", "PianoKeys/Fallboard/Keyhole", position=(0, 0, 0.01), rotation_degrees=(90, 0, 0))
body("Hitbox", "PianoKeys/Fallboard/Keyhole", "fall_keyhole", layer=2)
body("Shell", "PianoKeys", "pk_shell", (0, 0.02, 0.09), layer=3)
N("Duet", "Node3D", position=(1.4, 1.2, -2.0), script=E("duet"), leader=Raw('NodePath("../OrganKeys/Keys")'),
  follower=Raw('NodePath("../PianoKeys/Keys")'), tune=Raw("PackedInt32Array(%s)" % ", ".join(map(str, TUNE))),
  solved_flag=sn("organ_solved"))
N("SilverBaton", "Node3D", position=(3.75, 1.168, -0.25), rotation_degrees=(0, 80, 0), script=E("pickup"),
  item=E("it_baton"), pick_radius=0.06)

bevel("bench_long", E("mat_wood_polished"), (0.9, 0.42, 0.03), 0.006)
bevel("bench_end", E("mat_wood_polished"), (0.03, 0.42, 0.3), 0.006)
bevel("bench_base", E("mat_wood_polished"), (0.9, 0.2, 0.36), 0.01)
boxmesh("bench_floor", E("mat_velvet"), (0.84, 0.01, 0.3))
bevel("bench_lid", E("mat_leather"), (0.92, 0.05, 0.38), 0.015)
bevel("bench_panel", E("mat_wood"), (0.44, 0.24, 0.02), 0.004)
boxshape("bench_shape", (0.92, 0.25, 0.38))
boxshape("bench_panel_shape", (0.44, 0.26, 0.04))
N("Bench", "Node3D", position=(2.85, 0, -0.6), rotation_degrees=(0, -90, 0))
mesh("Base", "Bench", "bench_base", (0, 0.1, 0))
mesh("Floor", "Bench", "bench_floor", (0, 0.205, 0))
mesh("Front", "Bench", "bench_long", (0, 0.21, 0.165))
mesh("Back", "Bench", "bench_long", (0, 0.21, -0.165))
mesh("EndL", "Bench", "bench_end", (-0.435, 0.21, 0))
mesh("EndR", "Bench", "bench_end", (0.435, 0.21, 0))
body("Collider", "Bench", "bench_shape", (0, 0.125, 0))
N("LidHinge", "Node3D", "Bench", position=(0, 0.42, -0.19), script=E("mover"), flag=sn("bench_open"),
  rotate_by_degrees=(-100, 0, 0), duration=1.0, delay=0.5)
mesh("Lid", "Bench/LidHinge", "bench_lid", (0, 0.025, 0.19))
N("MusicCylinder", "Node3D", "Bench", position=(0.1, 0.237, 0), rotation_degrees=(0, 20, 0), script=E("pickup"),
  requires_flag=sn("bench_open"), item=E("it_cylinder"), pick_radius=0.07)
N("BenchLock", "Node3D", "Bench", position=(0, 0.21, 0.19), script=E("inspectable"), view_offset=(0, 0.12, 0.5),
  focus_offset=(0, 0, 0), prompt=q("Inspect bench lock"), clue_title=q("The piano bench"),
  clue_text=q("The bench is locked by three number dials, each under a bird carved in silhouette. No names."))
mesh("Panel", "Bench/BenchLock", "bench_panel", (0, 0, 0.01))
# Silhouettes left to right: lark, owl, nightingale (tools/gen_music_textures.py BENCH); the programme
# gives their verses, the bird print on the south wall gives their shapes.
for i in range(3):
    x = (i - 1) * 0.13
    sub(f"bird_mat_{i}", "StandardMaterial3D", transparency=1, albedo_texture=E("tex_birds"),
        uv1_scale=(1.0 / 3.0, 1, 1), uv1_offset=(round(i / 3.0, 5), 0, 0), roughness=0.8)
    sub(f"bird_quad_{i}", "QuadMesh", material=S(f"bird_mat_{i}"), size=Raw("Vector2(0.09, 0.05)"))
    N(f"Dial{i + 1}", None, "Bench/BenchLock", inst="dial", position=(x, -0.025, 0.022))
    mesh(f"Bird{i + 1}", "Bench/BenchLock", f"bird_quad_{i}", (x, 0.072, 0.0215))
N("Lock", "Node", "Bench/BenchLock", script=E("code_lock"), code=Raw("PackedInt32Array(3, 1, 4)"),
  solved_flag=sn("bench_open"))
body("Shell", "Bench/BenchLock", "bench_panel_shape", (0, 0, 0.01), layer=3)

# Sheet-music cabinet: locked drawer (cabinet key) holding the winding key.
bevel("cab_body", E("mat_wood_polished"), (0.8, 0.95, 0.42), 0.015)
bevel("cab_top", E("mat_wood_polished"), (0.86, 0.04, 0.46), 0.01)
bevel("cab_drawer", E("mat_wood"), (0.7, 0.16, 0.02), 0.004)
bevel("cab_pull", E("mat_brass"), (0.1, 0.014, 0.018), 0.002)
boxmesh("cab_tray", E("mat_wainscot"), (0.66, 0.02, 0.36))
bevel("cab_door", E("mat_wood"), (0.33, 0.62, 0.02), 0.004)
cyl("escutcheon", E("mat_brass"), 0.014, 0.004, 16)
boxshape("cab_shape", (0.86, 1.0, 0.42))
boxshape("cab_drawer_shape", (0.7, 0.16, 0.04))
boxshape("keyhole_shape", (0.06, 0.06, 0.05))
N("Cabinet", "Node3D", position=(3.72, 0, 1.6), rotation_degrees=(0, -90, 0))
mesh("Carcass", "Cabinet", "cab_body", (0, 0.475, 0))
mesh("Top", "Cabinet", "cab_top", (0, 0.97, 0))
mesh("DoorL", "Cabinet", "cab_door", (-0.18, 0.36, 0.215))
mesh("DoorR", "Cabinet", "cab_door", (0.18, 0.36, 0.215))
body("Body", "Cabinet", "cab_shape", (0, 0.5, 0))
N("Drawer", "Node3D", "Cabinet", position=(0, 0.82, 0.21), script=E("drawer"), require_inspect=False,
  requires_flag=sn("cabinet_unlocked"), travel=0.3, open_flag=sn("cabinet_open"))
N("Moving", "Node3D", "Cabinet/Drawer")
mesh("Front", "Cabinet/Drawer/Moving", "cab_drawer", (0, 0, 0.01))
mesh("Pull", "Cabinet/Drawer/Moving", "cab_pull", (0, -0.03, 0.028))
mesh("Escutcheon", "Cabinet/Drawer/Moving", "escutcheon", (0, 0.035, 0.022), rot=(90, 0, 0))
mesh("Tray", "Cabinet/Drawer/Moving", "cab_tray", (0, -0.06, -0.19))
N("WindingKey", "Node3D", "Cabinet/Drawer/Moving", position=(-0.1, -0.045, -0.15), rotation_degrees=(-90, 0, 30),
  script=E("pickup"), item=E("it_winding"), pick_radius=0.05)
body("Hitbox", "Cabinet/Drawer/Moving", "cab_drawer_shape", (0, 0, 0.01), layer=2)
N("Keyhole", "Node3D", "Cabinet/Drawer/Moving", position=(0, 0.035, 0.03), script=E("socket"),
  require_inspect=False, accepts=sn("cabinet_key"), filled_flag=sn("cabinet_unlocked"),
  empty_hint=q("The drawer is locked. A small keyhole"))
N("Anchor", "Node3D", "Cabinet/Drawer/Moving/Keyhole", position=(0, 0, 0.02), rotation_degrees=(0, 90, 0))
body("Hitbox", "Cabinet/Drawer/Moving/Keyhole", "keyhole_shape", layer=2)
# The gramophone has a record on it but no needle; the tin of needles is on the mantelpiece.
cyl("record", E("mat_void"), 0.12, 0.004, 32)
cyl("record_label", E("mat_velvet"), 0.04, 0.005, 24)
boxshape("needle_shape", (0.09, 0.08, 0.09))
boxshape("crank_shape", (0.08, 0.09, 0.08))
boxshape("gram_shell", (0.4, 0.6, 0.4))
N("Gramophone", "Node3D", position=(3.72, 0.99, 1.55), rotation_degrees=(0, -120, 0), script=E("inspectable"),
  view_offset=(0.0, 0.42, 0.55), focus_offset=(-0.05, 0.18, 0), prompt=q("Inspect gramophone"),
  clue_title=q("The gramophone"), clue_text=q("A record waits on the turntable, labelled in Whitlock's hand: "
                                              "\"For whoever gets this far.\" The tone arm has no needle."))
N("Model", None, "Gramophone", inst="decor_gramophone")
N("Turntable", "Node3D", "Gramophone", position=(0, 0.184, 0))
mesh("Record", "Gramophone/Turntable", "record")
mesh("Label", "Gramophone/Turntable", "record_label", (0, 0.001, 0))
N("NeedleSocket", "Node3D", "Gramophone", position=(-0.09, 0.2, 0.08), script=E("socket"), accepts=sn("gramophone_needle"),
  filled_flag=sn("needle_fitted"), empty_hint=q("The tone arm has no needle"))
N("Anchor", "Node3D", "Gramophone/NeedleSocket", position=(0, 0.02, 0))
body("Hitbox", "Gramophone/NeedleSocket", "needle_shape", layer=2)
N("Crank", "Node3D", "Gramophone", position=(-0.21, 0.07, -0.02), script=E("gramophone"), requires_flag=sn("needle_fitted"),
  heard_flag=sn("record_heard"), journal_title=q("Whitlock's record"),
  transcript=q("A crackle, then Lord Whitlock's voice, thin and far away: \"If you can hear this, you found my needles, "
               "so you are my apprentice or a thief. Either way: my harp keeps the piano's key, and she opens only for "
               "her own song. Listen.\" Then he hums four notes, and the record runs out."))
body("Hitbox", "Gramophone/Crank", "crank_shape", layer=2)
body("Shell", "Gramophone", "gram_shell", (0, 0.3, 0), layer=3)
N("Needles", "Node3D", position=(-1.15, 1.31, 2.95), rotation_degrees=(0, 25, 0), scale=(1.5, 1.5, 1.5),
  script=E("pickup"), item=E("it_needle"), pick_radius=0.06)

# ---------------------------------------------------------------- south: fireplace and chairs
sub("print_mat", "StandardMaterial3D", albedo_texture=E("tex_print"), roughness=0.85)
sub("print_face", "QuadMesh", material=S("print_mat"), size=Raw("Vector2(0.8, 0.48)"))
bevel("print_frame", E("mat_wood_polished"), (0.9, 0.58, 0.03), 0.01)
boxshape("print_shape", (0.9, 0.58, 0.05))
N("BirdPrint", "Node3D", position=(0.95, 1.65, 3.48), rotation_degrees=(0, 180, 0), script=E("inspectable"),
  view_offset=(0, 0, 0.8), prompt=q("Look at the print"), clue_title=q("Birds of the garden at dusk"),
  clue_text=q("A natural-history print of three birds, each named beneath: the owl, the nightingale, the lark."))
mesh("Frame", "BirdPrint", "print_frame")
mesh("Face", "BirdPrint", "print_face", (0, 0, 0.0155))
body("Shell", "BirdPrint", "print_shape", layer=3)
N("Decor", "Node3D")
N("Fireplace", None, "Decor", inst="decor_fireplace", position=(-1.6, 0, 3.1), rotation_degrees=(0, 180, 0))
N("Armchair", None, "Decor", inst="decor_armchair", position=(-2.7, 0, 2.2), rotation_degrees=(0, 140, 0))
N("Armchair2", None, "Decor", inst="decor_armchair", position=(-0.5, 0, 2.2), rotation_degrees=(0, -140, 0))
N("Rug", None, "Decor", inst="decor_rug", position=(-0.3, 0.002, 0.0))
N("Chandelier", None, "Decor", inst="decor_chandelier", position=(0, 2.25, 0))
N("Books", None, "Decor", inst="decor_old_books", position=(-3.6, 0, 1.25), rotation_degrees=(0, 30, 0))
N("SideTable2", None, "Decor", inst="decor_side_table", position=(3.5, 0, 3.05), scale=(1.29, 1.29, 1.29))
N("Dust", None, "Decor", inst="fx_dust", position=(0, 1.4, 0))

# ---------------------------------------------------------------- hints
N("Hints", "Node")
hints = [
    ("Portrait", "The composer's portrait", "", "cabinet_unlocked",
     ["The cabinet by the piano has a locked drawer. Its key is somewhere in this room.",
      "Paintings in this house rarely hang still. Try the portrait on the west wall.",
      "Slide the portrait along its rail: the key is in the niche behind it. Use it on the cabinet drawer."]),
    ("Bench", "The piano bench", "", "bench_open",
     ["The piano bench is locked by three dials under three carved birds.",
      "The concert programme on the music stand gives each bird a number of verses.",
      "The bench shows only shapes. The bird print on the south wall names each shape.",
      "Lark 3, Owl 1, Nightingale 4: the dials read 3, 1, 4."]),
    ("Gramophone", "The gramophone", "", "record_heard",
     ["The gramophone on the cabinet has a record but no needle.",
      "There's a little tin of needles on the mantelpiece.",
      "Fit the needles to the tone arm (look at the gramophone, holding the tin), then turn the crank and listen."]),
    ("Harp", "The harp", "", "fallboard_open",
     ["The harp has five coloured strings. The gramophone record tells you what to play.",
      "Listen to the four notes Whitlock hums, then pluck them on the coloured strings (longest is lowest).",
      "The notes are: gold, green, red, blue. The key in the case at the harp's foot opens the piano's fallboard."]),
    ("MusicBox", "The music box", "", "tune_heard",
     ["The music box on the west table is missing two things.",
      "The pinned cylinder is in the piano bench; the winding key is in the cabinet drawer.",
      "Fit both (look at the box closely, holding each item), then turn the key."]),
    ("Organ", "The duet", "tune_heard", "organ_solved",
     ["The organ's keys are the colours of the music box jewels, and so are the piano's.",
      "\"The organ leads; the piano answers\": the tune alternates, organ first, then piano, then organ.",
      "Amethyst (organ), emerald (piano), sapphire (organ), amber (piano), emerald (organ), ruby (piano).",
      "Together, each note follows quickly on the last. Playing alone? Take your time: walk between them."]),
]
for nm, title, req, done, tiers in hints:
    p = {"script": E("hint"), "title": q(title)}
    if req:
        p["requires_flag"] = sn(req)
    p["done_flag"] = sn(done)
    p["tiers"] = Raw("PackedStringArray(%s)" % ", ".join('"%s"' % t.replace('"', '\\"') for t in tiers))
    N(nm, "Node", "Hints", **p)

N("Spawns", "Node3D")
N("Spawn1", "Marker3D", "Spawns", position=(1.9, 0, 2.5), rotation_degrees=(0, 40, 0))
N("Spawn2", "Marker3D", "Spawns", position=(2.8, 0, 1.5), rotation_degrees=(0, 60, 0))

# ---------------------------------------------------------------- write
ext = "".join(f'[ext_resource type="{t}" path="{p}" id="{i}"]\n' for t, p, i in EXT)
with open(OUT, "w") as f:
    f.write("[gd_scene format=3]\n\n" + ext + "\n" + "\n".join(SUBS) + "\n" + "\n".join(NODES))
print("wrote", OUT, len(NODES), "nodes")
