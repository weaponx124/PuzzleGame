#!/usr/bin/env python3
"""Swap inline materials in a hand-written .tscn for shared library materials.

usage: tools/use_materials.py scene.tscn sub_id=library_name [sub_id=library_name ...]
Removes `[sub_resource type="StandardMaterial3D" id="sub_id"]` and points every
SubResource("sub_id") at res://materials/library_name.tres instead. Idempotent.
"""
import re
import sys


def main():
    path, pairs = sys.argv[1], [a.split("=", 1) for a in sys.argv[2:]]
    s = open(path).read()
    for sub, lib in pairs:
        ext_id = "mat_" + lib
        block = re.compile(r'\[sub_resource type="StandardMaterial3D" id="%s"\]\n(?:[^\[\n].*\n)*\n?' % re.escape(sub))
        s, n = block.subn("", s)
        s = s.replace('SubResource("%s")' % sub, 'ExtResource("%s")' % ext_id)
        if 'id="%s"]' % ext_id not in s:
            line = '[ext_resource type="Material" path="res://materials/%s.tres" id="%s"]\n' % (lib, ext_id)
            exts = list(re.finditer(r'^\[ext_resource .*\]\n', s, re.M))
            at = exts[-1].end() if exts else s.index("\n") + 1
            if not exts:
                line = "\n" + line
            s = s[:at] + line + s[at:]
        if n == 0:
            print(f"{path}: note, no inline material '{sub}'")
    open(path, "w").write(s)


if __name__ == "__main__":
    main()
