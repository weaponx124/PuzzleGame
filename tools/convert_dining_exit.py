#!/usr/bin/env python3
"""One-off: a garden door into the house in the courtyard's east wall, leading on to the Dining
Hall once R.'s card in the orchid house has been read. Rewrites the card's text to match."""
import sys

PATH = sys.argv[1] if len(sys.argv) > 1 else "scenes/levels/greenhouse.tscn"
s = open(PATH).read()
assert "DiningExit" not in s, "already converted"

old_card = '''They lead out into the hedge maze. Do try not to get lost.

— R.

(To be continued: this is the end of the current build.)"'''
new_card = '''They lead back into the house, to the dining hall. Through the garden door, in the east wall. I'll keep a place laid for you.

— R."'''
assert s.count(old_card) == 1
s = s.replace(old_card, new_card)

ext = '[ext_resource type="Script" path="res://scripts/levels/level_exit.gd" id="level_exit"]\n'
anchor = '[ext_resource type="Material" path="res://materials/hedge.tres" id="mat_hedge"]\n'
assert s.count(anchor) == 1
s = s.replace(anchor, anchor + ext)

subs = '''[sub_resource type="ArrayMesh" id="garden_door_leaf"]
script = ExtResource("bevel")
material = ExtResource("mat_wood_polished")
size = Vector3(1.0, 2.1, 0.06)
bevel = 0.01

[sub_resource type="ArrayMesh" id="garden_door_jamb"]
script = ExtResource("bevel")
material = ExtResource("mat_stone")
size = Vector3(0.18, 2.4, 0.16)
bevel = 0.015

[sub_resource type="ArrayMesh" id="garden_door_head"]
script = ExtResource("bevel")
material = ExtResource("mat_stone")
size = Vector3(1.4, 0.2, 0.18)
bevel = 0.015

[sub_resource type="ArrayMesh" id="garden_door_step"]
script = ExtResource("bevel")
material = ExtResource("mat_stone")
size = Vector3(1.4, 0.08, 0.5)
bevel = 0.01

[sub_resource type="SphereMesh" id="garden_door_knob"]
material = ExtResource("mat_brass")
radius = 0.03
height = 0.06

[sub_resource type="BoxShape3D" id="dining_exit"]
size = Vector3(1.6, 2.0, 1.4)

'''
i = s.index("[node ")
s = s[:i] + subs + s[i:]

s = s.rstrip("\n") + '''

[node name="GardenDoor" type="Node3D" parent="Courtyard"]
position = Vector3(10.98, 0, 8.0)
rotation_degrees = Vector3(0, -90, 0)

[node name="Leaf" type="MeshInstance3D" parent="Courtyard/GardenDoor"]
position = Vector3(0, 1.05, 0)
mesh = SubResource("garden_door_leaf")

[node name="JambL" type="MeshInstance3D" parent="Courtyard/GardenDoor"]
position = Vector3(-0.6, 1.2, 0.02)
mesh = SubResource("garden_door_jamb")

[node name="JambR" type="MeshInstance3D" parent="Courtyard/GardenDoor"]
position = Vector3(0.6, 1.2, 0.02)
mesh = SubResource("garden_door_jamb")

[node name="Head" type="MeshInstance3D" parent="Courtyard/GardenDoor"]
position = Vector3(0, 2.3, 0.02)
mesh = SubResource("garden_door_head")

[node name="Step" type="MeshInstance3D" parent="Courtyard/GardenDoor"]
position = Vector3(0, 0.04, 0.22)
mesh = SubResource("garden_door_step")

[node name="Knob" type="MeshInstance3D" parent="Courtyard/GardenDoor"]
position = Vector3(0.38, 1.0, 0.05)
mesh = SubResource("garden_door_knob")

[node name="DoorLight" type="OmniLight3D" parent="Courtyard/GardenDoor"]
position = Vector3(0, 2.6, 0.6)
light_color = Color(1, 0.8, 0.55, 1)
light_energy = 0.8
omni_range = 3.0

[node name="DiningExit" type="Area3D" parent="."]
position = Vector3(10.4, 1, 8.0)
script = ExtResource("level_exit")
next_level = "res://scenes/levels/dining_hall.tscn"
requires_flag = &"greenhouse_card_read"

[node name="Shape" type="CollisionShape3D" parent="DiningExit"]
shape = SubResource("dining_exit")
'''
open(PATH, "w").write(s)
print("ok")
