#!/usr/bin/env python3
"""One-off: the Music Room's piano-bench dials become a memory-card game (PairsGame): bird
silhouettes pair with bird names, and only the print on the south wall says which is which.
Also brightens the room and gives every Hint a celebration spot."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Raw, S, Builder, psa, q, remove_path, set_prop, sn  # noqa: E402

PATH = os.path.join(os.path.dirname(__file__), "..", "scenes", "levels", "music_room.tscn")
t = open(PATH).read()
assert "pairs_game" not in t, "already converted"
b = Builder()

LOCK = "Bench/BenchLock"
for n in ("Dial1", "Dial2", "Dial3", "Bird1", "Bird2", "Bird3", "Lock"):
    t = remove_path(t, f"{LOCK}/{n}")
hdr = '[node name="BenchLock" type="Node3D" parent="Bench"]'
t = set_prop(t, hdr, "view_offset", "Vector3(0, 0.1, 0.4)")
t = set_prop(t, hdr, "prompt", q("Inspect the bench cards"))
t = set_prop(t, hdr, "clue_text", q("Six cards set into the bench lid, face down: a memory game. Three show a bird's "
                                    "shape, three a bird's name. No pictures to go by."))
# The lock's shell sat in front of the lid; keep it behind the cards so they can be clicked.
t = set_prop(t, '[node name="Shape" type="CollisionShape3D" parent="Bench/BenchLock/Shell"]', "position",
             "Vector3(0, 0, -0.005)")
b.ext("Script", "res://scripts/puzzles/pairs_game.gd", "pairs_game")
b.ext("Script", "res://scripts/puzzles/pairs_card.gd", "pairs_card")

G = b.N("Cards", "Node3D", LOCK, position=(0, 0, 0.021), script=E("pairs_game"), solved_flag=sn("bench_open"))
back_mat = b.sub("card_back_mat", "StandardMaterial3D", albedo_color=(0.16, 0.2, 0.42, 1), roughness=0.5)
face_mat = b.sub("card_face_mat", "StandardMaterial3D", albedo_color=(0.96, 0.92, 0.8, 1), roughness=0.7)
back = b.box("card_back", S(back_mat), (0.12, 0.095, 0.003))
face = b.box("card_face", S(face_mat), (0.12, 0.095, 0.003))
card_shape = b.boxshape("card_shape", (0.12, 0.095, 0.02))
BIRDS = {"lark": 0, "owl": 1, "nightingale": 2}  # columns of bird_silhouettes.png (bird_quad_<i>)
LAYOUT = [("owl", "name"), ("lark", "shape"), ("nightingale", "name"),
          ("owl", "shape"), ("lark", "name"), ("nightingale", "shape")]
for i, (bird, kind) in enumerate(LAYOUT):
    x, y = -0.135 + (i % 3) * 0.135, 0.055 - (i // 3) * 0.11
    c = b.N(f"Card{i}", "Node3D", G, position=(x, y, 0.004), script=E("pairs_card"), pair=sn(bird))
    f = b.N("Flip", "Node3D", c)
    b.mesh("Back", f, back, pos=(0, 0, 0.0015))
    b.label("Mark", f, "?", (0, 0, 0.0032), px=0.0006, fs=64, color=(0.9, 0.75, 0.4, 1))
    fc = b.N("Face", "Node3D", f, position=(0, 0, -0.0015), rotation_degrees=(0, 180, 0))
    b.mesh("Paper", fc, face)
    if kind == "shape":
        k = BIRDS[bird]
        bm = b.sub(f"card_bird_mat_{k}", "StandardMaterial3D", transparency=1, albedo_color=(0.3, 0.2, 0.14, 1),
                   albedo_texture=E("tex_birds"), uv1_scale=(0.3333, 1.0, 1.0), uv1_offset=(k / 3, 0.0, 0.0), roughness=0.8)
        b.N("Bird", "MeshInstance3D", fc, position=(0, 0, 0.0017), scale=(1.15, 1.15, 1), mesh=S(f"bird_quad_{k}"),
            material_override=S(bm))
    else:
        b.label("Name", fc, bird.upper(), (0, 0, 0.0017), px=0.00034, fs=40, color=(0.2, 0.12, 0.06, 1))
    b.hitbox(c, card_shape, pos=(0, 0, 0.004))

# The programme now points at the card game.
t = set_prop(t, '[node name="Programme" type="Node3D" parent="MusicStand/Desk"]', "text", q(
    "A SOIRÉE OF BIRDSONG\nNew music by Lord Whitlock\n\nI.   The Lark at Morning\nII.  The Owl's Lullaby\n"
    "III. The Nightingale\n\nIn the margin, in a cramped hand: \"The piano bench plays at memory. Pair every bird's "
    "shape with its name, and mind the print by the window: it knows them all.\""))
t = set_prop(t, '[node name="Bench" type="Node" parent="Hints"]', "tiers", psa([
    "The piano bench lid hides six cards, face down. It's a memory game: turn two over at a time.",
    "Three cards show a bird's shape, three show a bird's name. A shape pairs with its own name.",
    "The bird print on the south wall names each shape. One of you look at the print while the other turns cards.",
    "Top row: OWL, lark shape, NIGHTINGALE. Bottom row: owl shape, LARK, nightingale shape."]))

SPOTS = {"Portrait": "PortraitSlide", "Bench": "Bench", "Gramophone": "Gramophone", "Harp": "Harp",
         "MusicBox": "MusicBox", "Organ": "Duet"}
for h, spot in SPOTS.items():
    t = set_prop(t, f'[node name="{h}" type="Node" parent="Hints"]', "spot", f'NodePath("../../{spot}")')

env = '[sub_resource type="Environment" id="env"]'
t = set_prop(t, env, "ambient_light_color", "Color(0.78, 0.74, 0.7, 1)")
t = set_prop(t, env, "ambient_light_energy", "0.85")
cl = '[node name="CeilingLight" type="OmniLight3D" parent="."]'
t = set_prop(t, cl, "light_energy", "2.0")
t = set_prop(t, cl, "light_color", "Color(1, 0.93, 0.82, 1)")
t = set_prop(t, cl, "omni_range", "9")
b.N("FillLight", "OmniLight3D", position=(-1.8, 2.3, 1.2), light_color=(0.85, 0.9, 1.0, 1), light_energy=0.9,
    omni_range=6.0, shadow_enabled=False)

open(PATH, "w").write(b.apply(t))
print("converted", PATH)
