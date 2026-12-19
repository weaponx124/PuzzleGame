#!/usr/bin/env python3
"""One-off visual pass on the Gadget Room, Music Room and Greenhouse (after the Study's, from
playtest feedback): wallpaper on the bare walls, less glare from the main lights, a calmer fire,
and larger lettering on the smallest signs."""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import set_prop  # noqa: E402

LEVELS = os.path.join(os.path.dirname(__file__), "..", "scenes", "levels")


def edit(name, fn):
    path = os.path.join(LEVELS, name)
    t = open(path).read()
    t = fn(t)
    open(path, "w").write(t)
    print("edited", name)


def gadget(t):
    t = t.replace('path="res://materials/wall_workshop.tres" id="mat_wall_workshop"',
                  'path="res://materials/wallpaper_workshop.tres" id="mat_wall_workshop"')
    t = set_prop(t, '[node name="CeilingLight" type="OmniLight3D" parent="."]', "light_specular", "0.3")
    t = set_prop(t, '[node name="BenchLight" type="OmniLight3D" parent="."]', "light_specular", "0.4")
    return t


def music(t):
    t = t.replace('path="res://materials/wall_music.tres" id="mat_wall"',
                  'path="res://materials/wallpaper_music.tres" id="mat_wall"')
    t = set_prop(t, '[node name="CeilingLight" type="OmniLight3D" parent="."]', "light_specular", "0.3")
    fire = '[node name="FireLight" type="OmniLight3D" parent="."]'
    t = set_prop(t, fire, "light_specular", "0.3")
    t = set_prop(t, fire, "light_energy", "1.0")
    t = set_prop(t, '[node name="Plate" type="Label3D" parent="OrganKeys"]', "pixel_size", "0.0003")
    return t


def greenhouse(t):
    t = set_prop(t, '[node name="Sun" type="DirectionalLight3D" parent="."]', "light_specular", "0.5")
    t = set_prop(t, '[node name="Gauge" type="Label3D" parent="PipePanel"]', "pixel_size", "0.0003")
    # The sluice plaque: clean brass (the mottled one swallowed the words), and bigger words.
    t = t.replace('[sub_resource type="ArrayMesh" id="plaque"]',
                  '[sub_resource type="StandardMaterial3D" id="plaque_brass"]\nalbedo_color = Color(0.82, 0.64, 0.3, 1)\n'
                  'metallic = 0.6\nroughness = 0.35\n\n[sub_resource type="ArrayMesh" id="plaque"]', 1)
    t = set_prop(t, '[sub_resource type="ArrayMesh" id="plaque"]', "material", 'SubResource("plaque_brass")')
    t = set_prop(t, '[node name="Text" type="Label3D" parent="SluicePlaque"]', "pixel_size", "0.0006")
    return t


edit("gadget_room.tscn", gadget)
edit("music_room.tscn", music)
edit("greenhouse.tscn", greenhouse)
