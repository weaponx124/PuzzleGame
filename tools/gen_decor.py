#!/usr/bin/env python3
"""Wrap imported models as ready-to-place decor scenes in scenes/decor/<name>.tscn.

Each wrapper fixes the model's scale and facing (front = +Z), puts its base centre at the
origin, and optionally adds a box collider on layer 1 so players can't walk through it.
Model bounds come from tools/model_bounds.gd (re-run it after adding a model).
"""
import math
import os

ROOT = os.path.join(os.path.dirname(__file__), "..")

# name: (model path, raw size, raw min, target height (m) or scale ("s", x), yaw degrees, collide)
DECOR = {
    "bankers_lamp": ("bankers_lamp/bankers_lamp.glb", (0.115, 0.204, 0.164), (-0.045, 0.0, -0.084), 0.42, -90, False),
    "bookshelf": ("bookshelf/bookshelf.glb", (3.61, 4.294, 1.074), (-1.864, 0.002, -0.424), 2.1, 0, True),
    "candlestick": ("candlestick/candlestick.glb", (0.263, 0.086, 0.113), (-0.153, -0.034, -0.347), 0.11, 0, False),
    "desk_chair": ("desk_chair/desk_chair.glb", (0.681, 0.998, 0.758), (-0.34, -0.001, -0.446), 1.0, 0, True),
    "globe": ("globe/globe.glb", (0.46, 0.521, 0.506), (0.523, -0.304, -0.253), 0.95, 0, True),
    "magnifier": ("magnifier/magnifier.glb", (0.138, 0.06, 0.348), (-0.063, 0.01, -0.13), ("s", 0.7), 0, False),
    "old_books": ("old_books/old_books.glb", (1.207, 0.108, 1.166), (-0.61, 0.009, -0.637), ("s", 0.45), 0, False),
    "portrait": ("portrait_frame/portrait_frame.glb", (0.136, 2.0, 1.668), (-0.068, -1.0, -0.834), 0.75, -90, False),
    "armchair": ("armchair/armchair.glb", (0.751, 1.032, 0.676), (-0.376, 0.0, -0.338), 0.98, 0, True),
    "chandelier": ("chandelier/chandelier.glb", (2.303, 2.255, 2.303), (-1.152, -1.17, -1.145), 0.85, 0, False),
    "fireplace": ("fireplace/fireplace.glb", (3.033, 2.304, 1.377), (-1.515, -0.069, -0.102), 1.3, 0, True),
    "rug": ("rug/rug.glb", (1.524, 0.01, 2.438), (-0.762, -0.005, -1.219), ("s", 1.2), 90, False),
    "side_table": ("side_table/side_table.glb", (0.75, 0.518, 0.75), (-0.375, 0.0, -0.375), 0.56, 0, True),
    "crest_shield": ("crest_shield/crest_shield.glb", (0.201, 1.0, 0.705), (-0.101, -0.5, -0.352), 0.85, -90, False),
    "owl_statue": ("owl_statue/owl_statue.glb", (23.377, 32.57, 21.864), (-11.615, -15.467, 6.598), 0.42, 90, False),
    "quill": ("quill_parchment/quill_parchment.glb", (1.554, 2.144, 1.633), (-0.847, -0.022, -1.071), 0.26, 0, False),
    "potted_plant": ("potted_plant/potted_plant.glb", (0.797, 1.002, 0.831), (-0.399, -0.502, -0.416), 0.75, 0, False),
    "terracotta_pot": ("terracotta_pot/terracotta_pot.glb", (0.861, 1.003, 0.861), (-0.431, -0.502, -0.431), 0.7, 0, True),
    "shrub": ("shrub/shrub.glb", (0.83, 0.998, 0.823), (-0.419, -0.502, -0.414), 0.85, 0, True),
    "palm": ("palm/palm.glb", (231.58, 254.282, 230.129), (-108.318, 0.055, -120.727), 1.9, 0, False),
    "watering_can": ("watering_can/watering_can.glb", (33.582, 53.124, 76.067), (-16.791, 0.078, -29.511), 0.32, 0, False),
    "orchid": ("orchid/orchid.glb", (41.415, 52.409, 41.713), (-26.341, -4.337, -27.776), 0.5, 0, False),
    "fern": ("fern/fern.glb", (0.08, 0.028, 0.086), (-0.02, -0.009, -0.054), ("s", 11.0), 0, False),
    "garden_bench": ("garden_bench/garden_bench.glb", (0.89, 1.067, 2.049), (-0.483, -0.45, -1.025), 0.9, 90, True),
}


# Decor whose model casts no shadows (lights sit inside them, or they're flat).
NO_SHADOW = {"chandelier", "rug"}


def v(x):
    return "Vector3(%s)" % ", ".join("%.4g" % c for c in x)


def main():
    out_dir = os.path.join(ROOT, "scenes", "decor")
    os.makedirs(out_dir, exist_ok=True)
    for name, (path, size, mn, target, yaw, collide) in DECOR.items():
        s = target[1] if isinstance(target, tuple) else target / size[1]
        c = (mn[0] + size[0] / 2, mn[1], mn[2] + size[2] / 2)  # base centre, model space
        a = math.radians(yaw)
        # position = -(R_y(yaw) * (s * c))
        x, y, z = s * c[0], s * c[1], s * c[2]
        rx = x * math.cos(a) + z * math.sin(a)
        rz = -x * math.sin(a) + z * math.cos(a)
        pos = (-rx, -y, -rz)
        lines = ['[gd_scene format=3]', '',
                 f'[ext_resource type="PackedScene" path="res://assets/models/{path}" id="1"]']
        if name in NO_SHADOW:
            lines.append('[ext_resource type="Script" path="res://scripts/fx/no_shadow.gd" id="2"]')
        lines.append('')
        if collide:
            w, h, d = size[0] * s, size[1] * s, size[2] * s
            if yaw % 180:
                w, d = d, w
            lines += ['[sub_resource type="BoxShape3D" id="box"]', f'size = {v((w, h, d))}', '']
        lines += [f'[node name="{"".join(p.capitalize() for p in name.split("_"))}" type="Node3D"]']
        if name in NO_SHADOW:
            lines.append('script = ExtResource("2")')
        lines += ['',
                  '[node name="Model" parent="." instance=ExtResource("1")]',
                  f'position = {v(pos)}']
        if yaw:
            lines.append(f'rotation_degrees = Vector3(0, {yaw}, 0)')
        lines.append(f'scale = {v((s, s, s))}')
        if collide:
            lines += ['', '[node name="Body" type="StaticBody3D" parent="."]', '',
                      '[node name="Shape" type="CollisionShape3D" parent="Body"]',
                      f'position = Vector3(0, {h / 2:.4g}, 0)', 'shape = SubResource("box")']
        open(os.path.join(out_dir, name + ".tscn"), "w").write("\n".join(lines) + "\n")
    print("wrote", len(DECOR), "decor scenes")


if __name__ == "__main__":
    main()
