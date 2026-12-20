"""One-off: the gramophone gets a speed knob, and the harp tune needs it set right.

Before, the record hummed the harp's four notes and you plucked them by ear: one step. Now the knob on
the cabinet front (33 / 45 / 78 r.p.m.) starts at 45, so Whitlock's voice drawls like a foghorn and
the notes come out far below anything the harp can play. The record's own label says 78: turn the
knob to 78 and the voice and the tune come right (`record_heard` only then).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Builder, Raw, S, psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "scenes", "levels", "music_room.tscn")
KNOB = (0.05, 0.1, 0.15)  # on the cabinet's front, right of centre (Gramophone space)

t = open(PATH).read()
b = Builder()
b.ext("Script", "res://scripts/puzzles/gramophone_speed.gd", "gramophone_speed")
dark = b.sub("knob_dark", "StandardMaterial3D", albedo_color=(0.12, 0.08, 0.06, 1), roughness=0.5)
k = b.N("SpeedKnob", "Node3D", "Gramophone", position=KNOB, scale=(0.65, 0.65, 0.65),
        script=E("gramophone_speed"), index=1)
b.mesh("Plate", k, b.cyl("speed_plate", E("mat_brass"), 0.055, 0.006, seg=24), rot=(90, 0, 0))
ptr = b.N("Pointer", "Node3D", k, position=(0, 0, 0.006))
b.mesh("Needle", ptr, b.box("speed_needle", S(dark), (0.008, 0.04, 0.006)), pos=(0, 0.02, 0))
b.mesh("Hub", k, b.cyl("speed_hub", S(dark), 0.012, 0.014, seg=12), pos=(0, 0, 0.006), rot=(90, 0, 0))
for txt, ang in (("33", 50.0), ("45", 0.0), ("78", -50.0)):
    a = math.radians(ang)
    b.label(f"Mark{txt}", k, txt, (round(-math.sin(a) * 0.04, 4), round(math.cos(a) * 0.04, 4), 0.0035),
            px=0.0002, fs=64, color=(0.1, 0.06, 0.04, 1))
b.hitbox(k, b.boxshape("speed_shape", (0.11, 0.11, 0.04)))
# The record's own label: 78.
b.label("Speed", "Gramophone/Turntable", "78", (0, 0.0035, 0.012), px=0.00022, fs=80,
        color=(0.96, 0.86, 0.5, 1), rot=(-90, 0, 0))
b.label("Rpm", "Gramophone/Turntable", "r.p.m.", (0, 0.0035, -0.016), px=0.00012, fs=64,
        color=(0.96, 0.86, 0.5, 1), rot=(-90, 0, 0))
t = b.apply(t)

crank = '[node name="Crank" type="Node3D" parent="Gramophone"]'
t = set_prop(t, crank, "speed_knob", Raw('NodePath("../SpeedKnob")'))
t = set_prop(t, crank, "slow_transcript", q(
    "A crackle, then a voice so slow and deep it could be a foghorn: Lord Whitlock, dragged through treacle. "
    "\"If... you... can... hear... this...\" Four low, groaning notes, far below anything the harp can play, "
    "and the record runs out. Something's not right with the playing."))
t = set_prop(t, crank, "fast_transcript", q(
    "A crackle, then Lord Whitlock's voice, squeaky and gabbling like a mouse's. Four shrill notes, higher "
    "than any of the harp's strings, and the record whirls to its end. Something's not right with the "
    "playing."))
g = '[node name="Gramophone" type="Node3D" parent="."]'
t = set_prop(t, g, "clue_text", q(
    "A record waits on the turntable, labelled in Whitlock's hand: \"For whoever gets this far\", and "
    "\"78 r.p.m.\" round the spindle. A speed knob on the cabinet front reads 33, 45 and 78. The tone arm "
    "has no needle."))
t = set_prop(t, '[node name="Gramophone" type="Node" parent="Hints"]', "tiers", psa([
    "The gramophone on the cabinet has a record but no needle.",
    "The needle tin is shut in the parlour's drinks cabinet. The musical glasses on top of it open it.",
    "Fit the needles to the tone arm (look at the gramophone, holding the tin), then turn the crank and "
    "listen.",
    "If Whitlock sounds like a foghorn or a mouse, the record is playing at the wrong speed. The label in "
    "the middle of the record says 78: set the knob on the front to 78."]))
open(PATH, "w").write(t)
print("gramophone: speed knob added")
