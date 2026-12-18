#!/usr/bin/env python3
"""Swap a scene's BoxMesh sub-resources for BevelBoxMesh (chamfered edges).

  python3 tools/bevel_boxes.py scenes/levels/test_room.tscn [--skip id,id]

Bevel is 12% of the box's smallest side, at most 1.5 cm. Boxes using the void material are
skipped (they're openings, meant to be flat).
"""
import re
import sys


def main():
    path = sys.argv[1]
    skip = set()
    if "--skip" in sys.argv:
        skip = set(sys.argv[sys.argv.index("--skip") + 1].split(","))
    s = open(path).read()
    ext = '[ext_resource type="Script" path="res://scripts/art/bevel_box_mesh.gd" id="bevel"]'
    count = 0

    def repl(m):
        nonlocal count
        sid, body = m.group(1), m.group(2)
        if sid in skip or 'mat_void' in body or "void" in body:
            return m.group(0)
        sm = re.search(r"size = Vector3\(([^)]*)\)", body)
        dims = [float(x) for x in sm.group(1).split(",")] if sm else [1, 1, 1]
        b = min(0.015, min(dims) * 0.12)
        count += 1
        return f'[sub_resource type="ArrayMesh" id="{sid}"]\nscript = ExtResource("bevel")\n{body}bevel = {b:.4g}\n'

    s = re.sub(r'\[sub_resource type="BoxMesh" id="([^"]+)"\]\n((?:[^\[\n].*\n)*)', repl, s)
    if count and ext not in s:
        exts = list(re.finditer(r'(?m)^\[ext_resource .*\]\n', s))
        at = exts[-1].end()
        s = s[:at] + ext + "\n" + s[at:]
    open(path, "w").write(s)
    print(f"{path}: {count} boxes bevelled")


if __name__ == "__main__":
    main()
