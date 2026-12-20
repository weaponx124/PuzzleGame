#!/usr/bin/env python3
"""Writes scenes/levels/study.tscn, the Study with mini-game puzzles:
    python3 tools/gen_study.py

It starts from the dressed shell of scenes/levels/test_room.tscn (walls, desk, fireplace, globe,
exit door), takes out that room's puzzles and adds:

  * the candlestick telephone (R. rings as the room starts; dial P-E-L-L (7355) later for the housekeeper)
  * the lockbox (owl / hourglass / teacup -> follow their cords on the switchboard -> 6 2 9)
  * the clockwork mouse (from the lockbox): set three junction levers by its nest, by Whitlock's
    blueprint of the mouse-ways across the room, so that it runs through the walls to the vent
  * spot the difference: the forger's copy on the west wall vs the original over the fireplace
  * the globe (kept), the torn-note pinboard (place four corners, turn them the right way up)
  * the finale: set the door's clock to the hour the cuckoo calls (five o'clock)

One-off generator: once the room ships, node names must not change (saves key on them).
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
from gen_study_minigames import DIFFS  # noqa: E402
from tscn_edit import blocks  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
SRC = os.path.join(ROOT, "scenes", "levels", "test_room.tscn")
OUT = os.path.join(ROOT, "scenes", "levels", "study.tscn")

# ---------------------------------------------------------------- helpers (as gen_greenhouse.py)
EXT, SUBS, NODES = [], [], []
_sub_ids = set()


def ext(typ, path, eid):
    EXT.append(f'[ext_resource type="{typ}" path="{path}" id="{eid}"]\n')


def fmt(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        s = "%.4f" % v
        return s.rstrip("0").rstrip(".") if "." in s else s
    if isinstance(v, int):
        return str(v)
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
    return Raw('"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"')


def psa(items):
    return Raw("PackedStringArray(" + ", ".join(q(s) for s in items) + ")")


def sub(sid, typ, **props):
    if sid in _sub_ids:
        return sid
    _sub_ids.add(sid)
    s = f'[sub_resource type="{typ}" id="{sid}"]\n'
    for k, v in props.items():
        s += f"{k} = {fmt(v)}\n"
    SUBS.append(s)
    return sid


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
        s += f"{k.replace('__', '/')} = {fmt(v)}\n"
    NODES.append(s)
    return name if parent == "." else f"{parent}/{name}"


def mesh(name, parent, m, pos=None, rot=None, **kw):
    p = {}
    if pos:
        p["position"] = pos
    if rot:
        p["rotation_degrees"] = rot
    p.update(kw)
    p["mesh"] = S(m)
    return N(name, "MeshInstance3D", parent, **p)


def hitbox(parent, shape, pos=None, layer=2, name="Hitbox", rot=None):
    path = N(name, "StaticBody3D", parent, collision_layer=layer, collision_mask=0)
    p = {}
    if pos:
        p["position"] = pos
    if rot:
        p["rotation_degrees"] = rot
    N("Shape", "CollisionShape3D", path, **p, shape=S(shape))
    return path


def box(sid, mat, size):
    return sub(sid, "BoxMesh", material=mat, size=size)


def cyl(sid, mat, r, h, seg=24, r2=None):
    return sub(sid, "CylinderMesh", material=mat, top_radius=r, bottom_radius=r if r2 is None else r2,
               height=h, radial_segments=seg)


def boxshape(sid, size):
    return sub(sid, "BoxShape3D", size=size)


def sphereshape(sid, r):
    return sub(sid, "SphereShape3D", radius=r)


def label(name, parent, text, pos, px=0.0005, font="font_serif", fs=40, color=(0.98, 0.9, 0.7, 1), rot=None,
          **kw):
    p = {"font": E(font), "position": pos}
    if rot:
        p["rotation_degrees"] = rot
    p.update(pixel_size=px, text=q(text), font_size=fs, outline_size=0, modulate=color)
    p.update(kw)
    return N(name, "Label3D", parent, **p)


def unlit(sid, color):
    return sub(sid, "StandardMaterial3D", albedo_color=color, shading_mode=0)


def textured(sid, tex, alpha=False, rough=0.8):
    props = dict(albedo_texture=E(tex), roughness=rough)
    if alpha:
        props.update(transparency=2, alpha_scissor_threshold=0.5, cull_mode=2)
    return sub(sid, "StandardMaterial3D", **props)


# ---------------------------------------------------------------- start from the old Study shell
src = open(SRC).read()
REMOVE_TOP = {"ClockPanel", "DeskDrawer", "Keyhole", "Bookcase", "Arms", "MagicLantern", "Projection", "Note",
              "NoteFrame", "NoteText", "Hints", "Portrait", "NicheBack", "Cameo", "Snuffbox"}
REMOVE_PATHS = {"Room/PortraitNiche", "GlobeBox/RiddleCard", "Decor/Magnifier", "Decor/Quill"}
kept = []
for b in blocks(src):
    m = re.match(r'\[node name="([^"]+)"(?:[^\]]*?parent="([^"]*)")?', b)
    if m and m.group(2) is not None:
        name, parent = m.group(1), m.group(2)
        path = name if parent == "." else f"{parent}/{name}"
        top = path.split("/")[0]
        if top in REMOVE_TOP or path in REMOVE_PATHS or any(path.startswith(r + "/") for r in REMOVE_PATHS):
            continue
    kept.append(b)
scene = "".join(kept)
scene = scene.replace('[node name="TestRoom" type="Node3D"]', '[node name="Study" type="Node3D"]', 1)
scene = set_block(scene, '[node name="Study" type="Node3D"]', "tier", "1")  # the start of the difficulty curve


def set_block(text, header_prefix, prop, value):
    """Set prop = value in the node block whose header starts with header_prefix."""
    i = text.index(header_prefix)
    j = text.find("\n[", i)
    j = len(text) if j < 0 else j
    blk = text[i:j]
    if re.search(rf"(?m)^{re.escape(prop)} = ", blk):
        if value is None:
            blk = re.sub(rf"(?m)^{re.escape(prop)} = (\"(?:[^\"\\\\]|\\\\.)*\"|.*)\n?", "", blk, flags=re.S)
        else:
            blk = re.sub(rf"(?ms)^{re.escape(prop)} = (\"(?:[^\"\\\\]|\\\\.)*\"|[^\n]*)", lambda _: f"{prop} = {value}", blk)
    elif value is not None:
        blk = blk.rstrip("\n") + f"\n{prop} = {value}\n"
    return text[:i] + blk + text[j:]


LETTER = ("Sir,\nYou ask where my great idea was born. Not in this study, I assure you, but far from home. "
          "My pocket watch, which I never set from London time, said seven in the morning; the city's bells "
          "were striking noon, and the sun stood over my head.\nOn my globe each line from pole to pole is one "
          "hour of the sun's road. Find my city and you will find what I keep there.\nYour servant,\nWhitlock")
scene = set_block(scene, '[node name="Letter" type="Node3D" parent="."]', "text", q(LETTER))
scene = set_block(scene, '[node name="Text" type="Label3D" parent="Letter"]', "text", q(LETTER))
scene = set_block(scene, '[node name="GlobeBox" type="Node3D" parent="."]', "target_step", "5")  # Bombay
scene = set_block(scene, '[node name="Hands" type="Node3D" parent="ExitDoor/DoorClock"]', "target", "300")
scene = set_block(scene, '[node name="RivalCard" type="Node3D" parent="ExitDoor"]', "text", q(
    "Five o'clock! The old fool's great idea came to him at teatime, and he taught a cuckoo to "
    "crow about it. I had the plans out of his desk before the kettle boiled.\nThey're not here now. "
    "Try the gadget room, if you can work the gadgets.\n— R."))
scene = set_block(scene, '[node name="Lockbox" parent="." instance=ExtResource("2")]', "view_offset",
                  "Vector3(0, 0.43, 0.43)")  # face the dials, with the lid's pictures still in view
scene = set_block(scene, '[node name="Lockbox" parent="." instance=ExtResource("2")]', "focus_offset",
                  "Vector3(0, 0.14, 0.08)")
scene = set_block(scene, '[node name="Lockbox" parent="." instance=ExtResource("2")]', "code",
                  "PackedInt32Array(6, 2, 9)")
# Brighter, cleaner light than the old moody Study: a cheerful cartoon room.
scene = set_block(scene, '[sub_resource type="Environment" id="env"]', "ambient_light_color", "Color(0.78, 0.74, 0.68, 1)")
scene = set_block(scene, '[sub_resource type="Environment" id="env"]', "ambient_light_energy", "0.95")
scene = set_block(scene, '[sub_resource type="Environment" id="env"]', "volumetric_fog_density", "0.006")
scene = set_block(scene, '[node name="CeilingLight" type="OmniLight3D" parent="."]', "light_color", "Color(1, 0.93, 0.82, 1)")
scene = set_block(scene, '[node name="CeilingLight" type="OmniLight3D" parent="."]', "light_energy", "2.2")
scene = set_block(scene, '[node name="CeilingLight" type="OmniLight3D" parent="."]', "omni_range", "9.0")
scene = set_block(scene, '[node name="CeilingLight" type="OmniLight3D" parent="."]', "light_specular", "0.3")
scene = set_block(scene, '[node name="FireLight" type="OmniLight3D" parent="Decor"]', "light_energy", "1.3")
scene = set_block(scene, '[node name="FireLight" type="OmniLight3D" parent="Decor"]', "light_specular", "0.3")
scene = set_block(scene, '[node name="FireLight" type="OmniLight3D" parent="Decor"]', "omni_range", "3.8")
scene = set_block(scene, '[node name="Light" type="OmniLight3D" parent="Lamp"]', "light_specular", "0.4")
scene = scene.replace('path="res://materials/wall_study.tres" id="mat_wall_study"',
                      'path="res://materials/wallpaper_study.tres" id="mat_wall_study"')
PLQ = '[node name="Plaque" type="Label3D" parent="ExitDoor/DoorClock"]'
scene = set_block(scene, PLQ, "position", "Vector3(0, -0.205, 0.0185)")
scene = set_block(scene, PLQ, "pixel_size", "0.00062")
scene = set_block(scene, PLQ, "text", q("AT THE HOUR\nOF INVENTION\nI OPEN"))
scene = set_block(scene, PLQ, "modulate", "Color(0.16, 0.1, 0.05, 1)")
# The shell carries two reflection probes over the same room; keep the one that fits the walls.
scene = re.sub(r'\[node name="Reflections" type="ReflectionProbe" parent="\."\]\n(?:[^\[\n][^\n]*\n)*\n?', "", scene)
head, _, body = scene.partition('\n[node name="Study"')
body = '[node name="Study"' + body

# ---------------------------------------------------------------- new resources
ext("Script", "res://scripts/puzzles/telephone.gd", "telephone")
ext("Script", "res://scripts/puzzles/telephone_handset.gd", "handset")
ext("Script", "res://scripts/puzzles/dial_hole.gd", "dial_hole")
ext("Script", "res://scripts/puzzles/mouse_run.gd", "mouse_run")
ext("PackedScene", "res://scenes/props/lever.tscn", "prop_lever")
ext("PackedScene", "res://scenes/items/clockwork_mouse.tscn", "model_mouse")
ext("Script", "res://scripts/puzzles/spot_difference.gd", "spot_diff")
ext("Script", "res://scripts/puzzles/spot.gd", "spot")
ext("Script", "res://scripts/puzzles/spot_miss.gd", "spot_miss")
ext("Script", "res://scripts/puzzles/note_board.gd", "note_board")
ext("Script", "res://scripts/puzzles/note_turner.gd", "note_turner")
ext("Resource", "res://items/clockwork_mouse.tres", "it_mouse")
for i in range(4):
    ext("Resource", f"res://items/note_piece_{i}.tres", f"it_note{i}")
ext("Texture2D", "res://assets/textures/generated/workshop_original.png", "tex_original")
ext("Texture2D", "res://assets/textures/generated/workshop_copy.png", "tex_copy")
ext("Texture2D", "res://assets/textures/generated/count_plate.png", "tex_count")
ext("Texture2D", "res://assets/textures/generated/switchboard.png", "tex_switchboard")
ext("Texture2D", "res://assets/textures/generated/mouseways.png", "tex_mouseways")
ext("PackedScene", "res://scenes/decor/owl_figurine.tscn", "decor_owl")
ext("PackedScene", "res://scenes/decor/hourglass.tscn", "decor_hourglass")
ext("PackedScene", "res://scenes/decor/teacup.tscn", "decor_teacup")
ext("Material", "res://materials/leather.tres", "mat_leather")
ext("Material", "res://materials/velvet.tres", "mat_velvet")

# ---------------------------------------------------------------- lockbox: count the curios
N("Reward", None, "Lockbox", item=E("it_mouse"), position=(-0.08, 0.232, 0.02),
  rotation_degrees=(-90, 0, 70))
N("NotePiece3", "Node3D", "Lockbox", position=(0.1, 0.228, -0.02), rotation_degrees=(-90, 0, -10),
  script=E("6"), requires_flag=sn("lockbox_open"), item=E("it_note3"), pick_radius=0.06)
sub("count_quad", "QuadMesh", material=S(textured("count_mat", "tex_count", rough=0.5)), size=(0.42, 0.2))
mesh("CountPlate", "Lockbox/LidPivot", "count_quad", pos=(0, 0.0355, 0.15), rot=(-90, 0, 0))

# The curios to count: 4 owls, 7 hourglasses, 3 teacups. (y = the surface they stand on)
DESK, MANTEL, SIDE, SHELF_LO, SHELF_HI = 0.78, 1.3, 0.56, 1.215, 1.615
CURIOS = [
    ("decor_owl", "Owl1", (1.3, SHELF_LO, -2.37), 20),
    ("decor_owl", "Owl2", (0.72, DESK, -2.17), -25),
    ("decor_owl", "Owl3", (-0.7, MANTEL, 2.15), 170),
    ("decor_owl", "Owl4", (-2.6, 0.0, -1.5), 60),
    ("decor_hourglass", "Hourglass1", (1.6, SHELF_HI, -2.37), 0),
    ("decor_hourglass", "Hourglass2", (1.85, SHELF_HI, -2.37), 30),
    ("decor_hourglass", "Hourglass3", (2.1, SHELF_HI, -2.37), 60),
    ("decor_hourglass", "Hourglass4", (-0.95, SIDE, 0.72), 0),
    ("decor_hourglass", "Hourglass5", (-1.85, MANTEL, 2.15), 0),
    ("decor_hourglass", "Hourglass6", (-1.65, MANTEL, 2.12), 20),
    ("decor_hourglass", "Hourglass7", (2.8, 0.0, 1.9), 0),
    ("decor_teacup", "Teacup1", (-1.35, SIDE, 0.75), 40),
    ("decor_teacup", "Teacup2", (2.0, SHELF_LO, -2.37), -30),
    ("decor_teacup", "Teacup3", (-0.42, DESK, -2.12), 200),
]
N("Curios", "Node3D")
for inst, nm, pos, yaw in CURIOS:
    N(nm, None, "Curios", inst=inst, position=pos, rotation_degrees=(0, yaw, 0))
# Two wall shelves on the north wall (where the old clock hung) for some of them.
bshelf = box("curio_shelf", E("mat_wood_polished"), (1.15, 0.03, 0.2))
bbracket = box("curio_bracket", E("mat_brass_dark"), (0.02, 0.1, 0.16))
sh_shape = boxshape("curio_shelf_shape", (1.15, 0.03, 0.2))
for nm, y in (("ShelfLow", SHELF_LO), ("ShelfHigh", SHELF_HI)):
    path = N(nm, "Node3D", "Curios", position=(1.7, y - 0.015, -2.4))
    mesh("Board", path, "curio_shelf")
    mesh("BracketL", path, "curio_bracket", pos=(-0.45, -0.065, 0))
    mesh("BracketR", path, "curio_bracket", pos=(0.45, -0.065, 0))
    hitbox(path, "curio_shelf_shape", layer=1, name="Body")

# ---------------------------------------------------------------- the telephone
black = sub("phone_black", "StandardMaterial3D", albedo_color=(0.07, 0.065, 0.07, 1), roughness=0.6,
            metallic_specular=0.3)
ivory = sub("phone_ivory", "StandardMaterial3D", albedo_color=(0.82, 0.77, 0.66, 1), roughness=0.55)
N("PhoneStand", "Node3D", position=(0.55, DESK, -1.82), rotation_degrees=(0, -18, 0),
  script=E("3"), view_offset=(0, 0.26, 0.17), focus_offset=(0, 0.09, -0.01), prompt=q("Inspect telephone"))
CALLS = {
    "rival": ["R.: Good evening, Lord Whitlock's little helpers.",
              "R.: I'm afraid the plans have already left the building. With me.",
              "R.: But do have a look around. The old man hid such charming puzzles.",
              "R.: Mind his wires, mind his mice... and don't trust every painting you see.",
              "R.: Ta-ta!"],
    "housekeeper": ["Mrs. Pell: Whitlock residence, Mrs. Pell speaking.",
                    "Mrs. Pell: The hour of the master's great idea? Oh, he's ever so proud of it.",
                    "Mrs. Pell: He has the cuckoo clock call it out for visitors. Hold the line, dear...",
                    "...",
                    "~cuckoo*6",
                    "...",
                    "Mrs. Pell: There. Mind, it's run an hour fast ever since the master took it apart to see what made it tick. Good night, dear."],
    "wrong": ["Operator: I'm sorry, caller, that number is not in service.",
              "Operator: Please check the number and dial again."],
}
calls_txt = "{\n" + ",\n".join(f'"{k}": {psa(v)}' for k, v in CALLS.items()) + "\n}"
N("Telephone", "Node3D", "PhoneStand", script=E("telephone"), ring_on_start=True, incoming=q("rival"),
  numbers=Raw('{\n"7355": "housekeeper"\n}'), calls=Raw(calls_txt), wrong_number=q("wrong"),
  voices=Raw('{\n"R.": 0.8,\n"Mrs. Pell": 1.35,\n"Operator": 1.1\n}'))
T = "PhoneStand/Telephone"
mesh("Base", T, box("phone_base", S(black), (0.2, 0.05, 0.26)), pos=(0, 0.025, -0.02))
mesh("Riser", T, cyl("phone_riser", S(black), 0.03, 0.03, 24, 0.045), pos=(0, 0.065, -0.1))
mesh("Stem", T, cyl("phone_stem", S(black), 0.013, 0.22, 12), pos=(0, 0.19, -0.1))
mesh("Mouth", T, cyl("phone_mouth", S(black), 0.03, 0.05, 20, 0.014), pos=(0, 0.3, -0.08), rot=(70, 0, 0))
# The mouthpiece's grille, and a brass band where it meets the stem.
mesh("MouthGrille", T, cyl("phone_grille", E("mat_brass_dark"), 0.024, 0.004, 20), pos=(0, 0.3086, -0.0565), rot=(70, 0, 0))
mesh("Collar", T, cyl("phone_collar", E("mat_brass"), 0.017, 0.012, 16), pos=(0, 0.282, -0.1))
mesh("Hook", T, box("phone_hook", S(black), (0.05, 0.008, 0.012)), pos=(0.035, 0.27, -0.1))
# The earpiece on its hook.
H = N("Handset", "Node3D", T, position=(0.07, 0.2, -0.1), script=E("handset"))
# The earpiece: a bell on a handle, hanging on the hook, its brass-rimmed cup turned out.
mesh("Ear", H, cyl("phone_ear", S(black), 0.026, 0.04, 20, 0.013), pos=(0, 0.062, 0))
mesh("EarRim", H, cyl("phone_ear_rim", E("mat_brass"), 0.028, 0.006, 20), pos=(0, 0.083, 0))
mesh("Grip", H, cyl("phone_grip", S(black), 0.012, 0.09, 12), pos=(0, 0.0, 0))
mesh("GripBand", H, cyl("phone_grip_band", E("mat_brass"), 0.0135, 0.01, 12), pos=(0, -0.04, 0))
hitbox(H, boxshape("handset_shape", (0.07, 0.16, 0.07)), pos=(0, 0.02, 0))
# Its cord, a cloth-covered loop from the bottom of the handle down to the back of the base.
cord = cyl("phone_cord", S(sub("phone_cord_mat", "StandardMaterial3D", albedo_color=(0.18, 0.12, 0.08, 1),
                                 roughness=0.9)), 0.0045, 1.0, 8)
CORD = [(0.07, 0.152, -0.1), (0.095, 0.12, -0.085), (0.115, 0.085, -0.095), (0.118, 0.055, -0.12),
        (0.1, 0.04, -0.14), (0.07, 0.035, -0.145)]
import math  # noqa: E402
for i in range(len(CORD) - 1):
    a, b = CORD[i], CORD[i + 1]
    dv = [b[k] - a[k] for k in range(3)]
    ln = math.sqrt(sum(c * c for c in dv))
    tx = math.degrees(math.acos(dv[1] / ln))
    ty = math.degrees(math.atan2(dv[0], dv[2]))
    mid = tuple(round((a[k] + b[k]) / 2, 4) for k in range(3))
    mesh(f"Cord{i}", T, cord, pos=mid, rot=(round(tx, 2), round(ty, 2), 0), scale=(1, round(ln + 0.004, 4), 1))
# The rotary dial on the base, tilted to face the caller.
P = N("Plate", "Node3D", T, position=(0, 0.053, 0.03), rotation_degrees=(-90, 0, 0))
mesh("Disc", P, cyl("dial_disc", S(black), 0.068, 0.006, 40), rot=(90, 0, 0))
mesh("Centre", P, cyl("dial_centre", S(ivory), 0.026, 0.008, 32), rot=(90, 0, 0), position=(0, 0, 0.001))
label("Exchange", P, "WHITLOCK\nEXCHANGE", (0, 0, 0.0055), px=0.0002, fs=36, color=(0.1, 0.06, 0.04, 1))
DIAL_LETTERS = {2: "ABC", 3: "DEF", 4: "GHI", 5: "JKL", 6: "MNO", 7: "PRS", 8: "TUV", 9: "WXY"}
hole = cyl("dial_hole", S(ivory), 0.011, 0.004, 16)
hole_shape = sphereshape("dial_hole_shape", 0.0115)
import math  # noqa: E402
for k in range(10):
    digit = (k + 1) % 10
    a = math.radians(55 + k * 27)
    hp = (round(math.cos(a) * 0.047, 4), round(math.sin(a) * 0.047, 4), 0.004)
    hpath = N(f"Hole{digit}", "Node3D", P, position=hp, script=E("dial_hole"), digit=digit)
    mesh("Ring", hpath, "dial_hole", rot=(90, 0, 0))
    # Exchange letters under the digit, as on the old dials: the note says to dial a name.
    letters = DIAL_LETTERS.get(digit, "")
    label("Num", hpath, str(digit), (0, 0.0028 if letters else 0, 0.0025), px=0.0002 if letters else 0.0003, fs=54 if letters else 48,
          color=(0.1, 0.07, 0.05, 1))
    if letters:
        label("Letters", hpath, letters, (0, -0.0058, 0.0025), px=0.0001, fs=58, color=(0.3, 0.12, 0.06, 1))
    hitbox(hpath, "dial_hole_shape")
mesh("FingerStop", P, box("finger_stop", E("mat_brass"), (0.006, 0.02, 0.006)),
     pos=(round(math.cos(math.radians(-50)) * 0.062, 4), round(math.sin(math.radians(-50)) * 0.062, 4), 0.006))
# The engraved brass plate under the door clock (its words are the Plaque label).
mesh("PlaquePlate", "ExitDoor/DoorClock", box("door_plaque_plate", S(sub("plaque_brass", "StandardMaterial3D",
     albedo_color=(0.82, 0.64, 0.3, 1), metallic=0.6, roughness=0.35)), (0.27, 0.12, 0.006)), pos=(0, -0.205, 0.014))
N("Shell", "StaticBody3D", "PhoneStand", collision_layer=3, collision_mask=0)
N("Shape", "CollisionShape3D", "PhoneStand/Shell", position=(0, 0.03, -0.02), shape=S(boxshape("phone_shell", (0.2, 0.06, 0.26))))

# ---------------------------------------------------------------- the vent (east wall, low)
N("VentHole", "CSGBox3D", "Room", operation=2, position=(3.0, 0.3, 0.95), size=(0.34, 0.3, 0.42),
  material=E("mat_void"))
V = N("Vent", "Node3D", position=(2.95, 0.3, 0.95), rotation_degrees=(0, -90, 0))
G = N("Grille", "Node3D", V, position=(0, -0.15, 0.0), script=E("5"), flag=sn("vent_open"),
      rotate_by_degrees=(88, 0, 0), duration=0.6, sfx=sn("vent_drop"))
mesh("Frame", G, box("vent_frame", E("mat_brass_dark"), (0.42, 0.32, 0.012)), pos=(0, 0.15, 0.006))
slat = box("vent_slat", E("mat_iron"), (0.34, 0.018, 0.03))
for i in range(7):
    mesh(f"Slat{i}", G, "vent_slat", pos=(0, 0.04 + i * 0.037, 0.008), rot=(35, 0, 0))
hitbox(G, boxshape("vent_shell", (0.42, 0.32, 0.03)), pos=(0, 0.15, 0.01), layer=3, name="Shell")
# Painted-over bolts: the grille only opens when something bumps it from inside.
bolt = cyl("vent_bolt", E("mat_brass"), 0.011, 0.006, 16)
for i, (sx, sy) in enumerate([(-0.18, 0.13), (0.18, 0.13), (-0.18, -0.13), (0.18, -0.13)]):
    mesh(f"Bolt{i + 1}", G, "vent_bolt", pos=(sx, sy + 0.15, 0.016), rot=(90, 0, 0))
N("Cameo", "Node3D", V, position=(-0.07, -0.13, -0.12), rotation_degrees=(-80, 30, 0), scale=(1.4, 1.4, 1.4),
  script=E("6"), requires_flag=sn("vent_open"), item=E("it_cameo"), pick_radius=0.06)
N("NotePiece0", "Node3D", V, position=(0.08, -0.14, -0.1), rotation_degrees=(-90, 0, 25), script=E("6"),
  requires_flag=sn("vent_open"), item=E("it_note0"), pick_radius=0.07)

# ---------------------------------------------------------------- the clockwork mouse
# A mouse hole in the north wainscot, three junction levers above it, and tunnels in the walls
# (markers under MouseWays). Put the mouse in its nest, set the levers by the blueprint on the
# east wall, wind it: it runs to the trap, the fireplace, the pinboard ledge or (A down, B up,
# C down) the vent, whose grille it bumps open.
N("MouseHoleCut", "CSGCylinder3D", "Room", operation=2, position=(-1.6, 0.0, -2.48), rotation_degrees=(90, 0, 0),
  radius=0.085, height=0.14, sides=20, material=E("mat_void"))
MH = N("MouseHole", "Node3D", position=(-1.6, 0.0, -2.455), script=E("3"), view_offset=(0, 0.42, 0.72),
       focus_offset=(0, 0.3, 0), prompt=q("Inspect mouse hole"), clue_title=q("The mouse hole"),
       clue_text=q("A mouse hole in the north wall, with a little nest in front of it and three levers, "
                   "A, B and C, on the panelling above."))
hitbox(MH, boxshape("mousehole_shell", (0.78, 0.7, 0.02)), pos=(0, 0.35, 0.005), layer=3, name="Shell")
straw = sub("nest_straw", "StandardMaterial3D", albedo_color=(0.6, 0.44, 0.2, 1), roughness=1.0)
mesh("NestStraw", MH, cyl("nest_straw_mesh", S(straw), 0.07, 0.01, 16, r2=0.08), pos=(0, 0.005, 0.085))
nest_shape = boxshape("nest_shape", (0.18, 0.09, 0.16))
NS = N("Nest", "Node3D", MH, position=(0, 0.01, 0.085), script=E("4"), accepts=sn("clockwork_mouse"),
       filled_flag=sn("mouse_set"), empty_hint=q("A little nest by the mouse hole"), prompt=q("Set the mouse down"))
N("Anchor", "Node3D", NS)
hitbox(NS, "nest_shape", pos=(0, 0.04, 0))
W = N("Wind", "Node3D", MH, position=(0, 0.01, 0.085), script=E("mouse_run"), requires_flag=sn("mouse_set"),
      ways_path=Raw('NodePath("../../MouseWays")'), runner_path=Raw('NodePath("../../MouseRunner")'),
      socket_path=Raw('NodePath("../Nest")'), start=q("Hole"), goal=q("Vent"), solved_flag=sn("vent_open"),
      graph=Raw('{\n"Hole": ["A"],\n"A": ["Trap", "B"],\n"B": ["C", "Fire"],\n"C": ["Pinboard", "Vent"]\n}'),
      levers=Raw('{\n"A": NodePath("../LeverA"),\n"B": NodePath("../LeverB"),\n"C": NodePath("../LeverC")\n}'),
      ends=Raw("{\n" + ",\n".join(f'"{k}": {q(v)}' for k, v in {
          "Trap": "~mouse_trap SNAP! The mouse ran into a mousetrap in the wall. It limps home, dented.",
          "Fire": "~mouse_poof Poof! The mouse popped out in the fireplace. Singed whiskers! It dashes home.",
          "Pinboard": "The mouse peeps out on the ledge under the pinboard, sniffs, and trots home.",
          "Vent": "Clang! The mouse bursts out through the vent grille on the east wall. It's open!",
      }.items()) + "\n}"))
hitbox(W, "nest_shape", pos=(0, 0.04, 0))
plate = box("lever_plate", E("mat_brass_dark"), (0.1, 0.07, 0.004))
for k, (j, lx) in enumerate((("A", -0.24), ("B", 0.0), ("C", 0.24))):
    N(f"Lever{j}", None, MH, inst="prop_lever", position=(lx, 0.44, 0.0))
    mesh(f"Plate{j}", MH, "lever_plate", pos=(lx, 0.635, 0.002))
    label(f"Letter{j}", MH, j, (lx, 0.635, 0.0045), px=0.0006, fs=80, color=(0.98, 0.88, 0.6, 1))
    label(f"Up{j}", MH, "UP", (lx + 0.085, 0.51, 0.003), px=0.0004, fs=48, color=(0.95, 0.86, 0.6, 1))
    label(f"Down{j}", MH, "DOWN", (lx + 0.09, 0.36, 0.003), px=0.0004, fs=48, color=(0.95, 0.86, 0.6, 1))
label("Sign", MH, "Mind the mouse!  — W.", (0, 0.2, 0.003), px=0.0005, font="font_hand", fs=60,
      color=(0.98, 0.9, 0.7, 1))
N("MouseWays", "Node3D")
for nm, pos, yaw in (("Hole", (-1.6, 0.01, -2.52), 0), ("A", (0.0, 0.04, -2.56), 0),
                     ("Trap", (1.2, 0.04, -2.6), 0), ("B", (0.0, -0.06, 0.0), 0),
                     ("Fire", (-1.15, 0.1, 2.12), 180), ("C", (2.0, -0.06, 0.3), 0),
                     ("Pinboard", (2.92, 1.005, -0.55), -90), ("Vent", (2.9, 0.16, 0.95), -90)):
    N(nm, "Node3D", "MouseWays", position=pos, rotation_degrees=(0, yaw, 0))
N("MouseRunner", None, inst="model_mouse", position=(-1.6, 0.012, -2.4))
# Whitlock's blueprint of the mouse-ways, on the east wall across the room from the hole.
MP = N("MousePlan", "Node3D", position=(2.965, 1.5, 1.85), rotation_degrees=(0, -90, 0), script=E("3"),
       view_offset=(0, 0, 0.5), prompt=q("Inspect blueprint"), clue_title=q("The mouse-ways"),
       clue_text=q("Whitlock's blueprint of the tunnels in the study walls: from the mouse's nest by the "
                   "north wall, through junctions A, B and C, to a mousetrap, the fireplace, the pinboard "
                   "and the vent. Each junction says which way its lever, UP or DOWN, sends the mouse."))
sub("mouseways_quad", "QuadMesh", material=S(textured("mouseways_mat", "tex_mouseways", rough=0.7)),
    size=(0.6, 0.45))
mesh("Sheet", MP, "mouseways_quad", pos=(0, 0, 0.006))
N("Frame", "Node3D", MP, position=(0, 0, 0.012), script=E("panel_frame"), size=(0.64, 0.49), width=0.025,
  depth=0.02, material=E("mat_wood_polished"))
hitbox(MP, boxshape("mouseplan_shell", (0.64, 0.49, 0.03)), pos=(0, 0, 0.012), layer=3, name="Shell")

# ---------------------------------------------------------------- spot the difference
PW, PH = 0.64, 0.48
canvas_o = sub("canvas_original", "QuadMesh", material=S(textured("mat_original", "tex_original", rough=0.6)),
               size=(PW, PH))
canvas_c = sub("canvas_copy", "QuadMesh", material=S(textured("mat_copy", "tex_copy", rough=0.6)), size=(PW, PH))
frame_shape = boxshape("painting_shell", (PW + 0.12, PH + 0.12, 0.04))
# The original, over the fireplace.
O = N("Original", "Node3D", position=(-1.3, 1.95, 2.465), rotation_degrees=(0, 180, 0), script=E("3"),
      view_offset=(0, 0, 0.95), prompt=q("Inspect painting"), clue_title=q("Whitlock in his Workshop"),
      clue_text=q("The painting over the fireplace: Whitlock at his bench by night, his cat beside him."))
mesh("Canvas", O, "canvas_original", pos=(0, 0, 0.012))
N("Frame", "Node3D", O, position=(0, 0, 0.02), script=E("panel_frame"), size=(PW + 0.1, PH + 0.1), width=0.06,
  depth=0.035, material=E("mat_brass"))
label("Plaque", O, "WHITLOCK IN HIS WORKSHOP", (0, -PH / 2 - 0.075, 0.03), px=0.00045, fs=40,
      color=(0.25, 0.16, 0.06, 1))
hitbox(O, "painting_shell", pos=(0, 0, 0.02), layer=3, name="Shell")
# The forger's copy, on the west wall: it swings open (hinged on its left) once every
# difference is circled. A cubby in the wall behind it.
N("CopyCubby", "CSGBox3D", "Room", operation=2, position=(-3.04, 1.6, 0.1), size=(0.16, 0.34, 0.44),
  material=E("mat_velvet"))
F = N("Forgery", "Node3D", position=(-2.955, 1.6, 0.1), rotation_degrees=(0, 90, 0), script=E("3"),
      view_offset=(0, 0, 0.95), prompt=q("Inspect painting"))
D = N("Door", "Node3D", F, position=(-(PW / 2 + 0.06), 0, 0), script=E("5"), flag=sn("forgery_spotted"),
      rotate_by_degrees=(0, -100, 0), duration=1.2, delay=1.0, sfx=sn("door"))
PIC = N("Picture", "Node3D", D, position=(PW / 2 + 0.06, 0, 0), script=E("spot_diff"),
        solved_flag=sn("forgery_spotted"))
mesh("Canvas", PIC, "canvas_copy", pos=(0, 0, 0.012))
N("Frame", "Node3D", PIC, position=(0, 0, 0.02), script=E("panel_frame"), size=(PW + 0.1, PH + 0.1), width=0.06,
  depth=0.035, material=E("mat_wood_polished"))
label("Plaque", PIC, "WHITLOCK IN HIS WORKSHOP", (0, -PH / 2 - 0.075, 0.03), px=0.00045, fs=40,
      color=(0.95, 0.85, 0.6, 1))
label("Scrawl", PIC, "...or is it?  — R.", (PW / 2 - 0.08, -PH / 2 + 0.03, 0.0125), px=0.0005, font="font_hand",
      fs=44, color=(0.55, 0.06, 0.05, 1))
M = N("Miss", "Node3D", PIC, script=E("spot_miss"),
      miss_text=q("That looks just the same as the painting over the fireplace."))
hitbox(M, boxshape("canvas_miss", (PW, PH, 0.006)), pos=(0, 0, 0.012))
for nm, (u, v, r) in DIFFS.items():
    N(nm, "Node3D", PIC, position=(round((u - 0.5) * PW, 4), round((0.5 - v) * PH, 4), 0.02), script=E("spot"),
      radius=round(r * PW, 4))
hitbox(D, "painting_shell", pos=(PW / 2 + 0.06, 0, 0.02), layer=3, name="Shell")
N("Snuffbox", "Node3D", F, position=(-0.1, -0.13, -0.08), rotation_degrees=(0, 20, 0), script=E("6"),
  requires_flag=sn("forgery_spotted"), item=E("16"), pick_radius=0.06)
N("NotePiece1", "Node3D", F, position=(0.09, 0.02, -0.075), rotation_degrees=(0, 0, 8), script=E("6"),
  requires_flag=sn("forgery_spotted"), item=E("it_note1"), pick_radius=0.07)

# ---------------------------------------------------------------- the globe gives a corner too
N("NotePiece2", "Node3D", "GlobeBox", position=(-0.06, 0.926, 0.0), rotation_degrees=(-108, 20, 0), script=E("6"),
  requires_flag=sn("globe_open"), item=E("it_note2"), pick_radius=0.06)

# ---------------------------------------------------------------- the pinboard (east wall)
cork = sub("cork_mat", "StandardMaterial3D", albedo_color=(0.72, 0.52, 0.32, 1), roughness=0.95)
B = N("Pinboard", "Node3D", position=(2.965, 1.45, -0.55), rotation_degrees=(0, -90, 0), script=E("3"),
      view_offset=(0, 0, 0.62), prompt=q("Inspect pinboard"))
mesh("Cork", B, box("cork", S(cork), (0.56, 0.46, 0.02)), pos=(0, 0, 0.01))
N("Frame", "Node3D", B, position=(0, 0, 0.022), script=E("panel_frame"), size=(0.6, 0.5), width=0.035,
  depth=0.025, material=E("mat_wood_polished"))
# Its title on a card pinned above the frame, big enough to read from the room.
mesh("TitleCard", B, box("pinboard_card", E("mat_paper"), (0.46, 0.07, 0.004)), pos=(0, 0.3, 0.006))
label("Title", B, "Torn up? Put me back together.  — W.", (0, 0.3, 0.0085), px=0.00048, font="font_hand", fs=44,
      color=(0.2, 0.12, 0.08, 1))
hitbox(B, boxshape("pinboard_shell", (0.6, 0.5, 0.03)), pos=(0, 0, 0.012), layer=3, name="Shell")
NB = N("Note", "Node3D", B, position=(0, -0.015, 0.022), script=E("note_board"), solved_flag=sn("note_whole"),
       journal_title=q("Whitlock's torn note"),
       journal_text=q("My housekeeper keeps the town house. Dial her by name: P-E-L-L, and ask her for the "
                      "hour of my great idea. The cuckoo tells it. Set my door to that hour. — W."))
outline = unlit("slot_outline_mat", (0.45, 0.3, 0.18, 1))
mesh_outline = box("slot_outline", S(outline), (0.145, 0.145, 0.001))
slot_shape = boxshape("note_slot_shape", (0.14, 0.14, 0.01))
pin = sub("pin_mesh", "SphereMesh", material=S(unlit("pin_mat", (0.85, 0.12, 0.1, 1))), radius=0.006, height=0.012,
          radial_segments=8, rings=4)
for i, (sx, sy, turns) in enumerate([(-0.0705, 0.0705, 1), (0.0705, 0.0705, 2), (-0.0705, -0.0705, 3),
                                     (0.0705, -0.0705, 1)]):
    sl = N(f"Slot{i}", "Node3D", NB, position=(sx, sy, 0))
    mesh("Outline", sl, "slot_outline", pos=(0, 0, 0.0005))
    so = N("Socket", "Node3D", sl, script=E("4"), accepts=sn(f"note_piece_{i}"),
           filled_flag=sn(f"note_piece_{i}_pinned"), empty_hint=q("A corner of a note was pinned here"),
           prompt=q("Pin the corner"))
    N("Anchor", "Node3D", so, position=(0, 0, 0.003), rotation_degrees=(0, 0, -90 * turns))
    hitbox(so, "note_slot_shape", pos=(0, 0, 0.005))
    tu = N("Turner", "Node3D", sl, script=E("note_turner"), requires_flag=sn(f"note_piece_{i}_pinned"),
           start_turns=turns)
    hitbox(tu, "note_slot_shape", pos=(0, 0, 0.008))
    mesh("Pin", tu, "pin_mesh", pos=(0, 0, 0.01))

# ---------------------------------------------------------------- the exchange (lockbox code)
# Whitlock's switchboard on the wall above the desk: six picture plates, six numbered jacks and six
# identical patch cords tangled between them (tools/gen_study_minigames.py). Follow the owl's,
# hourglass's and teacup's cords to their jacks: 6-2-9 opens the lockbox.
SB = N("Switchboard", "Node3D", position=(0, 1.62, -2.485), script=E("3"), view_offset=(0, 0, 0.72),
       prompt=q("Inspect switchboard"), clue_title=q("Whitlock's Exchange"),
       clue_text=q("A switchboard above the desk. Six picture plates along the top, six numbered jacks "
                   "along the bottom, and a tangle of patch cords between them."))
mesh("Backing", SB, box("switchboard_back", E("mat_wood_polished"), (0.96, 0.66, 0.02)), pos=(0, 0, 0.01))
sub("switchboard_quad", "QuadMesh", material=S(textured("switchboard_mat", "tex_switchboard", rough=0.6)),
    size=(0.9, 0.6))
mesh("Face", SB, "switchboard_quad", pos=(0, 0, 0.0205))
N("Frame", "Node3D", SB, position=(0, 0, 0.022), script=E("panel_frame"), size=(0.96, 0.66), width=0.03,
  depth=0.02, material=E("mat_wood_polished"))
hitbox(SB, boxshape("switchboard_shell", (0.96, 0.66, 0.04)), pos=(0, 0, 0.02), layer=3, name="Shell")

# ---------------------------------------------------------------- hints (one per puzzle)
HINTS = [
    ("Telephone", "The ringing telephone", "", "rival_heard", "PhoneStand", [
        "Something on the desk is ringing.",
        "Answer the candlestick telephone on the desk: walk up to it and pick it up."]),
    ("Lockbox", "The lockbox", "", "lockbox_open", "Lockbox", [
        "The lockbox lid has three pictures, an owl, an hourglass and a teacup, each saying “Put me through”.",
        "“Put me through” is what you say to a telephone operator. Look for an exchange in the room: "
        "the switchboard on the wall above the desk.",
        "Each picture on the switchboard has a cord. Follow the owl's, the hourglass's and the teacup's cords "
        "down to their numbered jacks, and set the dials in the lid's order. (Counting the curios won't help!)",
        "Owl to 6, hourglass to 2, teacup to 9: 6 2 9."]),
    ("Vent", "The clockwork mouse", "lockbox_open", "vent_open", "MouseHole", [
        "The lockbox held a clockwork mouse. There's a mouse hole low in the north wall, by the desk.",
        "Set the mouse in its nest by the hole. The levers A, B and C above it steer it through the walls: "
        "Whitlock's blueprint of the mouse-ways hangs on the east wall. One player reads, one sets levers!",
        "The vent grille on the east wall is stuck shut. Steer the mouse into the vent: follow the tunnels "
        "on the blueprint from the nest and note which way each junction has to go.",
        "Lever A down, lever B up, lever C down, then click the mouse to wind it."]),
    ("Forgery", "The two paintings", "", "forgery_spotted", "Forgery", [
        "There are two copies of “Whitlock in his Workshop”: one over the fireplace, one on the west wall.",
        "R. says the one on the west wall is a copy. Find what the forger got wrong.",
        "Have one player look at the original while the other circles differences on the copy. "
        "There are four: look at the sky, the cat, the lamp and the clock.",
        "The moon is missing, the cat has no tail, the lamp shade is red not green, and the clock reads "
        "four instead of ten past ten."]),
    ("Globe", "The globe", "", "globe_open", "GlobeBox", [
        "The big globe by the window has a brass knob on its north pole.",
        "Read the letter on the desk. Whitlock's watch kept London time while the bells kept the city's: how "
        "many hours apart were they?",
        "Noon in the city at seven in London: the city is five hours ahead. The sun comes up in the east, so "
        "places east of London are ahead of it. Count five lines east from London on the globe.",
        "Five lines east of London is Bombay. Spin it under the brass ring, then press the knob."]),
    ("Note", "The torn note", "", "note_whole", "Pinboard", [
        "Whitlock tore a note in four and hid the corners. The pinboard on the east wall shows where they go.",
        "The corners are in the lockbox, behind the vent grille, behind the forged painting and inside the globe.",
        "Hold a corner and use it on its outline. Then click a pinned corner to turn it until the writing "
        "lines up."]),
    ("Call", "The town house", "note_whole", "housekeeper_heard", "PhoneStand", [
        "The torn note tells you who to ring.",
        "The note says to dial the housekeeper by name: P-E-L-L. Look closely at the telephone's dial: "
        "each number has letters under it.",
        "P is on 7, E on 3, L on 5: dial 7 3 5 5 and listen to the housekeeper.",
        "Count the cuckoo's calls, and listen to what Mrs. Pell says about that clock afterwards."]),
    ("ExitDoor", "The door out", "", "exit_open", "ExitDoor/DoorClock", [
        "The exit door has a clock on it: “At the hour of invention I open.”",
        "The hour of Whitlock's great idea is on the other end of a telephone line. Piece together the "
        "torn note to find the number.",
        "The cuckoo calls six times, but Mrs. Pell says it runs an hour fast: set the door clock to five o'clock and press the crown on top."]),
]
N("Hints", "Node")
for nm, title, req, done, spot, tiers in HINTS:
    props = dict(script=E("15"), title=q(title))
    if req:
        props["requires_flag"] = sn(req)
    props.update(done_flag=sn(done), tiers=psa(tiers), spot=Raw(f'NodePath("../../{spot}")'))
    N(nm, "Node", "Hints", **props)

# A soft fill from the window side so corners and the west wall aren't murky.
N("FillLight", "OmniLight3D", position=(-1.6, 2.3, -0.6), light_color=(0.85, 0.9, 1.0, 1), light_energy=1.0,
  omni_range=6.0, shadow_enabled=False)
N("FillLight2", "OmniLight3D", position=(2.0, 2.3, 0.9), light_color=(0.85, 0.9, 1.0, 1), light_energy=0.9,
  omni_range=6.0, shadow_enabled=False)

# ---------------------------------------------------------------- write
hdr_lines = head.split("\n")
ext_end = max(i for i, ln in enumerate(hdr_lines) if ln.startswith("[ext_resource"))
hdr_lines.insert(ext_end + 1, "".join(EXT).rstrip("\n"))
head = "\n".join(hdr_lines)
out = head.rstrip("\n") + "\n\n" + "\n".join(SUBS) + "\n" + body.rstrip("\n") + "\n\n" + "\n".join(NODES)
open(OUT, "w").write(out)
print("wrote", OUT)
