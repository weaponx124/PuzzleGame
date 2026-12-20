"""One-off: the lily pond's stepping stones become a riddle.

Before, the plaque said "stand on both stepping stones together": a co-op beat with nothing to work out.
Now four stones ring the pond, each carved with a creature: a frog (south), a dragonfly (north), a heron
(west) and a fish (east). The plaque: "This pond drains only for company: the frog, and the one he'd
sooner have for supper." A frog eats the dragonfly; the heron eats the frog (the trap) and the fish
is a red herring. Anyone on a wrong stone holds the sluice shut (`FlagGate.forbid`), and in solo
stepping on one lets the latched stones spring back up (`PressurePlate.resets`).
"""
import math
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Builder, Raw, S, psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "scenes", "levels", "greenhouse.tscn")
GEN = os.path.join(ROOT, "assets", "textures", "generated")
INK = (48, 44, 40, 235)
POND = (-6.5, 11.0)
STONES = [  # node, creature, position, flag, right?
    ("StoneSouth", "frog", (-6.5, 13.75), "plate_south", True),
    ("StoneNorth", "dragonfly", (-6.5, 8.3), "plate_north", True),
    ("StoneWest", "heron", (-8.6, 11.0), "plate_west", False),
    ("StoneEast", "fish", (-4.4, 11.0), "plate_east", False),
]
PLAQUE = ("THE SLUICE\n\nThis pond drains only for company: the frog, and the one he'd sooner have for "
          "supper. Stand on their stones together and the sluice opens.\n\nA lone burglar may stand on one "
          "stone for as long as he likes.\n\n— W.")


def carving(kind, n=512):
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = n / 2
    if kind == "frog":  # from above: body, head, four splayed legs
        for sx in (-1, 1):
            d.line([(c + sx * 60, c + 60), (c + sx * 150, c + 110), (c + sx * 120, c + 190)], fill=INK, width=34,
                   joint="curve")
            d.line([(c + sx * 60, c - 40), (c + sx * 140, c - 90), (c + sx * 150, c - 150)], fill=INK, width=26,
                   joint="curve")
        d.ellipse([c - 95, c - 90, c + 95, c + 130], fill=INK)
        d.ellipse([c - 80, c - 170, c + 80, c - 40], fill=INK)
        for sx in (-1, 1):
            d.ellipse([c + sx * 55 - 30, c - 185, c + sx * 55 + 30, c - 125], fill=INK)
    elif kind == "dragonfly":  # long thin body, four wings
        d.line([(c, c - 150), (c, c + 200)], fill=INK, width=26)
        d.ellipse([c - 32, c - 200, c + 32, c - 136], fill=INK)
        for sx in (-1, 1):
            for dy, ln in ((-95, 190), (-35, 170)):  # fore and hind wings, as outlined veined ovals
                x0, x1 = (c + 14, c + 14 + ln) if sx > 0 else (c - 14 - ln, c - 14)
                d.ellipse([x0, c + dy - 28, x1, c + dy + 28], outline=INK, width=12)
                d.line([(x0 + 10, c + dy), (x1 - 10, c + dy)], fill=INK, width=5)
    elif kind == "fish":  # side on: body and tail
        d.ellipse([c - 170, c - 80, c + 120, c + 80], fill=INK)
        d.polygon([(c + 100, c), (c + 210, c - 90), (c + 190, c), (c + 210, c + 90)], fill=INK)
        d.polygon([(c - 40, c - 70), (c + 30, c - 140), (c + 50, c - 60)], fill=INK)
        d.ellipse([c - 130, c - 30, c - 100, c], fill=(0, 0, 0, 0))
    elif kind == "heron":  # side on: body, S neck, dagger beak, long legs
        d.ellipse([c - 60, c - 40, c + 150, c + 70], fill=INK)
        d.line([(c - 30, c - 10), (c - 70, c - 80), (c - 20, c - 140), (c - 60, c - 200)], fill=INK, width=30,
               joint="curve")
        d.ellipse([c - 95, c - 232, c - 35, c - 180], fill=INK)
        d.polygon([(c - 85, c - 215), (c - 215, c - 195), (c - 85, c - 196)], fill=INK)
        for x in (c + 30, c + 70):
            d.line([(x, c + 60), (x - 10, c + 230)], fill=INK, width=14)
        d.polygon([(c + 120, c), (c + 220, c + 60), (c + 130, c + 50)], fill=INK)
    return img


def main():
    t = open(PATH).read()
    b = Builder()
    for node, kind, (x, z), flag, right in STONES:
        carving(kind).save(os.path.join(GEN, f"pond_{kind}.png"))
        b.ext("Texture2D", f"res://assets/textures/generated/pond_{kind}.png", f"tex_pond_{kind}")
    bad = [s[3] for s in STONES if not s[4]]
    for node, kind, (x, z), flag, right in STONES:
        if not right:
            b.N(node, "Area3D", ".", position=(x, 0.0, z), script=E("plate"), pressed_flag=Raw(f'&"{flag}"'),
                latch_in_solo=False, wrong_gate=Raw('NodePath("../Sluice")'),
                resets=Raw("Array[NodePath]([%s])" % ", ".join(f'NodePath("../{s[0]}")' for s in STONES if s[4])))
            st = b.N("Stone", "Node3D", node, position=(0, 0.03, 0))
            b.N("Disc", "MeshInstance3D", f"{node}/Stone", mesh=Raw('SubResource("stone_disc")'))
            b.N("Inlay", "MeshInstance3D", f"{node}/Stone", position=(0, 0.031, 0), mesh=Raw('SubResource("inlay")'))
            b.N("Shape", "CollisionShape3D", node, position=(0, 0.3, 0), shape=Raw('SubResource("plate_shape")'))
        mat = b.sub(f"pond_{kind}_mat", "StandardMaterial3D", albedo_texture=E(f"tex_pond_{kind}"),
                    transparency=1, roughness=0.9)
        quad = b.sub(f"pond_{kind}_quad", "QuadMesh", material=S(mat), size=(0.4, 0.4))
        # Turned so the creature reads upright from the pond's side of the stone.
        face = math.degrees(math.atan2(POND[0] - x, POND[1] - z))
        b.N("Carving", "MeshInstance3D", f"{node}/Stone", position=(0, 0.0315, 0),
            rotation_degrees=(-90, round(face + 180, 1), 0), mesh=Raw(f'SubResource("pond_{kind}_quad")'))
    t = b.apply(t)
    t = set_prop(t, '[node name="Sluice" type="Node3D" parent="."]', "forbid",
                 "Array[StringName]([%s])" % ", ".join(f'&"{f}"' for f in bad))
    t = set_prop(t, '[node name="SluicePlaque" type="Node3D" parent="."]', "text", q(PLAQUE))
    t = set_prop(t, '[node name="Pond" type="Node" parent="Hints"]', "tiers", psa([
        "The brass plaque on the pond says it drains only for company.",
        "Four stepping stones round the pond, each carved with a creature. The plaque names the frog and "
        "\"the one he'd sooner have for supper\".",
        "What does a frog eat? Not the fish, and the heron would sooner eat the frog. Somebody on a wrong "
        "stone keeps the sluice shut.",
        "The frog's stone (south) and the dragonfly's (north), stood on together. Playing alone? Those "
        "stones catch and stay down once you step on them; a wrong stone lets them spring back up."]))
    open(PATH, "w").write(t)
    print("pond stones:", [(s[0], s[1], s[4]) for s in STONES])


if __name__ == "__main__":
    main()
