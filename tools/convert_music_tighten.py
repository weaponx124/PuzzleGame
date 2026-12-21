"""One-off: tighten the Music Wing (tier 3) so it sits above the Gadget Room on the difficulty curve.

* The duet: the music box used to play the duet's tune exactly as the organ and piano must play it,
  so the duet was a copy job. The box now has a "patent retrograde movement" (engraved inside its
  lid; its crank turns the wrong way round): it plays the tune last note first. Played as heard, the
  duet goes wrong on the first note; players must turn the tune round, then share it out organ,
  piano, organ... The duet also gets a GuessGuard (scripts/puzzles/duet.gd), so the six notes can't
  be found by trying keys one at a time.
* The glasses: the card no longer says "More water, lower note": pour and tap to find out.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import Builder, Raw, pia, psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "scenes", "levels", "music_room.tscn")
DUET = [4, 2, 3, 1, 2, 0]
BOX = list(reversed(DUET))
GEMS = ["ruby", "amber", "emerald", "sapphire", "amethyst", "pearl"]
assert BOX[0] != DUET[0]  # played as heard, the duet fails on its first note

t = open(PATH).read()
WINDER = '[node name="Winder" type="Node3D" parent="MusicBox"]'
t = set_prop(t, WINDER, "tune", pia(BOX))
t = set_prop(t, WINDER, "crank_turn", Raw("720.0"))
t = set_prop(t, '[node name="MusicBox" type="Node3D" parent="."]', "clue_text", q(
    "An inlaid music box with a row of six jewels across its front. Engraved inside the lid: "
    "\"Whitlock's Patent Retrograde Movement\". Its pinned cylinder is gone, and so is the key that "
    "winds it."))
b = Builder()
b.label("Maker", "MusicBox/LidHinge", "WHITLOCK'S PATENT\nRETROGRADE MOVEMENT", (0, -0.0045, 0.09),
        px=0.0002, fs=64, color=(0.95, 0.78, 0.4, 1), rot=(90, 0, 0))
t = b.apply(t)
t = set_prop(t, '[node name="Organ" type="Node" parent="Hints"]', "tiers", psa([
    "The organ's keys are the colours of the music box jewels, and so are the piano's.",
    "\"The organ leads; the piano answers\": the tune alternates, organ first, then piano, then organ.",
    "Read the engraving inside the music box lid. A retrograde movement runs backwards, like a planet "
    "that seems to wander back across the sky.",
    "The box plays the duet last note first. Turn its tune round, then share it out: organ, piano, "
    "organ, piano...",
    ", ".join(f"{GEMS[n].capitalize() if i == 0 else GEMS[n]} ({'organ' if i % 2 == 0 else 'piano'})"
              for i, n in enumerate(DUET)) + ".",
    "Together, each note follows quickly on the last. Playing alone? Take your time: walk between "
    "them."]))
GLASSES = '[node name="DrinksCabinet" type="Node3D" parent="."]'
if GLASSES in t:
    t = set_prop(t, GLASSES, "clue_text", q(
        "Six crystal glasses on the drinks cabinet, three tied with ribbons: ruby, emerald, sapphire. "
        "A card: \"Each ribbon sings with the organ pipe of its own colour.\""))
open(PATH, "w").write(t)
print("music box plays", [GEMS[n] for n in BOX], "; the duet is", [GEMS[n] for n in DUET])
