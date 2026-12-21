"""One-off: the harp's tune is worked out by eye, not by ear.

Playtest: "hard to make out the tone and it doesn't feel like solving anything". The record used to
hum the tune. Now Whitlock only talks about it: the song "settled outside my window" one morning and
he painted it. His painting in the parlour shows birds on five wires, longest at the bottom: the
harp's five strings laid on their side. The songbirds, left to right, are the tune. The crows are
traps: the record says no crow ever sang a note.

The picture and the tune both come from PERCH in tools/gen_music_textures.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from gen_music_textures import PERCH, SONG  # noqa: E402
from tscn_build import E, Builder, Raw, S, pia, psa, q, set_prop  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, "scenes", "levels", "music_room.tscn")
NAMES = ["red", "silver", "gold", "blue", "green"]  # longest to shortest


def inside(tune, seq):
    return any(seq[i:i + len(tune)] == tune for i in range(len(seq) - len(tune) + 1))


everyone = [w for w, _x, _c in PERCH]
assert not inside(SONG, everyone), "playing the crows too must not work"
assert SONG != SONG[::-1] and SONG != [4 - w for w in SONG]

t = open(PATH).read()
b = Builder()
b.ext("Texture2D", "res://assets/textures/generated/harp_song.png", "tex_harp_song")
b.sub("harp_song_mat", "StandardMaterial3D", albedo_texture=E("tex_harp_song"), roughness=0.85)
b.sub("harp_song_face", "QuadMesh", material=S("harp_song_mat"), size=Raw("Vector2(0.8, 0.48)"))
n = b.N("HarpSong", "Node3D", position=(-5.05, 1.62, -3.48), script=E("inspectable"),
        view_offset=(0, 0, 0.72), prompt=q("Look at the painting"),
        clue_title=q("Her Song, One Morning"),
        clue_text=q("A painting signed W., hung in the parlour: birds resting on five wires between two "
                    "leaning masts, the lowest wire the longest. A curl of wrought iron like a treble clef hangs at their left end. Most are little brown songbirds; two are "
                    "crows."))
b.mesh("Frame", n, "print_frame")
b.mesh("Face", n, "harp_song_face", pos=(0, 0, 0.0155))
b.N("Shell", "StaticBody3D", n, collision_layer=3, collision_mask=0)
b.N("Shape", "CollisionShape3D", n + "/Shell", shape=S("print_shape"))
t = b.apply(t)

t = set_prop(t, '[node name="Strings" type="Node3D" parent="Harp"]', "tune", pia(SONG))
crank = '[node name="Crank" type="Node3D" parent="Gramophone"]'
t = set_prop(t, crank, "transcript", q(
    "A crackle, then Lord Whitlock's voice, thin and far away: \"If you can hear this, you found my "
    "needles, so you are my apprentice or a thief. Either way: my harp keeps the piano's key, and she "
    "opens only for her own song. I never wrote it down. One morning it simply settled outside my "
    "window, and I painted it just as I'd have written it down, before it could fly away. I let the crows stay in the picture, though no "
    "crow ever sang a note in his life.\""))
t = set_prop(t, crank, "slow_transcript", q(
    "A crackle, then a voice so slow and deep it could be a foghorn: Lord Whitlock, dragged through "
    "treacle. \"If... you... can... hear... this...\" The rest is one long groan. Something's not right "
    "with the playing."))
t = set_prop(t, crank, "fast_transcript", q(
    "A crackle, then Lord Whitlock's voice, squeaky and gabbling like a mouse's, far too quick to catch "
    "a word. Something's not right with the playing."))
t = set_prop(t, '[node name="Harp" type="Node" parent="Hints"]', "tiers", psa([
    "The harp opens for her own song. Whitlock's record on the gramophone says where he kept it.",
    "He painted the song. The picture hangs in the parlour, beside the drinks cabinet: one of you can "
    "call it out from there.",
    "Five wires, five strings. The lowest wire is the longest, and so is the red string. The birds are "
    "the notes, read from left to right.",
    "Leave out the two crows: no crow ever sang a note.",
    "Pluck " + ", ".join(NAMES[i] for i in SONG) + ". The key in the case at the harp's foot opens the "
    "piano's fallboard."]))
open(PATH, "w").write(t)
print("harp song:", [NAMES[i] for i in SONG], "with crows:", [NAMES[i] for i in everyone])
