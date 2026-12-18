#!/usr/bin/env python3
"""Download the CC0 Poly Haven textures the material library uses into assets/textures/<id>/.

Each texture set gets diff (albedo), nor_gl (OpenGL normal) and arm (AO/rough/metal packed,
which Godot's ORMMaterial3D reads directly). Already-downloaded files are skipped.
Poly Haven assets are CC0: no attribution required, but they're listed in CREDITS.md anyway.
"""
import json
import os
import sys
import urllib.request

ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
# id -> resolution
TEXTURES = {
    "herringbone_parquet": "2k",   # study floor
    "beige_wall_001": "1k",        # walls (tinted per room)
    "white_plaster_02": "1k",      # ceilings
    "wooden_panels": "1k",         # wainscot
    "dark_wood": "2k",             # furniture: mahogany
    "wood_table_001": "1k",        # polished tops
    "brown_leather": "1k",
    "metal_plate_02": "1k",        # iron
    "old_stone_wall": "1k",        # vault, outside
    "brick_wall_001": "1k",        # greenhouse knee walls, pump house
    "checkered_pavement_tiles": "2k",  # greenhouse floor
    "brown_mud_leaves_01": "1k",   # planter soil
    "leafy_grass": "1k",           # the garden outside the glass
}
MAPS = {"Diffuse": "diff", "nor_gl": "nor_gl", "arm": "arm"}


def get(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "puzzlegame-asset-fetch"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def main() -> int:
    only = sys.argv[1:]
    for tid, res in TEXTURES.items():
        if only and tid not in only:
            continue
        files = json.loads(get(f"https://api.polyhaven.com/files/{tid}"))
        out = os.path.join(ROOT, tid)
        os.makedirs(out, exist_ok=True)
        for key, short in MAPS.items():
            path = os.path.join(out, f"{tid}_{short}.jpg")
            if os.path.exists(path):
                continue
            url = files[key][res]["jpg"]["url"]
            with open(path, "wb") as f:
                f.write(get(url))
            print("got", os.path.relpath(path, ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
