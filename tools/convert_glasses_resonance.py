"""One-off: make the parlour's musical glasses readable as a puzzle.

Playtest: "i cannot figure out that puzzle, what is it expecting". Matching a glass to an organ note
by ear, a room away, with no confirmation, was opaque. Now:

* Sympathetic resonance: the GlassSet listens to the organ (`organ`); when a key sounds, any glass
  tuned to that note hums along softly and shimmers (TuneGlass.resonate).
* The card said "the organ pipe of its own colour", but the organ's pipes are brass; only its keys
  are coloured. It now says "key".
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import Raw, psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "scenes", "levels", "music_room.tscn")
t = open(path := PATH).read()
t = set_prop(t, '[node name="Glasses" type="Node3D" parent="DrinksCabinet"]', "organ",
             Raw('NodePath("../../OrganKeys/Keys")'))
t = set_prop(t, '[node name="CardText" type="Label3D" parent="DrinksCabinet"]', "text",
             q("Each ribbon sings with the\norgan key of its own colour.\n— Lady W."))
t = set_prop(t, '[node name="DrinksCabinet" type="Node3D" parent="."]', "clue_text", q(
    "Six crystal glasses on the drinks cabinet, three tied with ribbons: ruby, emerald, sapphire. "
    "A card: \"Each ribbon sings with the organ key of its own colour.\""))
t = set_prop(t, '[node name="Glasses" type="Node" parent="Hints"]', "tiers", psa([
    "Six glasses on the parlour's drinks cabinet, three tied with ribbons. The card beside them says "
    "each ribbon sings with the organ key of its own colour.",
    "The organ in the music room has six gem-coloured keys. Pour water in or out of a ribboned glass "
    "(scroll, drag up and down, or LB/RB) until it sings the same note as the organ key of its colour.",
    "When a glass is tuned to the note being played on the organ, it hums along and its water "
    "shivers. Quickest with one of you at the organ and one at the glasses.",
    "Ruby is the organ's lowest key: fill the ruby glass right up (5). Emerald: 3. Sapphire: 2."]))
open(path, "w").write(t)
print("glasses: resonance wired, card says key")
