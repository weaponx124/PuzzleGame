"""One-off: tighten the Gadget Room (tier 2) after playtest notes that it sat too close to the Study.

* The telescope: an astronomical telescope shows things upside down, so the clock-tower plaque now
  reads inverted (tools/gen_gadget_textures.py draws it rotated). Read naively, the planet signs give
  7 6 8 1; the year is 1867, read from the other end with each sign turned the right way up.
* The tile puzzle: its tiles carried 1-8. Now they carry the letters of WHITLOCK, shuffled, and a brass
  tag above the frame says "PROPERTY OF ________": put the owner's name in order, row by row.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Builder, psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "scenes", "levels", "gadget_room.tscn")
WORD = "WHITLOCK"
assert len(set(WORD)) == 8  # every tile distinct, so only one arrangement reads right

t = open(PATH).read()
t = set_prop(t, '[node name="Tiles" type="Node3D" parent="TilePuzzle"]', "labels", psa(list(WORD)))
t = set_prop(t, '[node name="TilePuzzle" type="Node3D" parent="."]', "clue_title", q("The tile puzzle"))
t = set_prop(t, '[node name="TilePuzzle" type="Node3D" parent="."]', "clue_text", q(
    "Eight lettered tiles in a brass frame, all jumbled. A tag above: PROPERTY OF ________."))
b = Builder()
tag = b.N("Tag", "Node3D", "TilePuzzle", position=(0, 0.166, 0.012))
b.mesh("Plate", tag, b.box("tile_tag", E("mat_brass"), (0.26, 0.05, 0.004)))
b.label("Text", tag, "PROPERTY OF ________", (0, 0, 0.0025), px=0.00028, font="font_serif", fs=64,
        color=(0.06, 0.035, 0.01, 1))
t = b.apply(t)
t = set_prop(t, '[node name="Tiles" type="Node" parent="Hints"]', "tiers", psa([
    "The tile puzzle on the workbench locks the drawer below it.",
    "The tag above the frame says whose puzzle it is, but the name is left blank. The tiles have the "
    "letters.",
    "Eight letters: the inventor's own name. Slide WHITLOCK into order, left to right and top to "
    "bottom, with the gap bottom-right.",
    "Finish the top row first (W H I), then the left column; solve the last 2×2 by cycling round the "
    "gap."]))
t = set_prop(t, '[node name="Safe" type="Node" parent="Hints"]', "tiers", psa([
    "Read the note on the safe. Which tower?",
    "Through the telescope, the tower's plaque gives the year in planet signs, not digits.",
    "Look at the words on the plaque: a telescope shows everything upside down. Turn the signs the right "
    "way up, and read them from the other end.",
    "The star chart on the east wall puts each planet sign on a ring, counted out from the Sun.",
    "Mercury 1, Neptune 8, Saturn 6, Uranus 7: the code is 1 8 6 7."]))
t = set_prop(t, '[node name="TelescopeView" type="Node3D" parent="."]', "clue_text", q(
    "A brass plaque on the clock tower across the courtyard, upside down in the eyepiece: THE OWL CLUB, "
    "EST. — and where the year should be, four planet signs. Look again to read them."))
open(PATH, "w").write(t)
print("gadget: tiles spell", WORD)
