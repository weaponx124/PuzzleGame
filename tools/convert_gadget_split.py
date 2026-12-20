#!/usr/bin/env python3
"""One-off: the Gadget Room becomes a cramped room split in two (docs/LAYOUT_PLAN.md). Its west wall
comes in 0.8 m and its east wall 0.5 m (7.0 -> 5.7 m wide), and a glass partition with a brass frame
runs across it east to west at z = -0.3:

- Workshop (south, where you climb in): the workbench, tiles, signal lamp, telescope, star chart,
  the arc lamp and the first mirror.
- Observatory (north): the signal buttons, the wall safe, the vault and the other two mirrors.

A pass-through hatch in the glass hands items across; the partition door opens with the safe
(`keypad_open` -> `partition_open`), or at once when playing solo. Player 2 starts on the north side.
The arc lamp's beam crosses the glass (bodies with metadata clear_glass let light through).

    python3 tools/convert_gadget_split.py

Node names stay the same (saves key on them)."""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Raw, S, Builder, psa, q, set_prop, sn  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
PATH = os.path.join(ROOT, "scenes", "levels", "gadget_room.tscn")

t = open(PATH).read()
assert "pass_hatch" not in t, "already converted"
b = Builder()

WEST, EAST = 0.8, -0.5          # how far the west and east sides move along x
X0, X1 = -3.5 + WEST, 3.5 + EAST  # inner walls: -2.7 .. 3.0
PZ = -0.3                       # the partition
DOOR = (-0.5, 0.5)              # the partition door's opening (x)
HATCH_X = -1.75
H = 3.0


def block(hdr):
    i = t.index(hdr)
    j = t.find("\n[", i)
    return t[i:j if j >= 0 else len(t)]


def vec(hdr, prop):
    m = re.search(rf"(?m)^{prop} = Vector3\(([^)]*)\)", block(hdr))
    return [float(v) for v in m.group(1).split(",")] if m else None


def setv(hdr, prop, v):
    global t
    t = set_prop(t, hdr, prop, "Vector3(%s, %s, %s)" % tuple(round(x, 4) for x in v))


def hdr_of(name, parent="."):
    m = re.search(r'\[node name="%s" [^\]]*parent="%s"[^\]]*\]' % (re.escape(name), re.escape(parent)), t)
    assert m, name
    return m.group(0)


def shift(name, dx, parent=".", dz=0.0):
    h = hdr_of(name, parent)
    p = vec(h, "position") or [0.0, 0.0, 0.0]
    setv(h, "position", (p[0] + dx, p[1], p[2] + dz))


def place(name, pos, parent=".", size=None):
    h = hdr_of(name, parent)
    setv(h, "position", pos)
    if size:
        setv(h, "size", size)


# ---------------------------------------------------------------- the shell, narrowed
cx, w = (X0 + X1) / 2, X1 - X0
for nm in ("Floor", "Ceiling"):
    h = hdr_of(nm, "Room")
    p, s = vec(h, "position"), vec(h, "size")
    setv(h, "position", (cx, p[1], p[2]))
    setv(h, "size", (w + 0.4, s[1], s[2]))
for nm in ("WallN", "WallS"):
    h = hdr_of(nm, "Room")
    p, s = vec(h, "position"), vec(h, "size")
    setv(h, "position", (cx, p[1], p[2]))
    setv(h, "size", (w + 0.4, s[1], s[2]))
for nm in ("CorniceN", "CorniceS"):
    h = hdr_of(nm, "Room")
    p, s = vec(h, "position"), vec(h, "size")
    setv(h, "position", (cx, p[1], p[2]))
    setv(h, "size", (w, s[1], s[2]))
for nm in ("WallW", "Window", "WainscotW", "RailW", "CorniceW", "Bench", "BenchDrawerHole"):
    shift(nm, WEST, "Room")
for nm in ("WallE", "WainscotE", "RailE", "CorniceE"):
    shift(nm, EAST, "Room")
# Wainscot and rails either side of the vault and the entry door.
for nm, (a, z) in {"WainscotNW": ((X0, -0.62), None), "WainscotS": ((X0, -0.62), None),
                   "WainscotNE": ((0.62, X1), None), "WainscotS2": ((0.62, X1), None),
                   "RailNW": ((X0, -0.62), None), "RailNE": ((0.62, X1), None),
                   "RailSW": ((X0, -0.56), None), "RailSE": ((0.56, X1), None)}.items():
    h = hdr_of(nm, "Room")
    p, s = vec(h, "position"), vec(h, "size")
    setv(h, "position", ((a[0] + a[1]) / 2, p[1], p[2]))
    setv(h, "size", (a[1] - a[0], s[1], s[2]))

# ---------------------------------------------------------------- things that move with their wall
for nm in ("WindowGlass", "WindowBlock", "PocketWatch", "Lamp", "TilePuzzle", "BenchDrawer", "BenchLight"):
    shift(nm, WEST)
for nm in ("BenchTop", "WindowFrame", "Portrait", "Globe", "Candles"):
    shift(nm, WEST, "Decor")
for nm in ("Clutter", "Outside"):  # whole groups: give the group an offset
    h = hdr_of(nm)
    t = t.replace(h, h + f"\nposition = Vector3({WEST}, 0, 0)", 1)
for nm in ("StarChart",):
    shift(nm, EAST)
shift("Bookshelf", EAST, "Decor")
# The beam's first two mirrors come in from the east wall (its path keeps the same turns).
shift("MirrorA", -0.4)
shift("MirrorB", -0.4)
# Off the partition's line: the side table with the calling card, the rug; the books off the bench.
shift("CallingCard", 0.0, dz=0.9)
shift("SideTable", 0.0, "Decor", dz=0.9)
place("Rug", (0.2, 0.002, 1.35), "Decor")
place("BookPile", (1.35, 0, 2.7), "Decor")
place("Chandelier", (0.0, 2.15, 1.3), "Decor")  # off the partition's line
h = hdr_of("ReflectionProbe")
setv(h, "position", (cx, 1.5, 0))
setv(h, "size", (w + 0.1, 3.1, 6.1))
# Player 1 starts clear of the workbench (it moved in with the west wall); player 2 on the
# observatory side.
setv('[node name="Spawn1" type="Marker3D" parent="Spawns"]', "position", (-0.2, 0, 1.9))
setv('[node name="Spawn2" type="Marker3D" parent="Spawns"]', "position", (0.9, 0, -1.0))

# ---------------------------------------------------------------- the glass partition
b.ext("Script", "res://scripts/puzzles/pass_hatch.gd", "pass_hatch")
b.ext("Material", "res://materials/glass.tres", "mat_glass")
glass = E("mat_glass")
brass = E("mat_brass")
P = b.N("Partition", "Node3D", position=(0, 0, PZ))
GLASS_T = 0.03
DOOR_H = 2.1
HEAD_Y = 2.6


def pane(name, x0, x1, y0, y1):
    """A sheet of glass you can see and shine light through, but not walk through."""
    size = (x1 - x0, y1 - y0, GLASS_T)
    path = b.N(name, "Node3D", P, position=((x0 + x1) / 2, (y0 + y1) / 2, 0))
    b.mesh("Mesh", path, b.box(f"pane_{name.lower()}", glass, size))
    body = b.N("Body", "StaticBody3D", path, collision_layer=1, collision_mask=0, **{"metadata/clear_glass": "true"})
    b.N("Shape", "CollisionShape3D", body, shape=S(b.boxshape(f"pane_{name.lower()}_shape", size)))


pane("PaneW", X0, DOOR[0], 0.1, HEAD_Y)
pane("PaneE", DOOR[1], X1, 0.1, HEAD_Y)
pane("Transom", DOOR[0], DOOR[1], DOOR_H + 0.05, HEAD_Y)
# The brass frame: a sill, a head, a wooden panel up to the ceiling, posts (clear of the beam at x 1.6).
frame = [("Sill", (DOOR[0] - X0, 0.1, 0.08), ((X0 + DOOR[0]) / 2, 0.05, 0)),
         ("SillE", (X1 - DOOR[1], 0.1, 0.08), ((DOOR[1] + X1) / 2, 0.05, 0)), ("Head", (w, 0.08, 0.08), (cx, HEAD_Y + 0.04, 0)),
         ("DoorHead", (DOOR[1] - DOOR[0], 0.05, 0.07), ((DOOR[0] + DOOR[1]) / 2, DOOR_H + 0.025, 0))]
for i, x in enumerate([X0 + 0.03, -1.4, DOOR[0] - 0.03, DOOR[1] + 0.03, 1.9, X1 - 0.03]):
    frame.append((f"Post{i}", (0.06, HEAD_Y, 0.07), (x, HEAD_Y / 2, 0)))
for nm, size, pos in frame:
    b.mesh(nm, P, b.box(f"partition_{nm.lower()}", brass, size), pos=pos)
    if nm.startswith("Post") or nm.startswith("Sill"):
        b.hitbox(P, b.boxshape(f"partition_{nm.lower()}_shape", size), pos=pos, layer=1, name=f"{nm}Body")
b.mesh("Panel", P, b.box("partition_panel", E("mat_wood_world"), (w, H - HEAD_Y - 0.08, 0.06)),
       pos=(cx, (HEAD_Y + 0.08 + H) / 2, 0))
b.hitbox(P, b.boxshape("partition_panel_shape", (w, H - HEAD_Y, 0.06)), pos=(cx, (HEAD_Y + H) / 2, 0), layer=1,
         name="PanelBody")
b.label("Sign", P, "OBSERVATORY", ((DOOR[0] + DOOR[1]) / 2, DOOR_H + 0.25, 0.04), px=0.0006, fs=40,
        color=(0.95, 0.82, 0.5, 1))
b.label("SignBack", P, "WORKSHOP", ((DOOR[0] + DOOR[1]) / 2, DOOR_H + 0.25, -0.04), px=0.0006, fs=40,
        color=(0.95, 0.82, 0.5, 1), rot=(0, 180, 0))
# The door: glass in a brass frame, hinged on its west jamb, swings north once the safe is open.
dw = DOOR[1] - DOOR[0]
door = b.N("PartitionDoor", "Node3D", P, position=(DOOR[0], 0, 0), script=E("4"), flag=sn("partition_open"),
           rotate_by_degrees=(0, 100, 0), duration=1.4, delay=0.8, sfx=sn("door"))
b.mesh("Glass", door, b.box("pdoor_glass", glass, (dw - 0.08, DOOR_H - 0.1, 0.02)), pos=(dw / 2, DOOR_H / 2, 0))
for nm, size, pos in [("Top", (dw, 0.05, 0.04), (dw / 2, DOOR_H - 0.025, 0)),
                      ("Bottom", (dw, 0.08, 0.04), (dw / 2, 0.04, 0)),
                      ("Left", (0.04, DOOR_H, 0.04), (0.02, DOOR_H / 2, 0)),
                      ("Right", (0.04, DOOR_H, 0.04), (dw - 0.02, DOOR_H / 2, 0))]:
    b.mesh(nm, door, b.box(f"pdoor_{nm.lower()}", brass, size), pos=pos)
b.mesh("Handle", door, b.sub("pdoor_handle", "SphereMesh", material=E("mat_brass_dark"), radius=0.03, height=0.06),
       pos=(dw - 0.09, 1.0, 0.04))
b.mesh("Lock", door, b.box("pdoor_lock", E("mat_brass_dark"), (0.08, 0.14, 0.03)), pos=(dw - 0.09, 1.0, -0.03))
dbody = b.N("Body", "StaticBody3D", door, collision_layer=1, collision_mask=0, **{"metadata/clear_glass": "true"})
b.N("Shape", "CollisionShape3D", dbody, position=(dw / 2, DOOR_H / 2, 0),
    shape=S(b.boxshape("pdoor_shape", (dw, DOOR_H, 0.05))))
b.N("PartitionGate", "Node3D", P, position=((DOOR[0] + DOOR[1]) / 2, 1.0, 0), script=E("flag_gate"),
    flags=Raw('Array[StringName]([&"keypad_open"])'), result_flag=sn("partition_open"), open_in_solo="true")

# The pass-through hatch: a brass box through the glass with a tray each side.
HB = b.N("PassHatch", "Node3D", P, position=(HATCH_X, 1.0, 0))
b.mesh("Frame", HB, b.box("hatch_frame", brass, (0.44, 0.34, 0.1)), pos=(0, 0.17, 0))
b.mesh("Hole", HB, b.box("hatch_hole", E("mat_void"), (0.36, 0.26, 0.102)), pos=(0, 0.17, 0))
b.mesh("Flap", HB, b.box("hatch_flap", glass, (0.36, 0.26, 0.01)), pos=(0, 0.17, 0))
b.label("Plate", HB, "PASS", (0, 0.37, 0.051), px=0.0004, fs=40, color=(0.25, 0.18, 0.08, 1))
b.label("PlateBack", HB, "PASS", (0, 0.37, -0.051), px=0.0004, fs=40, color=(0.25, 0.18, 0.08, 1), rot=(0, 180, 0))
for side, sz, other in (("South", 1, "../North"), ("North", -1, "../South")):
    s = b.N(side, "Node3D", HB, position=(0, 0, sz * 0.2), rotation_degrees=(0, 0 if sz > 0 else 180, 0),
            script=E("pass_hatch"), other=Raw(f'NodePath("{other}")'))
    b.mesh("Tray", s, b.box("hatch_tray", brass, (0.44, 0.02, 0.3)), pos=(0, -0.01, -0.05))
    b.mesh("Lip", s, b.box("hatch_lip", brass, (0.44, 0.05, 0.015)), pos=(0, 0.015, 0.095))
    b.N("Anchor", "Node3D", s, position=(0, 0.01, -0.03))
    b.hitbox(s, b.boxshape("hatch_hit", (0.44, 0.34, 0.08)), pos=(0, 0.17, -0.16))
for i, side in enumerate((1, -1)):
    b.hitbox(HB, b.boxshape("hatch_tray_block", (0.44, 0.04, 0.32)), pos=(0, -0.01, side * 0.15), layer=1,
             name=f"TrayBody{i}")

# ---------------------------------------------------------------- hint
b.N("Partition", "Node", "Hints", script=E("8"), title=q("The glass partition"), done_flag=sn("partition_open"),
    tiers=psa([
        "A glass wall splits the room in two and its door is locked: for now you work through the glass, "
        "calling to each other.",
        "The brass hatch in the glass passes things across: hold an item and use the hatch, and it waits on "
        "the tray on the other side.",
        "The partition door opens with the wall safe on the observatory side: the code comes from the "
        "telescope and the star chart on the workshop side."]),
    spot=Raw('NodePath("../../Partition/PassHatch")'))

t = b.apply(t)
open(PATH, "w").write(t)
print("gadget room: inner x", X0, "..", X1, "partition at z", PZ)
