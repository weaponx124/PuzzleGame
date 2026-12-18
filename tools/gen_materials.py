#!/usr/bin/env python3
"""Write the shared material library (materials/*.tres) from the textures in assets/textures/.

Edit the table below and re-run; scenes reference the .tres files, so every room picks up
the change. Textured materials use triplanar mapping, so CSG walls and boxes of any size
tile at a consistent real-world scale (`scale` = texture repeats per metre).
  world=True  - mapping fixed in world space (static architecture)
  world=False - mapping follows the object (anything that moves: drawers, doors, props)
"""
import os

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "materials")

TEXTURED = {
    # name: (texture id, tint, scale, world, extra)
    "floor_parquet": ("herringbone_parquet", (0.75, 0.62, 0.5), 0.55, True, {}),
    "wall_study": ("beige_wall_001", (0.48, 0.52, 0.4), 0.5, True, {}),
    "wall_workshop": ("beige_wall_001", (0.62, 0.52, 0.4), 0.5, True, {}),
    "wall_music": ("beige_wall_001", (0.5, 0.26, 0.28), 0.5, True, {}),
    "ceiling": ("white_plaster_02", (0.85, 0.8, 0.72), 0.4, True, {}),
    # Woods are graded (less red, a bit lighter) to sit with the Sketchfab furniture's browns.
    "wainscot": ("wooden_panels", (0.85, 0.8, 0.75), 0.9, True, {"grade": (0.55, 1.15)}),
    "wood": ("dark_wood", (0.9, 0.85, 0.8), 1.6, False, {"grade": (0.55, 1.1)}),
    "wood_world": ("dark_wood", (0.9, 0.85, 0.8), 1.0, True, {"grade": (0.55, 1.1)}),
    "wood_polished": ("wood_table_001", (0.95, 0.88, 0.8), 1.2, False, {"roughness": 0.55, "grade": (0.55, 1.35)}),
    "leather": ("brown_leather", (0.9, 0.85, 0.8), 3.0, False, {}),
    "iron": ("metal_plate_02", (0.35, 0.34, 0.33), 2.0, False, {"metallic": 0.8}),
    "stone": ("old_stone_wall", (0.75, 0.72, 0.7), 0.6, True, {}),
    "brick": ("brick_wall_001", (0.85, 0.78, 0.72), 0.7, True, {}),
    "floor_tiles": ("checkered_pavement_tiles", (0.9, 0.85, 0.8), 0.45, True, {"roughness": 0.6}),
    "soil": ("brown_mud_leaves_01", (0.7, 0.62, 0.55), 1.2, True, {}),
    "grass": ("leafy_grass", (0.8, 0.9, 0.75), 0.4, True, {}),
}

# name: (albedo, metallic, roughness, noise roughness variation, extra lines)
PLAIN = {
    "brass": ((0.8, 0.6, 0.3), 1.0, 0.42, True, []),
    "brass_dark": ((0.55, 0.4, 0.2), 1.0, 0.5, True, []),
    "silver": ((0.86, 0.86, 0.88), 1.0, 0.22, True, []),
    "velvet": ((0.33, 0.04, 0.06), 0.0, 1.0, False, ["rim_enabled = true", "rim = 0.6", "rim_tint = 0.8"]),
    "void": ((0.015, 0.012, 0.01), 0.0, 1.0, False, []),
    "copper": ((0.78, 0.42, 0.28), 1.0, 0.38, True, []),
    "iron_painted": ((0.12, 0.17, 0.14), 0.3, 0.55, True, []),
    "terracotta": ((0.62, 0.3, 0.18), 0.0, 0.85, False, []),
    "glass": ((0.72, 0.86, 0.76, 0.18), 0.0, 0.04, False, ["transparency = 1", "metallic_specular = 0.7", "cull_mode = 2"]),
    "water": ((0.12, 0.2, 0.17, 0.78), 0.0, 0.02, False, ["transparency = 1", "metallic_specular = 0.8"]),
}


def col(c):
    return "Color(%g, %g, %g, %g)" % (tuple(c) + (1,) * (4 - len(c)))


def graded(tid, sat, bright):
    """Write <id>_diff_graded.jpg: saturation and brightness scaled. Returns its suffix."""
    from PIL import Image, ImageEnhance
    src = os.path.join(ROOT, "assets", "textures", tid, f"{tid}_diff.jpg")
    suffix = "_diff_s%02d_b%03d" % (round(sat * 100), round(bright * 100))
    dst = src.replace("_diff.jpg", suffix + ".jpg")
    if not os.path.exists(dst):
        im = Image.open(src).convert("RGB")
        im = ImageEnhance.Color(im).enhance(sat)
        im = ImageEnhance.Brightness(im).enhance(bright)
        im.save(dst, quality=90)
    return suffix


def textured(name, tid, tint, scale, world, extra):
    t = f"res://assets/textures/{tid}/{tid}"
    diff = graded(tid, *extra["grade"]) if "grade" in extra else "_diff"
    lines = [
        '[gd_resource type="ORMMaterial3D" load_steps=4 format=3]',
        "",
        f'[ext_resource type="Texture2D" path="{t}{diff}.jpg" id="1"]',
        f'[ext_resource type="Texture2D" path="{t}_nor_gl.jpg" id="2"]',
        f'[ext_resource type="Texture2D" path="{t}_arm.jpg" id="3"]',
        "",
        "[resource]",
        f'resource_name = "{name}"',
        f"albedo_color = {col(tint)}",
        'albedo_texture = ExtResource("1")',
        'orm_texture = ExtResource("3")',
        "normal_enabled = true",
        'normal_texture = ExtResource("2")',
        f"uv1_scale = Vector3({scale}, {scale}, {scale})",
        "uv1_triplanar = true",
        "uv1_triplanar_sharpness = 4.0",
    ]
    if world:
        lines.append("uv1_world_triplanar = true")
    if "roughness" in extra:
        lines.append(f"roughness = {extra['roughness']}")
    if "metallic" in extra:
        lines.append(f"metallic = {extra['metallic']}")
    return "\n".join(lines) + "\n"


def plain(name, albedo, metallic, rough, noise, extra):
    head = ['[gd_resource type="StandardMaterial3D" load_steps=3 format=3]', ""]
    body = ["[resource]", f'resource_name = "{name}"', f"albedo_color = {col(albedo)}",
            f"metallic = {metallic}", f"roughness = {rough}"]
    if noise:
        # Subtle wear: the noise is squeezed into a narrow band around the base roughness, so
        # metal looks handled rather than blotchy in close-ups.
        lo, hi = round(max(0.0, rough - 0.08), 3), round(min(1.0, rough + 0.1), 3)
        head += ['[sub_resource type="FastNoiseLite" id="n"]', "frequency = 0.03", "fractal_octaves = 3", "",
                 '[sub_resource type="Gradient" id="g"]', "offsets = PackedFloat32Array(0, 1)",
                 f"colors = PackedColorArray({lo}, {lo}, {lo}, 1, {hi}, {hi}, {hi}, 1)", "",
                 '[sub_resource type="NoiseTexture2D" id="t"]', "width = 256", "height = 256",
                 "seamless = true", 'color_ramp = SubResource("g")', 'noise = SubResource("n")', ""]
        body = [b if not b.startswith("roughness = ") else "roughness = 1.0" for b in body]
        body += ['roughness_texture = SubResource("t")', "uv1_triplanar = true", "uv1_scale = Vector3(4, 4, 4)"]
    return "\n".join(head + body + extra) + "\n"


# Materials on generated textures (tools/gen_textures.py).
GENERATED = {
    # name: (texture file, albedo tint, triplanar scale or None for mesh UVs, extra lines)
    "paper": ("paper.jpg", (1, 0.97, 0.92), 1.4, ["roughness = 0.95"]),
    "clock_dial": ("clock_dial.png", (1, 1, 1), None, ["roughness = 0.35", "transparency = 2",
                                                       "alpha_scissor_threshold = 0.5"]),
}


def generated(name, tex, tint, scale, extra):
    lines = ['[gd_resource type="StandardMaterial3D" load_steps=2 format=3]', "",
             f'[ext_resource type="Texture2D" path="res://assets/textures/generated/{tex}" id="1"]', "",
             "[resource]", f'resource_name = "{name}"', f"albedo_color = {col(tint)}",
             'albedo_texture = ExtResource("1")']
    if scale:
        lines += [f"uv1_scale = Vector3({scale}, {scale}, {scale})", "uv1_triplanar = true"]
    return "\n".join(lines + extra) + "\n"


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, args in GENERATED.items():
        with open(os.path.join(OUT, name + ".tres"), "w") as f:
            f.write(generated(name, *args))
    for name, (tid, tint, scale, world, extra) in TEXTURED.items():
        with open(os.path.join(OUT, name + ".tres"), "w") as f:
            f.write(textured(name, tid, tint, scale, world, extra))
    for name, (albedo, metallic, rough, noise, extra) in PLAIN.items():
        with open(os.path.join(OUT, name + ".tres"), "w") as f:
            f.write(plain(name, albedo, metallic, rough, noise, extra))
    print("wrote", len(TEXTURED) + len(PLAIN) + len(GENERATED), "materials")


if __name__ == "__main__":
    main()
