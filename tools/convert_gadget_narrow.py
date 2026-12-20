#!/usr/bin/env python3
"""One-off: the Gadget Room becomes a smaller single room (docs/LAYOUT_PLAN.md). Its west
wall comes in 0.4 m and its east wall 0.2 m (7.0 -> 6.4 m wide), the things on those walls move with
them, and a few props move out of the middle. (A glass partition that once split the room in two was
dropped after a playtest: solo it did nothing, and in co-op it locked each player into one half.)

    python3 tools/convert_gadget_narrow.py

Node names stay the same (saves key on them)."""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Raw, S, Builder, psa, q, set_prop, sn  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
PATH = os.path.join(ROOT, "scenes", "levels", "gadget_room.tscn")

t = open(PATH).read()
assert "Spawn1" in t and "(-0.2, 0, 1.9)" not in t, "already converted"
b = Builder()

WEST, EAST = 0.4, -0.2          # how far the west and east sides move along x
X0, X1 = -3.5 + WEST, 3.5 + EAST  # inner walls: -2.7 .. 3.0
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

# Clear of the middle of the room: the side table with the calling card, the rug; the books off the bench.
shift("CallingCard", 0.0, dz=0.9)
shift("SideTable", 0.0, "Decor", dz=0.9)
place("Rug", (0.2, 0.002, 1.35), "Decor")
place("BookPile", (1.35, 0, 2.7), "Decor")
place("Chandelier", (0.0, 2.15, 1.3), "Decor")
h = hdr_of("ReflectionProbe")
setv(h, "position", (cx, 1.5, 0))
setv(h, "size", (w + 0.1, 3.1, 6.1))
# Player 1 starts clear of the workbench (it moved in with the west wall); player 2 by the
# safe and the signal buttons.
setv('[node name="Spawn1" type="Marker3D" parent="Spawns"]', "position", (-0.2, 0, 1.9))
setv('[node name="Spawn2" type="Marker3D" parent="Spawns"]', "position", (0.9, 0, -1.0))

t = b.apply(t)
open(PATH, "w").write(t)
print("gadget room: inner x", X0, "..", X1)
