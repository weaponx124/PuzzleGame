#!/usr/bin/env python3
"""One-off: turn the Gadget Room's ring lock into the signal-lamp game (SequenceGame), brighten
the room and give every Hint a celebration spot. Run once on scenes/levels/gadget_room.tscn."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Raw, S, Builder, pia, psa, q, remove_path, set_prop, sn  # noqa: E402

PATH = os.path.join(os.path.dirname(__file__), "..", "scenes", "levels", "gadget_room.tscn")
t = open(PATH).read()
assert "sequence_game" not in t, "already converted"
b = Builder()

# --- the signal game replaces the rings (RingCabinet keeps its name, cubby and brass tube)
t = remove_path(t, "RingCabinet/Rings")
t = set_prop(t, '[node name="RingCabinet" type="Node3D" parent="."]', "prompt", q("Inspect signal panel"))
b.ext("Script", "res://scripts/puzzles/sequence_game.gd", "sequence_game")
b.ext("Script", "res://scripts/puzzles/sequence_button.gd", "sequence_button")
COLS = [("red", (0.95, 0.15, 0.1, 1)), ("amber", (1.0, 0.7, 0.1, 1)), ("green", (0.15, 0.85, 0.3, 1)),
        ("blue", (0.2, 0.45, 1.0, 1))]
G = b.N("Signal", "Node3D", "RingCabinet", position=(0, 0.06, 0.045), script=E("sequence_game"),
        solved_flag=sn("rings_open"), sequence=pia([2, 0, 3, 1, 0, 2]), rounds=pia([3, 4, 6]),
        lamp_path=Raw('NodePath("../../SignalLamp")'))
b.label("Title", G, "SIGNAL ROOM\nrepeat the lamp", (0, 0.2, 0.0), px=0.00045, fs=40, color=(0.95, 0.85, 0.6, 1))
cap_shape = b.boxshape("sig_btn_shape", (0.1, 0.1, 0.04))
rim = b.cyl("sig_btn_rim", E("mat_brass"), 0.05, 0.012, 24)
for i, (nm, col) in enumerate(COLS):
    x, y = (-0.065 if i % 2 == 0 else 0.065), (0.04 if i < 2 else -0.09)
    bp = b.N(f"Button{i}", "Node3D", G, position=(x, y, 0.0), script=E("sequence_button"), index=i,
             colour_name=q(nm))
    b.mesh("Rim", bp, rim, rot=(90, 0, 0))
    b.glow_mat(f"sig_cap_mat_{i}", col)
    cap = b.cyl(f"sig_cap_{i}", Raw(f'SubResource("sig_cap_mat_{i}")'), 0.04, 0.016, 24)
    b.N("Cap", "MeshInstance3D", bp, rotation_degrees=(90, 0, 0), mesh=S(cap))
    b.hitbox(bp, cap_shape, pos=(0, 0, 0.01))

# The lamp: high on the south wall, behind whoever is at the panel.
L = b.N("SignalLamp", "Node3D", position=(-1.7, 2.15, 2.93), rotation_degrees=(0, 180, 0))
b.mesh("Housing", L, b.box("sig_housing", E("mat_brass_dark"), (0.62, 0.2, 0.08)), pos=(0, 0, 0.0))
b.mesh("Hood", L, b.box("sig_hood", E("mat_brass_dark"), (0.66, 0.025, 0.14)), pos=(0, 0.11, 0.04))
for i, (nm, col) in enumerate(COLS):
    b.glow_mat(f"sig_lens_mat_{i}", col, rough=0.1)
    lens = b.sub(f"sig_lens_{i}", "SphereMesh", material=Raw(f'SubResource("sig_lens_mat_{i}")'), radius=0.06,
                 height=0.06, is_hemisphere=True, radial_segments=24, rings=8)
    b.N(f"Lens{i}", "MeshInstance3D", L, position=(-0.225 + i * 0.15, 0, 0.04), rotation_degrees=(90, 0, 0),
        mesh=S(lens))
b.label("Plate", L, "SIGNAL", (0, -0.13, 0.042), px=0.0006, fs=40, color=(0.95, 0.85, 0.6, 1))

# --- R.'s calling card points at the new game
t = set_prop(t, '[node name="CallingCard" type="Node3D" parent="."]', "text", q(
    "Pardon the mess, partners. I've been through already — the good silver is mine.\n\n"
    "The signal panel? The old fool's lamp blinks the answer behind your back. "
    "Hope one of you can see colours.\n\n— R."))

# --- hints: new ring-lock hint, and a celebration spot for each
t = set_prop(t, '[node name="Rings" type="Node" parent="Hints"]', "title", q("The signal panel"))
t = set_prop(t, '[node name="Rings" type="Node" parent="Hints"]', "tiers", psa([
    "The panel on the north wall has four coloured buttons. Press one to start the signal.",
    "The signal shows on a lamp high on the south wall, behind whoever's at the panel.",
    "One player watches the lamp and calls out the colours; the other presses them in order. "
    "Three rounds, each longer. Alone, the buttons light up too.",
    "The full signal: green, red, blue, amber, red, green."]))
SPOTS = {"Rings": "RingCabinet", "Tiles": "TilePuzzle", "Workbench": "Lamp", "Spyglass": "Telescope",
         "Safe": "SafePanel", "Mirrors": "VaultDoor", "Seal": "VaultDoor"}
for h, spot in SPOTS.items():
    t = set_prop(t, f'[node name="{h}" type="Node" parent="Hints"]', "spot", f'NodePath("../../{spot}")')

# --- brighter, cleaner light (the cartoon look)
env = '[sub_resource type="Environment" id="env"]'
t = set_prop(t, env, "ambient_light_color", "Color(0.78, 0.74, 0.68, 1)")
t = set_prop(t, env, "ambient_light_energy", "0.85")
t = set_prop(t, '[node name="CeilingLight" type="OmniLight3D" parent="."]', "light_energy", "2.0")
t = set_prop(t, '[node name="CeilingLight" type="OmniLight3D" parent="."]', "light_color", "Color(1, 0.93, 0.82, 1)")
t = set_prop(t, '[node name="CeilingLight" type="OmniLight3D" parent="."]', "omni_range", "9.0")
b.N("FillLight", "OmniLight3D", position=(1.8, 2.3, 1.2), light_color=(0.85, 0.9, 1.0, 1), light_energy=0.9,
    omni_range=6.0, shadow_enabled=False)

open(PATH, "w").write(b.apply(t))
print("converted", PATH)
