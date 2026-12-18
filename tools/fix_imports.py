#!/usr/bin/env python3
"""Pre-set the 3D import options on every texture under assets/.

Godot imports new textures with 2D defaults, then notices they're used in 3D and re-imports them
(mipmaps, VRAM compression, normal-map and roughness settings). On a fresh clone that second
pass runs for ~200 files at once and the editor logs "Task 'reimport' already exists" errors.
Writing the final settings into the committed .import files up front means one quiet import.
Run after adding textures or models (it mirrors what the editor itself would write).
"""
import glob
import json
import os
import re
import struct

ROOT = os.path.join(os.path.dirname(__file__), "..")


def glb_json(path):
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n])


def set_opt(text, key, value):
    pat = r"(?m)^%s=.*$" % re.escape(key)
    if re.search(pat, text):
        return re.sub(pat, lambda _: f"{key}={value}", text)
    return text.rstrip("\n") + f"\n{key}={value}\n"


def main():
    plan = {}  # res path -> {"normal": bool, "rough_src": str|None}
    for d in glob.glob(os.path.join(ROOT, "assets/textures/*")):
        for f in glob.glob(os.path.join(d, "*.jpg")) + glob.glob(os.path.join(d, "*.png")):
            res = "res://" + os.path.relpath(f, ROOT)
            nor = "_nor_" in f
            plan[res] = {"normal": nor, "rough_src": res if nor else None}
    for glb in glob.glob(os.path.join(ROOT, "assets/models/*/*.glb")):
        j = glb_json(glb)
        base = os.path.splitext(glb)[0]
        def img(i):
            for ext in (".jpg", ".png"):
                p = f"{base}_{i}{ext}"
                if os.path.exists(p):
                    return "res://" + os.path.relpath(p, ROOT)
            return None
        tex = j.get("textures", [])
        for i in range(len(j.get("images", []))):
            r = img(i)
            if r:
                plan.setdefault(r, {"normal": False, "rough_src": None})
        for m in j.get("materials", []):
            nt = m.get("normalTexture")
            nor = img(tex[nt["index"]]["source"]) if nt else None
            if nor:
                plan[nor] = {"normal": True, "rough_src": nor}
            mr = m.get("pbrMetallicRoughness", {}).get("metallicRoughnessTexture")
            if mr and nor:
                r = img(tex[mr["index"]]["source"])
                if r and not plan[r]["normal"]:
                    plan[r]["rough_src"] = nor
    changed = 0
    for res, p in plan.items():
        path = os.path.join(ROOT, res[len("res://"):]) + ".import"
        if not os.path.exists(path):
            continue
        t0 = t = open(path).read()
        t = set_opt(t, "compress/mode", 2)
        t = set_opt(t, "mipmaps/generate", "true")
        t = set_opt(t, "detect_3d/compress_to", 0)
        if p["normal"]:
            t = set_opt(t, "compress/normal_map", 1)
        if p["rough_src"]:
            t = set_opt(t, "roughness/mode", 1)
            t = set_opt(t, "roughness/src_normal", '"%s"' % p["rough_src"])
        if t != t0:
            open(path, "w").write(t)
            changed += 1
    print(f"updated {changed} of {len(plan)} texture imports")


if __name__ == "__main__":
    main()
