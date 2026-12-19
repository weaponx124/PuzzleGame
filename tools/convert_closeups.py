"""Close-up camera pass: point inspect cameras square at what the player has to read or press.

One-off converter (run once): edits the hand-written room scenes in place.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from tscn_build import set_prop  # noqa: E402

LEVELS = os.path.join(os.path.dirname(__file__), "..", "scenes", "levels")

EDITS = {
    "gadget_room.tscn": [
        # The title sat under the cabinet's top rail.
        ('[node name="Title" type="Label3D" parent="RingCabinet/Signal"]', "position", "Vector3(0, 0.17, 0)"),
        # Closer, so the keypad and its read-out fill the view.
        ('[node name="SafePanel" type="Node3D"', "view_offset", "Vector3(0, -0.02, 0.48)"),
        ('[node name="SafePanel" type="Node3D"', "focus_offset", "Vector3(0, 0.03, 0)"),
    ],
    "music_room.tscn": [
        # Square on to the strings instead of along them.
        ('[node name="Harp" type="Node3D"', "view_offset", "Vector3(0.9, 0.62, 0.02)"),
        ('[node name="Harp" type="Node3D"', "focus_offset", "Vector3(0, 0.6, 0.02)"),
        # Closer, so the six coloured jewels are big enough to tell apart; from a little to the
        # right, so the crank on that side stays in view.
        ('[node name="MusicBox" type="Node3D"', "view_offset", "Vector3(0.14, 0.27, 0.32)"),
        ('[node name="MusicBox" type="Node3D"', "focus_offset", "Vector3(0.03, 0.06, 0)"),
        # Keep the fallboard's keyhole in frame, not on the bottom edge.
        ('[node name="PianoKeys" type="Node3D"', "focus_offset", "Vector3(0, 0, 0.13)"),
    ],
    "greenhouse.tscn": [
        # Closer, so the plan's rings and its signed line can be read.
        ('[node name="PlantingPlan" ', "view_offset", "Vector3(0, 0, 0.55)"),
        # The pipe panel's gauge line was 1.4 cm tall (its outlet names sit against the frame).
        ('[node name="Gauge" type="Label3D" parent="PipePanel"]', "pixel_size", "0.0004"),
    ],
}

for name, edits in EDITS.items():
    path = os.path.join(LEVELS, name)
    text = open(path).read()
    for header, prop, value in edits:
        text = set_prop(text, header, prop, value)
    open(path, "w").write(text)
    print(name, len(edits))
