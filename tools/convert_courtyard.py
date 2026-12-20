#!/usr/bin/env python3
"""One-off: the Greenhouse becomes the Courtyard (docs/LAYOUT_PLAN.md). The glasshouse stays where
it is and a walled garden opens south of it: you come in through the iron gate. The pond and the
fountain move outdoors, the potting bench and planting plan move into a new potting shed opened by
turning three garden gnomes, and a hedge maze (seen from a gazebo on a raised deck) hides the key to
the pump house, which is now locked.

    python3 tools/convert_courtyard.py

Node names of the puzzles that move stay the same (saves key on them)."""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Raw, S, Builder, psa, q, remove_path, set_prop, sn  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
PATH = os.path.join(ROOT, "scenes", "levels", "greenhouse.tscn")
TEX = os.path.join(ROOT, "assets", "textures", "generated", "maze_plan.png")
FONTS = os.path.join(ROOT, "assets", "fonts")

t = open(PATH).read()
assert "swivel_set" not in t, "already converted"
b = Builder()

# ---------------------------------------------------------------- the garden's plan (metres)
# The glasshouse spans x -4.7..4.7, z -4.2..4.2. The garden: x -11..11, z 4.2..21, gate at z 21.
GX0, GX1, GZ0, GZ1 = -11.0, 11.0, 4.2, 21.0
POND = (-6.5, 11.0)
FOUNTAIN = (0.0, 12.0)
GLASS_DOOR = (-2.6, 4.1)
SHED = (-10.6, -7.4, 15.5, 18.5)  # x0, x1, z0, z1; door on the east wall at z 16.5..17.5
DECK = (6.5, 10.5, 15.8, 21.0)    # the gazebo's raised deck, 2.2 m up
DECK_H = 2.2
RAMP = (1.5, 6.5, 15.8, 17.0)     # rises west to east onto the deck
MAZE_X0, MAZE_Z0, CELL, N = 3.0, 7.0, 1.4, 5
MAZE_ENTRY = 1                    # column of the gap in the maze's south side
HEDGE_H, HEDGE_T = 1.9, 0.35


def maze(seed):
    """A perfect 5x5 maze: walls[(r, c)] = set of open sides. Returns open sides per cell."""
    rnd = random.Random(seed)
    opened = {(r, c): set() for r in range(N) for c in range(N)}
    seen, stack = {(N - 1, MAZE_ENTRY)}, [(N - 1, MAZE_ENTRY)]
    dirs = {"N": (-1, 0), "S": (1, 0), "W": (0, -1), "E": (0, 1)}
    back = {"N": "S", "S": "N", "W": "E", "E": "W"}
    while stack:
        r, c = stack[-1]
        nxt = [(d, (r + dr, c + dc)) for d, (dr, dc) in dirs.items()
               if 0 <= r + dr < N and 0 <= c + dc < N and (r + dr, c + dc) not in seen]
        if not nxt:
            stack.pop()
            continue
        d, cell = rnd.choice(nxt)
        opened[(r, c)].add(d)
        opened[cell].add(back[d])
        seen.add(cell)
        stack.append(cell)
    return opened


def path_len(opened, start, goal):
    dirs = {"N": (-1, 0), "S": (1, 0), "W": (0, -1), "E": (0, 1)}
    dist, todo = {start: 0}, [start]
    while todo:
        cur = todo.pop(0)
        for d in opened[cur]:
            dr, dc = dirs[d]
            n = (cur[0] + dr, cur[1] + dc)
            if n not in dist:
                dist[n] = dist[cur] + 1
                todo.append(n)
    return dist[goal], len([c for c in opened if len(opened[c]) == 1])


# Among the first few hundred seeds: a walk of 11-15 cells to the middle and as many dead ends as possible.
def _score(seed):
    walk, dead = path_len(maze(seed), (N - 1, MAZE_ENTRY), (2, 2))
    return (walk >= 11 and walk <= 15, dead, walk)


best = max(range(400), key=_score)
OPEN = maze(best)
assert path_len(OPEN, (N - 1, MAZE_ENTRY), (2, 2))[0] >= 10, "maze too easy"


def cell_xz(r, c):
    return MAZE_X0 + (c + 0.5) * CELL, MAZE_Z0 + (r + 0.5) * CELL


def hedge_segments():
    """Wall runs as (x0, z0, x1, z1), merged along rows and columns."""
    segs = []
    for k in range(N + 1):  # boundaries between rows k-1 and k (z lines)
        run = None
        for c in range(N + 1):
            wall = False
            if c < N:
                if k == 0:
                    wall = True
                elif k == N:
                    wall = c != MAZE_ENTRY
                else:
                    wall = "S" not in OPEN[(k - 1, c)]
            if wall and run is None:
                run = c
            if not wall and run is not None:
                segs.append((MAZE_X0 + run * CELL, MAZE_Z0 + k * CELL, MAZE_X0 + c * CELL, MAZE_Z0 + k * CELL))
                run = None
    for k in range(N + 1):  # boundaries between columns k-1 and k (x lines)
        run = None
        for r in range(N + 1):
            wall = False
            if r < N:
                wall = k in (0, N) or "E" not in OPEN[(r, k - 1)]
            if wall and run is None:
                run = r
            if not wall and run is not None:
                segs.append((MAZE_X0 + k * CELL, MAZE_Z0 + run * CELL, MAZE_X0 + k * CELL, MAZE_Z0 + r * CELL))
                run = None
    return segs


# ---------------------------------------------------------------- the maze plan texture
def maze_plan():
    w = h = 900
    img = Image.new("RGB", (w, h), (232, 218, 182))
    d = ImageDraw.Draw(img)
    rnd = random.Random(3)
    for _ in range(2500):  # paper grain
        x, y = rnd.randrange(w), rnd.randrange(h)
        d.point((x, y), fill=(214, 198, 160))
    title = ImageFont.truetype(os.path.join(FONTS, "LibreBaskerville-Regular.ttf"), 46)
    hand = ImageFont.truetype(os.path.join(FONTS, "NothingYouCouldDo-Regular.ttf"), 40)
    d.text((w / 2, 70), "The Yew Maze", font=title, fill=(60, 40, 20), anchor="mm")
    ox, oy, s = 130, 140, 128
    green = (58, 96, 46)
    for (x0, z0, x1, z1) in hedge_segments():
        a = (ox + (x0 - MAZE_X0) / CELL * s, oy + (z0 - MAZE_Z0) / CELL * s)
        bb = (ox + (x1 - MAZE_X0) / CELL * s, oy + (z1 - MAZE_Z0) / CELL * s)
        d.line([a, bb], fill=green, width=22)
        for p in (a, bb):
            d.ellipse([p[0] - 11, p[1] - 11, p[0] + 11, p[1] + 11], fill=green)
    cx, cy = ox + 2.5 * s, oy + 2.5 * s
    d.ellipse([cx - 26, cy - 26, cx + 26, cy + 26], outline=(150, 110, 40), width=6)
    d.text((cx, cy + 50), "cherub", font=hand, fill=(90, 60, 30), anchor="mm")
    ex = ox + (MAZE_ENTRY + 0.5) * s
    d.polygon([(ex, oy + 5 * s + 20), (ex - 22, oy + 5 * s + 60), (ex + 22, oy + 5 * s + 60)], fill=(150, 60, 40))
    d.text((ex + 36, oy + 5 * s + 44), "in", font=hand, fill=(150, 60, 40), anchor="lm")
    d.text((w - 60, h - 30), "Seen from the gazebo.  — W.", font=hand, fill=(90, 60, 30), anchor="rs")
    return img


maze_plan().save(TEX)

# ---------------------------------------------------------------- resources
b.ext("Script", "res://scripts/puzzles/swivel.gd", "swivel")
b.ext("Script", "res://scripts/puzzles/swivel_set.gd", "swivel_set")
b.ext("Resource", "res://items/pump_key.tres", "it_pump_key")
b.ext("Texture2D", "res://assets/textures/generated/maze_plan.png", "tex_maze_plan")
b.ext("Material", "res://materials/hedge.tres", "mat_hedge")

gravel = b.sub("gravel_mat", "StandardMaterial3D", albedo_color=(0.74, 0.67, 0.55, 1), roughness=1.0)
iron_mat = E("mat_iron_painted")


def solid(name, parent, size, pos, mat, rot=None, layer=1):
    """A box you can see and bump into."""
    sid = b.box(f"{name}_mesh", mat, size)
    path = b.N(name, "Node3D", parent, position=pos, **({"rotation_degrees": rot} if rot else {}))
    b.mesh("Mesh", path, sid)
    b.hitbox(path, b.boxshape(f"{name}_shape", size), layer=layer, name="Body")
    return path


C = b.N("Courtyard", "Node3D")

# The ground under the garden (the lawn mesh already stretches far out of sight).
b.hitbox(C, b.boxshape("yard_ground", (GX1 - GX0 + 0.4, 0.2, GZ1 - GZ0 + 0.4)),
         pos=((GX0 + GX1) / 2, -0.1, (GZ0 + GZ1) / 2), layer=1, name="Ground")

# Garden walls: brick, 2.4 m, with stone coping. The north wall meets the glasshouse's corners.
WALL_H, WALL_T = 2.4, 0.4
W = b.N("Walls", "Node3D", C)
walls = [("West", (WALL_T, WALL_H, GZ1 - GZ0 + WALL_T), (GX0 - WALL_T / 2, WALL_H / 2, (GZ0 + GZ1) / 2)),
         ("East", (WALL_T, WALL_H, GZ1 - GZ0 + WALL_T), (GX1 + WALL_T / 2, WALL_H / 2, (GZ0 + GZ1) / 2)),
         ("SouthW", (GX1 - 1.0 + WALL_T, WALL_H, WALL_T), ((GX0 - 1.0) / 2 - WALL_T / 4, WALL_H / 2, GZ1 + WALL_T / 2)),
         ("SouthE", (GX1 - 1.0 + WALL_T, WALL_H, WALL_T), ((GX1 + 1.0) / 2 + WALL_T / 4, WALL_H / 2, GZ1 + WALL_T / 2)),
         ("NorthW", (-4.7 - GX0, WALL_H, WALL_T), ((GX0 - 4.7) / 2, WALL_H / 2, GZ0)),
         ("NorthE", (GX1 - 4.7, WALL_H, WALL_T), ((GX1 + 4.7) / 2, WALL_H / 2, GZ0))]
for nm, size, pos in walls:
    solid(nm, W, size, pos, E("mat_brick"))
    b.mesh(f"{nm}Coping", W, b.box(f"coping_{nm}", E("mat_stone"), (size[0] + 0.08, 0.08, size[2] + 0.08)),
           pos=(pos[0], WALL_H + 0.04, pos[2]))
# Gate piers and the iron gate you came in by (shut behind you).
for nm, x in (("PierW", -1.2), ("PierE", 1.2)):
    solid(nm, W, (0.5, 2.8, 0.6), (x, 1.4, GZ1 + WALL_T / 2), E("mat_brick"))
    b.mesh(f"{nm}Cap", W, b.sub("pier_cap", "SphereMesh", material=E("mat_stone"), radius=0.2, height=0.4),
           pos=(x, 3.0, GZ1 + WALL_T / 2))
gate = b.N("Gate", "Node3D", C, position=(0, 0, GZ1 + 0.1))
bar = b.cyl("gate_bar_c", iron_mat, 0.018, 2.0, seg=8)
for i in range(13):
    x = -0.9 + i * 0.15
    b.mesh(f"Bar{i}", gate, bar, pos=(x, 1.0 + 0.12 * math.cos(x * 1.8), 0))
for nm, y in (("RailLow", 0.25), ("RailHigh", 1.7)):
    b.mesh(nm, gate, b.box("gate_rail_c", iron_mat, (1.9, 0.05, 0.04)), pos=(0, y, 0))
b.hitbox(gate, b.boxshape("gate_shape", (1.9, 2.2, 0.12)), pos=(0, 1.1, 0), layer=1, name="Body")

# Gravel paths: gate to fountain to glasshouse door, with branches to the pond, maze, shed and deck.
P = b.N("Paths", "Node3D", C)
paths = [((0, 13.6), (0, GZ1)), ((0, 6.2), (0, 10.4)), ((-2.6, 6.2), (0, 6.2)), ((-2.6, 4.3), (-2.6, 6.2)),
         ((-5.0, 12.0), (-1.6, 12.0)), ((0, 15.0), (MAZE_X0 + (MAZE_ENTRY + 0.5) * CELL, 15.0)),
         ((MAZE_X0 + (MAZE_ENTRY + 0.5) * CELL, 14.0), (MAZE_X0 + (MAZE_ENTRY + 0.5) * CELL, 15.0)),
         ((SHED[1], 17.0), (0, 17.0))]
for i, ((x0, z0), (x1, z1)) in enumerate(paths):
    wdt = 1.4
    sx, sz = (abs(x1 - x0) + wdt, abs(z1 - z0) + wdt)
    b.mesh(f"Path{i}", P, b.box(f"path_{i}", S(gravel), (sx, 0.02, sz)), pos=((x0 + x1) / 2, 0.0, (z0 + z1) / 2))
b.mesh("FountainRing", P, b.cyl("fountain_ring", S(gravel), 1.9, 0.02, seg=40), pos=(FOUNTAIN[0], 0.0, FOUNTAIN[1]))

# ---------------------------------------------------------------- the potting shed
sx0, sx1, sz0, sz1 = SHED
SH = b.N("Shed", "Node3D", C)
wood = E("mat_wood_world")
SHED_H, ST = 2.3, 0.12
solid("WallW", SH, (ST, SHED_H, sz1 - sz0), (sx0, SHED_H / 2, (sz0 + sz1) / 2), wood)
solid("WallN", SH, (sx1 - sx0, SHED_H, ST), ((sx0 + sx1) / 2, SHED_H / 2, sz0), wood)
solid("WallS", SH, (sx1 - sx0, SHED_H, ST), ((sx0 + sx1) / 2, SHED_H / 2, sz1), wood)
solid("WallE_N", SH, (ST, SHED_H, 16.5 - sz0), (sx1, SHED_H / 2, (sz0 + 16.5) / 2), wood)
solid("WallE_S", SH, (ST, SHED_H, sz1 - 17.5), (sx1, SHED_H / 2, (17.5 + sz1) / 2), wood)
solid("Lintel", SH, (ST, SHED_H - 2.1, 1.0), (sx1, 2.1 + (SHED_H - 2.1) / 2, 17.0), wood)
roof_len = (sx1 - sx0) / 2 / math.cos(math.radians(25)) + 0.3
for nm, side in (("RoofW", -1), ("RoofE", 1)):
    b.mesh(nm, SH, b.box("shed_roof", E("mat_wood"), (roof_len, 0.06, sz1 - sz0 + 0.5)),
           pos=((sx0 + sx1) / 2 + side * (sx1 - sx0) / 4, SHED_H + 0.35, (sz0 + sz1) / 2), rot=(0, 0, -side * 25))
b.N("ShedLight", "OmniLight3D", SH, position=((sx0 + sx1) / 2, 2.0, 17.0), light_color=(1, 0.86, 0.64, 1),
    light_energy=1.2, omni_range=3.5, shadow_enabled=False)
# The door: hinged at its north edge, swings out once the gnomes are minded.
door = b.N("ShedDoor", "Node3D", C, position=(sx1 + 0.02, 0, 16.5), script=E("mover"), flag=sn("gnomes_minded"),
           rotate_by_degrees=(0, 100, 0), duration=1.2, delay=0.6, sfx=sn("door"))
b.mesh("Leaf", door, b.box("shed_door_leaf", E("mat_wood"), (0.05, 2.08, 0.98)), pos=(0, 1.04, 0.5))
for k, y in enumerate((0.4, 1.7)):
    b.mesh(f"Brace{k}", door, b.box("shed_door_brace", E("mat_wood_polished"), (0.03, 0.1, 0.9)),
           pos=(0.04, y, 0.5))
b.mesh("Latch", door, b.box("shed_latch", iron_mat, (0.03, 0.05, 0.14)), pos=(0.05, 1.05, 0.88))
b.hitbox(door, b.boxshape("shed_door_shape", (0.06, 2.08, 0.98)), pos=(0, 1.04, 0.5), layer=1, name="Body")
# The rhyme on a board beside the door.
RHYME = ("Shed's locked till my gnomes are minded:\n"
         "the Fisher keeps watch on his pond,\n"
         "the Reader looks up to the gazebo,\n"
         "and Sleepy faces home, the warm glasshouse.\n— W.")
sign = b.N("GnomeRhyme", "Node3D", C, position=(sx1 + 0.08, 1.45, 15.95), rotation_degrees=(0, 90, 0),
           script=E("inspectable"), view_offset=(0, 0, 0.6), prompt=q("Read the sign"),
           clue_title=q("The gnome rhyme"), clue_text=q(RHYME.replace("\n", " ")))
b.mesh("Board", sign, b.box("rhyme_board", E("mat_wood"), (0.6, 0.38, 0.03)), pos=(0, 0, 0.015))
b.label("Text", sign, RHYME, (0, 0, 0.032), px=0.00045, font="font_hand", fs=40, color=(0.98, 0.94, 0.84, 1))
b.hitbox(sign, b.boxshape("rhyme_shape", (0.6, 0.38, 0.04)), pos=(0, 0, 0.015), layer=3, name="Shell")

# ---------------------------------------------------------------- the gnomes
G = b.N("Gnomes", "Node3D", C, script=E("swivel_set"), solved_flag=sn("gnomes_minded"))
skin = b.sub("gnome_skin", "StandardMaterial3D", albedo_color=(0.96, 0.76, 0.62, 1), roughness=0.6)
beard = b.sub("gnome_beard", "StandardMaterial3D", albedo_color=(0.97, 0.97, 0.95, 1), roughness=0.8)
dark = b.sub("gnome_dark", "StandardMaterial3D", albedo_color=(0.12, 0.08, 0.06, 1), roughness=0.5)
plinth = b.cyl("gnome_plinth", E("mat_stone"), 0.26, 0.35, seg=20, r2=0.3)
plinth_shape = b.sub("gnome_plinth_shape", "CylinderShape3D", radius=0.3, height=0.35)
gnome_hit = b.boxshape("gnome_hit", (0.5, 0.75, 0.5))


def target_step(at, look_at):
    ang = math.degrees(math.atan2(look_at[0] - at[0], look_at[1] - at[1]))
    return round(ang / 45.0) % 8


GNOMES = [  # name, where, faces, coat colour, start step, label
    ("Fisher", (-3.4, 15.6), POND, (0.2, 0.42, 0.8, 1), 1, "THE FISHER"),
    ("Reader", (-2.4, 18.6), ((DECK[0] + DECK[1]) / 2, 18.6), (0.3, 0.62, 0.3, 1), 6, "THE READER"),
    ("Sleepy", (-4.2, 6.6), GLASS_DOOR, (0.55, 0.3, 0.7, 1), 0, "SLEEPY"),
]
for nm, (x, z), look, coat_c, start, plate in GNOMES:
    tgt = target_step((x, z), look)
    assert tgt != start
    coat = b.sub(f"coat_{nm}", "StandardMaterial3D", albedo_color=coat_c, roughness=0.6)
    hat = b.sub(f"hat_{nm}", "StandardMaterial3D", albedo_color=(0.85, 0.16, 0.12, 1), roughness=0.5)
    g = b.N(nm, "Node3D", G, position=(x, 0, z), script=E("swivel"), target=tgt, step=start,
            prompt=q(f"Turn {plate.title().replace('The ', 'the ')}"))
    b.mesh("Plinth", g, plinth, pos=(0, 0.175, 0))
    b.label("Name", g, plate, (0, 0.2, 0.29), px=0.0006, fs=48, color=(0.25, 0.2, 0.15, 1))
    body = b.N("Body", "StaticBody3D", g, collision_layer=1, collision_mask=0)
    b.N("Shape", "CollisionShape3D", body, position=(0, 0.175, 0), shape=S(plinth_shape))
    tn = b.N("Turn", "Node3D", g, position=(0, 0.35, 0))
    b.mesh("Coat", tn, b.cyl(f"gnome_coat_{nm}", S(coat), 0.1, 0.3, seg=16, r2=0.17), pos=(0, 0.15, 0))
    b.mesh("Belt", tn, b.cyl("gnome_belt", S(dark), 0.142, 0.03, seg=16), pos=(0, 0.13, 0))
    b.mesh("Head", tn, b.sub("gnome_head", "SphereMesh", material=S(skin), radius=0.09, height=0.18),
           pos=(0, 0.37, 0))
    b.mesh("Nose", tn, b.sub("gnome_nose", "SphereMesh", material=S(skin), radius=0.032, height=0.064),
           pos=(0, 0.36, 0.085))
    b.mesh("Beard", tn, b.cyl("gnome_beard_c", S(beard), 0.0, 0.2, seg=12, r2=0.085), pos=(0, 0.25, 0.05),
           rot=(180, 0, 0))
    if nm == "Sleepy":  # a droopy nightcap, eyes shut
        b.mesh("Hat", tn, b.cyl(f"gnome_hat_{nm}", S(hat), 0.0, 0.3, seg=14, r2=0.09), pos=(0, 0.5, -0.07),
               rot=(-50, 0, 0))
        b.mesh("Pompom", tn, b.sub("gnome_pompom", "SphereMesh", material=S(beard), radius=0.035, height=0.07),
               pos=(0, 0.55, -0.22))
        for k, ex in enumerate((-0.035, 0.035)):
            b.mesh(f"Eye{k}", tn, b.box("gnome_eye_shut", S(dark), (0.03, 0.006, 0.01)), pos=(ex, 0.395, 0.083))
    else:
        b.mesh("Hat", tn, b.cyl(f"gnome_hat_{nm}", S(hat), 0.0, 0.28, seg=14, r2=0.095), pos=(0, 0.55, 0))
        for k, ex in enumerate((-0.035, 0.035)):
            b.mesh(f"Eye{k}", tn, b.sub("gnome_eye", "SphereMesh", material=S(dark), radius=0.012, height=0.024),
                   pos=(ex, 0.395, 0.08))
    if nm == "Fisher":  # a rod held out in front, its line dangling
        b.mesh("Rod", tn, b.cyl("gnome_rod", S(dark), 0.005, 0.6, seg=6, r2=0.009), pos=(0.1, 0.32, 0.25),
               rot=(65, 0, 0))
        b.mesh("Line", tn, b.cyl("gnome_line", S(beard), 0.0015, 0.3, seg=4), pos=(0.1, 0.3, 0.52))
    if nm == "Reader":  # an open book held up to the face
        book = b.sub("gnome_book", "StandardMaterial3D", albedo_color=(0.6, 0.12, 0.1, 1), roughness=0.6)
        for k, side in enumerate((-1, 1)):
            b.mesh(f"Page{k}", tn, b.box("gnome_page", E("mat_paper"), (0.08, 0.1, 0.01)),
                   pos=(side * 0.042, 0.3, 0.16), rot=(-20, side * -18, 0))
        b.mesh("Cover", tn, b.box("gnome_cover", S(book), (0.18, 0.11, 0.008)), pos=(0, 0.3, 0.15),
               rot=(-20, 0, 0))
    b.hitbox(g, gnome_hit, pos=(0, 0.72, 0))

# ---------------------------------------------------------------- the hedge maze
M = b.N("HedgeMaze", "Node3D", C)
for i, (x0, z0, x1, z1) in enumerate(hedge_segments()):
    lx, lz = abs(x1 - x0) + HEDGE_T, abs(z1 - z0) + HEDGE_T
    path = b.N(f"Hedge{i}", "Node3D", M, position=((x0 + x1) / 2, HEDGE_H / 2, (z0 + z1) / 2))
    b.mesh("Mesh", path, b.sub(f"maze_hedge_{i}", "ArrayMesh", script=E("bevel"), material=E("mat_hedge"),
                                size=(lx, HEDGE_H, lz), bevel=0.08))
    b.hitbox(path, b.boxshape(f"maze_hedge_shape_{i}", (lx, HEDGE_H, lz)), layer=1, name="Body")
cx, cz = cell_xz(2, 2)
# Which way the cherub faces: toward the cell the path arrives from.
dirs = {"N": (0, -1), "S": (0, 1), "W": (-1, 0), "E": (1, 0)}
come = next(iter(OPEN[(2, 2)]))
face_yaw = math.degrees(math.atan2(dirs[come][0], dirs[come][1]))
ch = b.N("Cherub", "Node3D", M, position=(cx, 0, cz), rotation_degrees=(0, face_yaw, 0))
marble = b.sub("cherub_marble", "StandardMaterial3D", albedo_color=(0.9, 0.9, 0.86, 1), roughness=0.4)
b.mesh("Pedestal", ch, b.cyl("cherub_pedestal", E("mat_stone"), 0.22, 0.8, seg=16, r2=0.27), pos=(0, 0.4, 0))
b.mesh("Body", ch, b.sub("cherub_body", "SphereMesh", material=S(marble), radius=0.15, height=0.34), pos=(0, 0.98, 0))
b.mesh("Head", ch, b.sub("cherub_head", "SphereMesh", material=S(marble), radius=0.1, height=0.2), pos=(0, 1.24, 0))
for k, side in enumerate((-1, 1)):
    b.mesh(f"Wing{k}", ch, b.sub("cherub_wing", "SphereMesh", material=S(marble), radius=0.12, height=0.24),
           pos=(side * 0.13, 1.06, -0.1), rot=(0, side * 30, side * 20), scale=(0.35, 1.0, 0.7))
    b.mesh(f"Arm{k}", ch, b.cyl("cherub_arm", S(marble), 0.03, 0.18, seg=8), pos=(side * 0.07, 1.0, 0.2),
           rot=(80, 0, -side * 15), scale=(1, 1.6, 1))
b.hitbox(ch, b.sub("cherub_shape", "CylinderShape3D", radius=0.27, height=1.3), pos=(0, 0.65, 0), layer=1,
         name="Solid")
b.N("PumpKey", "Node3D", ch, position=(0, 1.0, 0.33), rotation_degrees=(0, 90, 0), script=E("pickup"),
    item=E("it_pump_key"), pick_radius=0.09)

# ---------------------------------------------------------------- the gazebo on its deck
dx0, dx1, dz0, dz1 = DECK
GZ = b.N("Gazebo", "Node3D", C)
solid("Mound", GZ, (dx1 - dx0, DECK_H, dz1 - dz0), ((dx0 + dx1) / 2, DECK_H / 2, (dz0 + dz1) / 2), E("mat_brick"))
b.mesh("Planks", GZ, b.box("deck_planks", E("mat_wood_world"), (dx1 - dx0, 0.04, dz1 - dz0)),
       pos=((dx0 + dx1) / 2, DECK_H + 0.01, (dz0 + dz1) / 2))
# The ramp: a thick slab tilted so its top runs from the path up onto the deck.
rx0, rx1, rz0, rz1 = RAMP
ang = math.atan2(DECK_H, rx1 - rx0)
length = math.hypot(rx1 - rx0, DECK_H) + 0.3
cxr = (rx0 + rx1) / 2 + 0.5 * math.sin(ang)
cyr = DECK_H / 2 - 0.5 * math.cos(ang)
solid("Ramp", GZ, (length, 1.0, rz1 - rz0), (round(cxr, 4), round(cyr, 4), (rz0 + rz1) / 2), E("mat_wood_world"),
      rot=(0, 0, round(math.degrees(ang), 3)))
# Railings round the deck (the ramp comes up on the west side's north end).
rail = E("mat_wood_polished")
RH = DECK_H + 0.85
for nm, size, pos in (("RailN", (dx1 - dx0, 0.06, 0.06), ((dx0 + dx1) / 2, RH, dz0 + 0.03)),
                      ("RailW", (0.06, 0.06, dz1 - rz1), (dx0 + 0.03, RH, (rz1 + dz1) / 2)),
                      ("RailE", (0.06, 0.06, dz1 - dz0), (dx1 - 0.03, RH, (dz0 + dz1) / 2))):
    b.mesh(nm, GZ, b.box(f"deck_{nm}", rail, size), pos=pos)
    tall = (size[0], 1.0, size[2])
    b.hitbox(GZ, b.boxshape(f"deck_{nm}_shape", tall), pos=(pos[0], DECK_H + 0.5, pos[2]), layer=1, name=f"{nm}Body")
for i, (px, pz) in enumerate([(dx0 + 0.03, dz0 + 0.03), (dx1 - 0.03, dz0 + 0.03), (dx0 + 0.03, rz1),
                              (dx0 + 0.03, dz1 - 0.03), (dx1 - 0.03, dz1 - 0.03), ((dx0 + dx1) / 2, dz0 + 0.03)]):
    b.mesh(f"Baluster{i}", GZ, b.box("deck_baluster", rail, (0.07, 0.85, 0.07)), pos=(px, DECK_H + 0.425, pz))
# Posts and a pointed roof over the middle of the deck.
for i, (px, pz) in enumerate([(dx0 + 0.6, dz0 + 0.6), (dx1 - 0.6, dz0 + 0.6), (dx0 + 0.6, dz1 - 0.6),
                              (dx1 - 0.6, dz1 - 0.6)]):
    b.mesh(f"Post{i}", GZ, b.cyl("gazebo_post", E("mat_wood_polished"), 0.06, 2.5, seg=10),
           pos=(px, DECK_H + 1.25, pz))
    b.hitbox(GZ, b.sub("gazebo_post_shape", "CylinderShape3D", radius=0.07, height=2.5),
             pos=(px, DECK_H + 1.25, pz), layer=1, name=f"Post{i}Body")
roof_mat = b.sub("gazebo_roof_mat", "StandardMaterial3D", albedo_color=(0.42, 0.55, 0.5, 1), roughness=0.5,
                 metallic=0.3)
b.mesh("Roof", GZ, b.cyl("gazebo_roof", S(roof_mat), 0.0, 1.2, seg=4, r2=3.3),
       pos=((dx0 + dx1) / 2, DECK_H + 3.1, (dz0 + dz1) / 2), rot=(0, 45, 0), scale=(0.95, 1, 1.15))
b.mesh("Finial", GZ, b.sub("gazebo_finial", "SphereMesh", material=E("mat_brass"), radius=0.1, height=0.2),
       pos=((dx0 + dx1) / 2, DECK_H + 3.75, (dz0 + dz1) / 2))
# Whitlock's plan of the maze on the garden wall behind the deck.
PL = b.N("MazePlan", "Node3D", C, position=((dx0 + dx1) / 2, DECK_H + 1.5, dz1 - 0.04), rotation_degrees=(0, 180, 0),
         script=E("inspectable"), view_offset=(0, 0, 0.75), prompt=q("Look at the plan"),
         clue_title=q("The yew maze"),
         clue_text=q("Whitlock's plan of the hedge maze, pinned up in the gazebo: five rows of five, the way in at "
                     "the bottom, a cherub in the middle."))
b.mesh("Board", PL, b.box("maze_plan_board", E("mat_wood"), (0.78, 0.78, 0.03)), pos=(0, 0, 0.015))
b.mesh("Face", PL, b.sub("maze_plan_quad", "QuadMesh",
                         material=S(b.sub("maze_plan_mat", "StandardMaterial3D", albedo_texture=E("tex_maze_plan"),
                                          roughness=0.8)), size=(0.7, 0.7)), pos=(0, 0, 0.031))
b.hitbox(PL, b.boxshape("maze_plan_shape", (0.78, 0.78, 0.04)), pos=(0, 0, 0.015), layer=3, name="Shell")

# ---------------------------------------------------------------- the pump house is locked now
t = set_prop(t, '[node name="PumpGate" type="Node3D" parent="."]', "rotation_degrees", "Vector3(0, 0, 0)")
t = set_prop(t, '[node name="PumpGate" type="Node3D" parent="."]', "script", 'ExtResource("mover")')
t = set_prop(t, '[node name="PumpGate" type="Node3D" parent="."]', "flag", '&"pump_unlocked"')
t = set_prop(t, '[node name="PumpGate" type="Node3D" parent="."]', "rotate_by_degrees", "Vector3(0, 100, 0)")
t = set_prop(t, '[node name="PumpGate" type="Node3D" parent="."]', "duration", "1.0")
t = set_prop(t, '[node name="PumpGate" type="Node3D" parent="."]', "sfx", '&"door"')
lock = b.N("PumpLock", "Node3D", position=(2.08, 1.05, 1.86), rotation_degrees=(0, -90, 0), script=E("socket"),
           accepts=sn("pump_key"), filled_flag=sn("pump_unlocked"),
           empty_hint=q("A padlocked gate: the pump house"), prompt=q("Unlock the gate"),
           require_inspect="false")
b.mesh("Plate", lock, b.box("pump_lock_plate", E("mat_brass_dark"), (0.1, 0.16, 0.02)), pos=(0, 0, 0.01))
b.mesh("Hole", lock, b.box("pump_lock_hole", E("mat_void"), (0.014, 0.04, 0.004)), pos=(0, -0.02, 0.021))
b.N("Anchor", "Node3D", lock, position=(0, -0.02, 0.06), rotation_degrees=(0, 90, 0))
b.hitbox(lock, b.boxshape("pump_lock_shape", (0.2, 0.25, 0.1)), pos=(0, 0, 0.03))

# ---------------------------------------------------------------- move things outdoors / into the shed
MOVES = {}
for n in ("Pond", "PondBed", "PondWater", "PruningShears", "JadeFrog", "SluicePlaque", "StoneSouth", "StoneNorth",
          "Sluice", "LilyLabel"):
    MOVES[n] = (POND[0] + 2.9, 0, POND[1] + 0.6)
for n in ("Fountain", "FountainWater", "IronFlower", "FeedPipe"):
    MOVES[n] = (FOUNTAIN[0] - 0.2, 0, FOUNTAIN[1] - 0.3)
for n in ("SeedCrate", "CallingCard"):
    MOVES[n] = (5.6, 0, 16.4)
import re  # noqa: E402

for name, (dx, dy, dz) in MOVES.items():
    hdr = re.search(r'\[node name="%s" type="[^"]+" parent="\."\]' % name, t).group(0)
    blk = t[t.index(hdr):]
    m = re.search(r'position = Vector3\(([^)]*)\)', blk[:blk.find("\n[")])
    x, y, z = [float(v) for v in m.group(1).split(",")]
    t = set_prop(t, hdr, "position", "Vector3(%s, %s, %s)" % tuple(round(v, 4) for v in (x + dx, y + dy, z + dz)))
t = remove_path(t, "FeedPipe/Run")
# The potting bench and its plan go into the shed, against its west wall.
t = set_prop(t, '[node name="PottingBench" type="Node3D" parent="."]', "position",
             f"Vector3({sx0 + 0.42}, 0, 17.0)")
t = set_prop(t, '[node name="PottingBench" type="Node3D" parent="."]', "rotation_degrees", "Vector3(0, -90, 0)")
t = set_prop(t, '[node name="PlantingPlan" type="Node3D" parent="."]', "position",
             f"Vector3({round(sx0 + ST / 2 + 0.025, 4)}, 1.62, 17.0)")
t = set_prop(t, '[node name="PlantingPlan" type="Node3D" parent="."]', "rotation_degrees", "Vector3(0, 90, 0)")
# The glasshouse's old entrance is now its garden door: no door leaf in it any more.
for k in ("Slab", "Moulding", "Knob", "Body"):
    t = remove_path(t, f"EntryDoor/{k}")
# Arrive through the gate.
t = set_prop(t, '[node name="Spawn1" type="Marker3D" parent="Spawns"]', "position", "Vector3(-0.6, 0, 19.6)")
t = set_prop(t, '[node name="Spawn2" type="Marker3D" parent="Spawns"]', "position", "Vector3(0.6, 0, 19.6)")
t = set_prop(t, '[node name="Spawn2" type="Marker3D" parent="Spawns"]', "rotation_degrees", "Vector3(0, 0, 0)")
# The sun's shadows have further to reach now.
t = set_prop(t, '[node name="Sun" type="DirectionalLight3D" parent="."]', "directional_shadow_max_distance", "45")

# A few garden things along the walls (well clear of the paths).
D = b.N("GardenDecor", "Node3D", C)
for i, (inst, pos, yaw) in enumerate([("decor_garden_bench", (-5.0, 0, 19.7), 180),
                                      ("decor_garden_bench", (-9.3, 0, 11.0), 90),
                                      ("decor_shrub", (10.3, 0, 14.6), 10), ("decor_shrub", (-10.3, 0, 20.3), 80),
                                      ("decor_terracotta_pot", (-6.8, 0, 4.7), 0),
                                      ("decor_potted_plant", (4.0, 0, 20.4), 0)]):
    b.N(f"Thing{i}", None, D, inst=inst, position=pos, rotation_degrees=(0, yaw, 0))
# Low box hedges along the walls, flower beds on the lawns, and clipped topiary by the glasshouse door.
for i, (x0, z0, x1, z1) in enumerate([(GX0 + 0.05, 4.6, GX0 + 0.75, 15.0), (-9.4, GZ1 - 0.6, -6.2, GZ1 - 0.05),
                                      (4.9, 4.6, GX1 - 0.05, 5.2)]):
    size = (x1 - x0, 0.6, z1 - z0)
    path = b.N(f"Border{i}", "Node3D", D, position=((x0 + x1) / 2, 0.3, (z0 + z1) / 2))
    b.mesh("Mesh", path, b.sub(f"border_hedge_{i}", "ArrayMesh", script=E("bevel"), material=E("mat_hedge"),
                               size=size, bevel=0.06))
    b.hitbox(path, b.boxshape(f"border_shape_{i}", size), layer=1, name="Body")
petal_cols = [(0.95, 0.3, 0.35, 1), (0.98, 0.8, 0.25, 1), (0.95, 0.95, 0.92, 1), (0.7, 0.45, 0.9, 1),
              (0.98, 0.55, 0.2, 1)]
petals = [b.sub(f"bloom_{k}", "SphereMesh", material=S(b.sub(f"bloom_mat_{k}", "StandardMaterial3D", albedo_color=c,
                                                                 roughness=0.6)), radius=0.06, height=0.1,
                radial_segments=8, rings=4) for k, c in enumerate(petal_cols)]
stalk = b.cyl("bloom_stalk", S(b.sub("stalk_mat", "StandardMaterial3D", albedo_color=(0.3, 0.55, 0.2, 1))), 0.008,
              0.3, seg=5)
rnd = random.Random(11)
for i, (bx, bz, w_, d_) in enumerate([(-3.4, 9.6, 1.8, 0.9), (2.6, 18.6, 1.6, 0.9), (-7.6, 6.2, 2.0, 0.9)]):
    bed = b.N(f"FlowerBed{i}", "Node3D", D, position=(bx, 0, bz))
    b.mesh("Soil", bed, b.box(f"flower_soil_{i}", E("mat_soil"), (w_, 0.12, d_)), pos=(0, 0.06, 0))
    b.mesh("Edge", bed, b.box(f"flower_edge_{i}", E("mat_stone"), (w_ + 0.12, 0.1, d_ + 0.12)), pos=(0, 0.04, 0))
    for k in range(int(w_ * d_ * 14)):
        fx, fz = rnd.uniform(-w_ / 2 + 0.1, w_ / 2 - 0.1), rnd.uniform(-d_ / 2 + 0.1, d_ / 2 - 0.1)
        hgt = rnd.uniform(0.2, 0.36)
        b.mesh(f"Stalk{k}", bed, stalk, pos=(round(fx, 3), round(0.12 + hgt / 2, 3), round(fz, 3)),
               scale=(1, round(hgt / 0.3, 3), 1))
        b.mesh(f"Bloom{k}", bed, petals[rnd.randrange(len(petals))], pos=(round(fx, 3), round(0.12 + hgt, 3), round(fz, 3)))
ball = b.sub("topiary_ball", "SphereMesh", material=E("mat_hedge"), radius=0.32, height=0.64)
for i, (tx, tz) in enumerate([(-3.5, 4.7), (-1.7, 4.7)]):
    b.mesh(f"Topiary{i}", D, ball, pos=(tx, 0.95, tz))
    b.mesh(f"TopiaryStem{i}", D, b.cyl("topiary_stem", E("mat_wood"), 0.03, 0.5, seg=6), pos=(tx, 0.55, tz))

# ---------------------------------------------------------------- hints
HINTS = [
    ("Gnomes", "The garden gnomes", "", "gnomes_minded", "Courtyard/Gnomes/Fisher", [
        "Three garden gnomes stand round the lawn on plinths that turn. The sign by the potting shed door "
        "has a rhyme about them.",
        "Each gnome should face the thing the rhyme gives it: the Fisher his pond, the Reader the gazebo, "
        "Sleepy the glasshouse.",
        "Click a gnome to turn it an eighth of the way round. Turn each until it looks straight at its thing."]),
    ("HedgeMaze", "The hedge maze", "", "pump_unlocked", "Courtyard/HedgeMaze/Cherub", [
        "There's a hedge maze on the east side of the garden, with something in the middle.",
        "From the gazebo on the raised deck you can see over the hedges, and Whitlock's plan of the maze "
        "hangs there too. One of you can stand up there and guide the other.",
        "Take the key from the cherub in the middle: it unlocks the gate of the pump house in the glasshouse."]),
]
for nm, title, req, done, spot, tiers in HINTS:
    props = dict(script=E("hint"), title=q(title))
    if req:
        props["requires_flag"] = sn(req)
    props.update(done_flag=sn(done), tiers=psa(tiers), spot=Raw(f'NodePath("../../{spot}")'))
    b.N(nm, "Node", "Hints", **props)
t = set_prop(t, '[node name="Sprinklers" type="Node" parent="Hints"]', "requires_flag", '&"pump_unlocked"')

t = b.apply(t)
open(PATH, "w").write(t)
print("courtyard: maze seed", best, "walk", path_len(OPEN, (N - 1, MAZE_ENTRY), (2, 2)),
      "gnome targets", [target_step(g[1], g[2]) for g in GNOMES])
