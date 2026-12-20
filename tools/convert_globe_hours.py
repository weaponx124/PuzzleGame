"""One-off: the Study globe becomes a time-zone deduction.

Before, the letter said "the city of canals": Venice, with nothing to work out. Now Whitlock's watch,
never reset from London, read seven in the morning while the city's bells struck noon, and "every line
from pole to pole is one hour of the sun's road". Five hours ahead of London is five meridian lines
east (the sun rises in the east): Bombay, 72.8° E → step 5. Counting west instead lands on New York.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCENE = os.path.join(ROOT, "scenes", "levels", "study.tscn")
LETTER = ("Sir,\nYou ask where my great idea was born. Not in this study, I assure you, but far from home. "
          "My pocket watch, which I never set from London time, said seven in the morning; the city's "
          "bells were striking noon, and the sun stood over my head.\nOn my globe each line from pole to pole "
          "is one hour of the sun's road. Find my city and you will find what I keep there.\nYour servant,\n"
          "Whitlock")
TARGET = round(72.8 / 15)  # Bombay

t = open(SCENE).read()
t = set_prop(t, '[node name="Letter" type="Node3D" parent="."]', "text", q(LETTER))
t = set_prop(t, '[node name="Text" type="Label3D" parent="Letter"]', "text", q(LETTER))
t = set_prop(t, '[node name="GlobeBox" type="Node3D" parent="."]', "target_step", str(TARGET))
t = set_prop(t, '[node name="Globe" type="Node" parent="Hints"]', "tiers", psa([
    "The big globe by the window has a brass knob on its north pole.",
    "Read the letter on the desk. Whitlock's watch kept London time while the bells kept the city's: how "
    "many hours apart were they?",
    "Noon in the city at seven in London: the city is five hours ahead. The sun comes up in the east, so "
    "places east of London are ahead of it. Count five lines east from London on the globe.",
    "Five lines east of London is Bombay. Spin it under the brass ring, then press the knob."]))
open(SCENE, "w").write(t)
print("globe target step", TARGET)
