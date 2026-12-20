"""One-off: the courtyard gnomes' rhyme stops naming what each one looks at.

Before, the sign said "the Fisher keeps watch on his pond, the Reader looks up to the gazebo, Sleepy faces
the glasshouse": point each at the thing named. Now two of the three need working out:

  * the Fisher still wants his pond (the easy one, to show how the plinths turn);
  * the Reader "mustn't have the sun in his eyes": he reads with his back to it, facing the way his own
    shadow falls. The sun is turned to shine due west (yaw 90) so the shadows lie along a plinth step;
  * Sleepy "can't abide the cockerel": turn his back on the weathervane cockerel added to the gazebo roof.

The Reader starts facing the gazebo (his old answer) and Sleepy facing it (a cockerel stare).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Builder, S, psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "scenes", "levels", "greenhouse.tscn")
SUN_YAW = 90.0
FINIAL = (8.5, 5.95, 18.4)
GNOMES = {"Fisher": (-3.4, 15.6), "Reader": (-2.4, 18.6), "Sleepy": (-4.2, 6.6)}
POND = (-6.5, 11.0)
RHYME = ("Shed's locked till my gnomes are minded.\n"
         "The Fisher's heart is in his pond;\n"
         "the Reader mustn't have the sun in his eyes;\n"
         "and Sleepy can't abide the cockerel.\n— W.")


def heading(dx, dz):
    return math.degrees(math.atan2(dx, dz))


def step(deg, tight=True):
    s = deg / 45.0
    assert not tight or abs(s - round(s)) < 0.15, deg  # close to a plinth step, never between two
    return round(s) % 8


def targets():
    fx, fz = GNOMES["Fisher"]
    fisher = step(heading(POND[0] - fx, POND[1] - fz), tight=False)  # a pond is wide
    # A directional light shines along its -Z; turned by yaw, that's heading yaw - 180. Shadows fall that way.
    reader = step(SUN_YAW - 180.0)
    sx, sz = GNOMES["Sleepy"]
    sleepy = step(heading(FINIAL[0] - sx, FINIAL[2] - sz) + 180.0)
    return {"Fisher": fisher, "Reader": reader, "Sleepy": sleepy}


def main():
    t = open(PATH).read()
    tg = targets()
    starts = {"Fisher": None, "Reader": step(heading(8.5 - GNOMES["Reader"][0], 18.4 - GNOMES["Reader"][1])),
              "Sleepy": (tg["Sleepy"] + 4) % 8}
    for nm, target in tg.items():
        hdr = f'[node name="{nm}" type="Node3D" parent="Courtyard/Gnomes"]'
        t = set_prop(t, hdr, "target", str(target))
        if starts[nm] is not None:
            assert starts[nm] != target
            t = set_prop(t, hdr, "step", str(starts[nm]))
    t = set_prop(t, '[node name="Sun" type="DirectionalLight3D" parent="."]', "rotation_degrees",
                 f"Vector3(-32, {SUN_YAW:g}, 0)")
    sign = '[node name="GnomeRhyme" type="Node3D" parent="Courtyard"]'
    t = set_prop(t, sign, "clue_text", q(RHYME.replace("\n", " ")))
    t = set_prop(t, '[node name="Text" type="Label3D" parent="Courtyard/GnomeRhyme"]', "text", q(RHYME))
    t = set_prop(t, '[node name="Gnomes" type="Node" parent="Hints"]', "tiers", psa([
        "Three garden gnomes stand round the lawn on plinths that turn. The sign by the potting shed door "
        "has a rhyme about them.",
        "Each gnome has to face the right way. The Fisher is easy: his pond. The other two lines say what "
        "each must NOT look at.",
        "Read with the sun behind you: every shadow in the garden points away from the sun. Look up at the "
        "gazebo roof for the cockerel.",
        "The Fisher faces the lily pond. The Reader faces the way his own shadow falls. Sleepy turns his back "
        "on the gazebo's weathervane."]))

    # The weathervane: an iron cockerel on a spindle above the gazebo's finial, with compass arms.
    b = Builder()
    iron = b.sub("vane_iron", "StandardMaterial3D", albedo_color=(0.1, 0.09, 0.08, 1), roughness=0.5, metallic=0.4)
    comb = b.sub("vane_comb", "StandardMaterial3D", albedo_color=(0.75, 0.12, 0.08, 1), roughness=0.5)
    v = b.N("Weathervane", "Node3D", "Courtyard/Gazebo", position=FINIAL)
    b.mesh("Spindle", v, b.cyl("vane_spindle", S(iron), 0.015, 0.9, seg=8), pos=(0, 0.45, 0))
    for k, rot in enumerate((0, 90)):
        b.mesh(f"Arm{k}", v, b.box("vane_arm", S(iron), (0.7, 0.025, 0.025)), pos=(0, 0.35, 0), rot=(0, rot, 0))
    # The bird faces east along +X, side-on to the garden's long axis, so it reads from the lawn.
    bird = b.N("Cockerel", "Node3D", v, position=(0, 1.0, 0), scale=(1.7, 1.7, 1.7))
    b.mesh("Body", bird, b.sub("vane_body", "SphereMesh", material=S(iron), radius=0.2, height=0.3),
           pos=(0, 0, 0), scale=(1.2, 0.9, 0.18))
    b.mesh("Neck", bird, b.box("vane_neck", S(iron), (0.1, 0.24, 0.04)), pos=(0.2, 0.18, 0), rot=(0, 0, -20))
    b.mesh("Head", bird, b.sub("vane_head", "SphereMesh", material=S(iron), radius=0.08, height=0.16),
           pos=(0.26, 0.32, 0), scale=(1, 1, 0.4))
    b.mesh("Beak", bird, b.cyl("vane_beak", S(iron), 0.0, 0.08, seg=6, r2=0.03), pos=(0.36, 0.32, 0),
           rot=(0, 0, -90))
    b.mesh("Comb", bird, b.box("vane_comb", S(comb), (0.12, 0.08, 0.03)), pos=(0.25, 0.41, 0))
    b.mesh("Wattle", bird, b.box("vane_wattle", S(comb), (0.04, 0.07, 0.03)), pos=(0.31, 0.25, 0))
    for k, (ang, ln) in enumerate(((35, 0.38), (55, 0.42), (75, 0.34))):
        b.mesh(f"Tail{k}", bird, b.box(f"vane_tail{k}", S(iron), (0.07, ln, 0.03)),
               pos=(-0.22 - 0.08 * math.sin(math.radians(ang)), 0.12 + ln * 0.35, 0), rot=(0, 0, ang))
    for k, dz in enumerate((-0.03, 0.03)):
        b.mesh(f"Leg{k}", bird, b.box("vane_leg", S(iron), (0.025, 0.14, 0.025)), pos=(0.02, -0.2, dz))
    t = b.apply(t)
    open(PATH, "w").write(t)
    print("gnome targets", tg, "starts", starts)


if __name__ == "__main__":
    main()
