"""Writes the Dining Hall's items: res://items/<id>.tres and res://scenes/items/<id>.tscn.

Gears use GearVisual; the rest are small primitive models. Re-run to regenerate."""
import os

ROOT = os.path.join(os.path.dirname(__file__), "..")

ITEMS = [
    # id, display, description, loot, model
    ("gear_small", "Small gear", "A little brass gear, about the size of a coin.", 0, ("gear", 0.04)),
    ("gear_medium", "Medium gear", "A brass gear the width of a teacup.", 0, ("gear", 0.06)),
    ("gear_large", "Large gear", "A broad brass gear, heavy in the hand.", 0, ("gear", 0.08)),
    ("starting_handle", "Starting handle", "A cranked iron handle with a square socket at one end. It starts some machine.", 0, "handle"),
    ("marbles", "Bag of marbles", "A drawstring bag of glass marbles, clicking together. Five of them.", 0, "marbles"),
    ("ticker_tape", "Ticker tape", "A strip of paper tape from the telegraph, punched with dots and dashes.", 0, "tape"),
    ("sugar_tongs", "Silver sugar tongs", "Georgian silver, claw-footed. Hallmarked 1791.", 210, "tongs"),
    ("gilt_corkscrew", "Gilt corkscrew", "A corkscrew with a gilded handle shaped like a stag's antlers.", 190, "corkscrew"),
    ("napkin_ring", "Jewelled napkin ring", "A gold napkin ring set with a band of sapphires.", 240, "ring"),
]

MATS = {
    "silver": '[sub_resource type="StandardMaterial3D" id="silver"]\nalbedo_color = Color(0.86, 0.87, 0.9, 1)\nmetallic = 0.95\nroughness = 0.18\n',
    "gold": '[sub_resource type="StandardMaterial3D" id="gold"]\nalbedo_color = Color(1.0, 0.78, 0.3, 1)\nmetallic = 0.95\nroughness = 0.2\n',
    "iron": '[sub_resource type="StandardMaterial3D" id="iron"]\nalbedo_color = Color(0.22, 0.22, 0.24, 1)\nmetallic = 0.8\nroughness = 0.45\n',
    "wood": '[sub_resource type="StandardMaterial3D" id="wood"]\nalbedo_color = Color(0.45, 0.25, 0.12, 1)\nroughness = 0.6\n',
    "cloth": '[sub_resource type="StandardMaterial3D" id="cloth"]\nalbedo_color = Color(0.55, 0.12, 0.14, 1)\nroughness = 0.9\n',
    "paper": '[sub_resource type="StandardMaterial3D" id="paper"]\nalbedo_color = Color(0.93, 0.89, 0.76, 1)\nroughness = 0.9\n',
    "ink": '[sub_resource type="StandardMaterial3D" id="ink"]\nalbedo_color = Color(0.08, 0.07, 0.07, 1)\nroughness = 0.9\n',
    "sapphire": '[sub_resource type="StandardMaterial3D" id="sapphire"]\nalbedo_color = Color(0.1, 0.25, 0.9, 1)\nmetallic = 0.3\nroughness = 0.08\nemission_enabled = true\nemission = Color(0.05, 0.1, 0.5, 1)\nemission_energy_multiplier = 0.4\n',
    "glass": '[sub_resource type="StandardMaterial3D" id="glass"]\nalbedo_color = Color(0.4, 0.75, 0.95, 1)\nmetallic = 0.2\nroughness = 0.05\n',
}


class Model:
    def __init__(self, name):
        self.name = name
        self.mats = []
        self.meshes = []
        self.nodes = []

    def mat(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return m

    def mesh(self, kind, m, **props):
        mid = "m%d" % len(self.meshes)
        lines = ['[sub_resource type="%s" id="%s"]' % (kind, mid), 'material = SubResource("%s")' % self.mat(m)]
        for k, v in props.items():
            lines.append("%s = %s" % (k, v))
        self.meshes.append("\n".join(lines) + "\n")
        return mid

    def node(self, name, mid, pos=(0, 0, 0), rot=(0, 0, 0), scale=None):
        s = '[node name="%s" type="MeshInstance3D" parent="."]\n' % name
        s += "position = Vector3(%.4f, %.4f, %.4f)\n" % pos
        if rot != (0, 0, 0):
            s += "rotation_degrees = Vector3(%g, %g, %g)\n" % rot
        if scale:
            s += "scale = Vector3(%g, %g, %g)\n" % scale
        s += 'mesh = SubResource("%s")\n' % mid
        self.nodes.append(s)

    def text(self):
        out = ["[gd_scene format=3]\n"]
        out += [MATS[m] for m in self.mats]
        out += self.meshes
        out.append('[node name="%s" type="Node3D"]\n' % self.name)
        out += self.nodes
        return "\n".join(out)


def cyl(m, r, h, seg=16):
    return dict(top_radius=r, bottom_radius=r, height=h, radial_segments=seg)


def build(kind, name):
    if isinstance(kind, tuple):
        return ('[gd_scene format=3]\n\n[ext_resource type="Script" path="res://scripts/art/gear_visual.gd" id="1"]\n\n'
                '[node name="%s" type="Node3D"]\nscript = ExtResource("1")\nradius = %g\n' % (name, kind[1]))
    md = Model(name)
    if kind == "handle":
        md.node("Grip", md.mesh("CylinderMesh", "wood", **cyl(None, 0.011, 0.07)), (0.07, 0.0, 0.0))
        md.node("Crank", md.mesh("BoxMesh", "iron", size="Vector3(0.08, 0.012, 0.012)"), (0.035, -0.04, 0.0))
        md.node("Shaft", md.mesh("BoxMesh", "iron", size="Vector3(0.012, 0.08, 0.012)"), (0.0, -0.04, 0.0))
        md.node("Socket", md.mesh("BoxMesh", "iron", size="Vector3(0.02, 0.02, 0.02)"), (0.0, -0.085, 0.0))
    elif kind == "marbles":
        md.node("Bag", md.mesh("SphereMesh", "cloth", radius=0.035, height=0.06), (0, 0, 0), scale=(1, 0.8, 1))
        md.node("Neck", md.mesh("CylinderMesh", "cloth", top_radius=0.008, bottom_radius=0.018, height=0.02), (0, 0.03, 0))
        md.node("Marble", md.mesh("SphereMesh", "glass", radius=0.009, height=0.018), (0.03, -0.012, 0.018))
    elif kind == "tape":
        md.node("Strip", md.mesh("BoxMesh", "paper", size="Vector3(0.16, 0.022, 0.002)"))
        for i, x in enumerate([-0.06, -0.045, -0.02, 0.0, 0.03, 0.05]):
            w = 0.005 if i % 2 == 0 else 0.014
            md.node("Mark%d" % i, md.mesh("BoxMesh", "ink", size="Vector3(%g, 0.005, 0.003)" % w), (x, 0, 0))
    elif kind == "tongs":
        arm = md.mesh("BoxMesh", "silver", size="Vector3(0.007, 0.11, 0.003)")
        md.node("ArmA", arm, (-0.008, 0, 0), (0, 0, 5))
        md.node("ArmB", arm, (0.008, 0, 0), (0, 0, -5))
        md.node("Bow", md.mesh("TorusMesh", "silver", inner_radius=0.006, outer_radius=0.01), (0, 0.055, 0), (90, 0, 0))
        claw = md.mesh("SphereMesh", "silver", radius=0.007, height=0.012)
        md.node("ClawA", claw, (-0.013, -0.055, 0))
        md.node("ClawB", claw, (0.013, -0.055, 0))
    elif kind == "corkscrew":
        md.node("Bar", md.mesh("CylinderMesh", "gold", **cyl(None, 0.007, 0.09)), (0, 0.03, 0), (0, 0, 90))
        md.node("Stem", md.mesh("CylinderMesh", "gold", **cyl(None, 0.004, 0.02)), (0, 0.018, 0))
        for i in range(5):
            md.node("Coil%d" % i, md.mesh("TorusMesh", "silver", inner_radius=0.004, outer_radius=0.0065), (0, 0.004 - i * 0.011, 0), (12, 0, 0))
        tine = md.mesh("BoxMesh", "gold", size="Vector3(0.004, 0.02, 0.004)")
        md.node("TineL", tine, (-0.035, 0.042, 0), (0, 0, 25))
        md.node("TineR", tine, (0.035, 0.042, 0), (0, 0, -25))
    elif kind == "ring":
        md.node("Band", md.mesh("CylinderMesh", "gold", top_radius=0.024, bottom_radius=0.024, height=0.025, radial_segments=32), (0, 0, 0), (90, 0, 0))
        stone = md.mesh("SphereMesh", "sapphire", radius=0.005, height=0.008)
        import math
        for i in range(8):
            a = math.tau * i / 8
            md.node("Stone%d" % i, stone, (math.cos(a) * 0.025, math.sin(a) * 0.025, 0))
    return md.text()


def main():
    for iid, disp, desc, loot, kind in ITEMS:
        name = "".join(w.capitalize() for w in iid.split("_"))
        with open(os.path.join(ROOT, "scenes/items/%s.tscn" % iid), "w") as f:
            f.write(build(kind, name))
        tres = ('[gd_resource type="Resource" script_class="ItemDef" format=3]\n\n'
                '[ext_resource type="Script" path="res://scripts/items/item_def.gd" id="1"]\n'
                '[ext_resource type="PackedScene" path="res://scenes/items/%s.tscn" id="2"]\n\n'
                '[resource]\nscript = ExtResource("1")\nid = &"%s"\ndisplay_name = "%s"\ndescription = "%s"\nmodel = ExtResource("2")\n'
                % (iid, iid, disp, desc))
        if loot:
            tres += "loot_value = %d\n" % loot
        with open(os.path.join(ROOT, "items/%s.tres" % iid), "w") as f:
            f.write(tres)


if __name__ == "__main__":
    main()
