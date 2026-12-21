"""One-off: tighten the flower clock (tier 4) so it needs a chain of clues, not three numbers read off.

Before, each plant label said "Opens at N o'clock" and the planting plan said which flower grows in
which ring: two lookups. Now the labels time their flowers against each other, and only the almanac
gives an anchor, through the cockerel weathervane already on the gazebo roof:

* Morning glory: opens at cock-crow.            almanac: the cockerel crows at five  → V
* Pot marigold: opens four hours after the morning glory                            → IX
* Water lily: opens two hours before the marigold                                   → VII

Rings (outer, middle, inner) = morning glory, marigold, water lily, as before: V, IX, VII.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "scenes", "levels", "greenhouse.tscn")

COCK = 5
glory = COCK
marigold = glory + 4
lily = marigold - 2
assert (glory, marigold, lily) == (5, 9, 7)  # the CodeLock's 4, 8, 6 (zero-based)

t = open(PATH).read()
t = set_prop(t, '[node name="GloryLabel" type="Node3D" parent="."]', "text", q(
    "Ipomoea purpurea\nMorning glory\n\nOpens at cock-crow."))
t = set_prop(t, '[node name="MarigoldLabel" type="Node3D" parent="MarigoldBed"]', "text", q(
    "Calendula officinalis\nPot marigold\n\nOpens four hours after the morning glory."))
t = set_prop(t, '[node name="LilyLabel" type="Node3D" parent="."]', "text", q(
    "Nymphaea alba\nWhite water lily\n\nOpens two hours before the marigold."))
t = set_prop(t, '[node name="Almanac" type="Node3D" parent="PottingBench"]', "text", q(
    "THE GARDENER'S ALMANAC\nwith notes by Lord Whitlock\n\n\"A flower clock keeps time without a "
    "spring: each bloom opens at its own hour of the morning.\"\n\nIn the margin: \"Mine keeps the valve "
    "wheel for the water main. Set each ring to the hour its flower opens. Which flower grows in which "
    "ring I painted on the planting plan; the labels in the beds keep the hours, after a fashion. A "
    "burglar would need all of it.\"\n\nLower down: \"The old cockerel on the gazebo crows at five sharp, "
    "and the whole garden wakes by him.\""))
t = set_prop(t, '[node name="Clock" type="Node" parent="Hints"]', "tiers", psa([
    "The flower clock's rings have lost their paint. Which flower belongs to which ring?",
    "The planting plan over the potting bench paints the clock bed: purple trumpets outside, orange in "
    "the middle, white lilies inside.",
    "Purple trumpets: the morning glory on the trellis. Orange: the marigold bed. White: the water lily "
    "in the pond.",
    "The labels time each flower against another. Start from the one that opens at cock-crow: the "
    "almanac on the potting bench says when the cockerel crows.",
    "Cock-crow is five: morning glory V. The marigold four hours later, IX. The lily two hours before "
    "the marigold, VII.",
    "Outer ring V, middle ring IX, inner ring VII."]))
open(PATH, "w").write(t)
print("flower clock:", glory, marigold, lily)
