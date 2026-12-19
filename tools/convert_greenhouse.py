#!/usr/bin/env python3
"""One-off: the Greenhouse's briars become a whack-a-mole game (WhackGame). The pruning shears
snip the main stem, then shoots lash out across the trellis and both players swat them back.
Also brightens the room and gives every Hint a celebration spot."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Raw, S, Builder, psa, q, remove_path, set_prop, sn  # noqa: E402

PATH = os.path.join(os.path.dirname(__file__), "..", "scenes", "levels", "greenhouse.tscn")
t = open(PATH).read()
assert "whack_game" not in t, "already converted"
b = Builder()
b.ext("Script", "res://scripts/puzzles/whack_game.gd", "whack_game")
b.ext("Script", "res://scripts/puzzles/whack_target.gd", "whack_target")
b.ext("Script", "res://scripts/puzzles/whack_start.gd", "whack_start")

# Briars is rotated 90 degrees: its local -x faces into the room.
t = remove_path(t, "Briars/Snip")
snip = b.N("Snip", "Node3D", "Briars", position=(-0.06, 1.15, 0), script=E("whack_start"), prompt=q("Snip the main stem"),
           tool=sn("pruning_shears"), game_path=Raw('NodePath("../Thrash")'),
           need_tool_text=q("Thorny briars, woven right through the trellis. Something sharp would cut them."),
           start_text=q("The briars thrash! Swat the shoots back: eight before they regrow!"))
b.hitbox(snip, "briar_shape", pos=(0, -0.15, 0))

G = b.N("Thrash", "Node3D", "Briars", position=(-0.16, 0, 0), script=E("whack_game"), solved_flag=sn("briars_cut"),
        need=8, time_limit=25.0, lose_text=q("Too slow! The briars grow back. Snip the stem to try again."))
stem_mat = b.sub("shoot_mat", "StandardMaterial3D", albedo_color=(0.36, 0.72, 0.22, 1), roughness=0.6)
bud_mat = b.sub("shoot_bud_mat", "StandardMaterial3D", albedo_color=(0.92, 0.26, 0.38, 1), roughness=0.4,
                emission_enabled=True, emission=(0.92, 0.26, 0.38, 1), emission_energy_multiplier=0.35)
stem = b.cyl("shoot_stem", S(stem_mat), 0.012, 0.3, seg=10, r2=0.032)
bud = b.sub("shoot_bud", "SphereMesh", material=S(bud_mat), radius=0.05, height=0.1, radial_segments=12, rings=6)
leaf = b.sub("shoot_leaf", "SphereMesh", material=S(stem_mat), radius=0.05, height=0.1, radial_segments=10, rings=5)
thorn = b.cyl("shoot_thorn", S(stem_mat), 0.0, 0.05, seg=6, r2=0.01)
shoot_shape = b.sphereshape("shoot_shape", 0.15)
SPOTS = [(0.5, -0.28), (0.62, 0.26), (0.9, -0.02), (1.08, -0.36), (1.18, 0.34), (1.4, -0.12),
         (1.58, 0.3), (1.72, -0.3), (0.78, 0.42)]
for i, (y, z) in enumerate(SPOTS):
    s = b.N(f"Shoot{i}", "Node3D", G, position=(0, y, z), script=E("whack_target"))
    v = b.N("Visual", "Node3D", s, rotation_degrees=((i * 47) % 120 - 60, 0, (i * 31) % 50 - 25))
    b.mesh("Stem", v, stem, pos=(-0.15, 0, 0), rot=(0, 0, 90))
    b.mesh("Bud", v, bud, pos=(-0.31, 0, 0))
    b.mesh("LeafA", v, leaf, pos=(-0.12, 0.03, 0.05), scale=(0.9, 0.25, 0.55))
    b.mesh("LeafB", v, leaf, pos=(-0.2, -0.03, -0.05), scale=(0.9, 0.25, 0.55))
    b.mesh("Thorn", v, thorn, pos=(-0.24, 0.035, 0), rot=(0, 0, 0))
    b.hitbox(s, shoot_shape, pos=(-0.2, 0, 0))

t = set_prop(t, '[node name="Briars" type="Node" parent="Hints"]', "tiers", psa([
    "Briars have grown over the trellis on the north side, hiding a plant label.",
    "The pruning shears are in the lily pond. Snip the briars' main stem with them, and the briars fight back.",
    "Shoots lash out all over the trellis. Swat eight of them before the timer runs out; two of you are faster.",
    "Drain the pond for the shears, snip the stem, then both of you swat shoots as they appear."]))

HINT_SPOTS = {"Pond": "PondBed", "Maze": "MazeStand", "Sprinklers": "MarigoldBed", "Briars": "Briars",
              "Clock": "FlowerClock", "Valve": "ValveStem", "Pipes": "PipePanel", "Orchid": "OrchidDoor"}
for h, spot in HINT_SPOTS.items():
    t = set_prop(t, f'[node name="{h}" type="Node" parent="Hints"]', "spot", f'NodePath("../../{spot}")')

env = '[sub_resource type="Environment" id="env"]'
t = set_prop(t, env, "ambient_light_energy", "0.8")
t = set_prop(t, '[node name="Sun" type="DirectionalLight3D" parent="."]', "light_energy", "2.0")
fl = '[node name="FillLight" type="OmniLight3D" parent="."]'
t = set_prop(t, fl, "light_energy", "1.0")
t = set_prop(t, fl, "omni_range", "8")

open(PATH, "w").write(b.apply(t))
print("converted", PATH)
