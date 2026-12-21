"""One-off: make the handwritten notes inside close-ups readable full-screen.

Playtest note: "can barely read the text on the poker table. consistent issue". Each multi-line note
that sits inside an Inspectable gets a NotePart child (scripts/interaction/note_part.gd): click it in
the close-up and it opens in the reader; closing the reader goes back to the close-up.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import E, Builder, q  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NOTES = {
    "gadget_room": [("SafePanel/NoteText", "The note on the safe")],
    "music_room": [("CardTable/NoteText", "Lady Whitlock's note"),
                   ("DrinksCabinet/CardText", "The card by the glasses")],
    "greenhouse": [("Courtyard/GnomeRhyme/Text", "The sign on the shed")],
}

for level, notes in NOTES.items():
    path = os.path.join(ROOT, "scenes", "levels", level + ".tscn")
    t = open(path).read()
    b = Builder()
    if 'id="note_part"' not in t:
        b.ext("Script", "res://scripts/interaction/note_part.gd", "note_part")
    for label, title in notes:
        parent, _, name = label.rpartition("/")
        assert f'[node name="{name}" type="Label3D" parent="{parent}"]' in t, label
        assert f'parent="{label}"]' not in t or f'[node name="Read" type="Node3D" parent="{label}"]' not in t
        b.N("Read", "Node3D", label, script=E("note_part"), title=q(title))
    t = b.apply(t)
    open(path, "w").write(t)
    print(level, [n for n, _ in notes])
