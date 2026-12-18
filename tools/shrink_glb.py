#!/usr/bin/env python3
"""Downscale the textures (and store opaque ones as JPEG) embedded in .glb files (in place) to at most MAX pixels.

usage: tools/shrink_glb.py [--max 1024] file.glb [...]
Sketchfab models often ship 4K textures; props seen at arm's length don't need them.
Rewrites the binary chunk with new buffer view offsets; geometry is untouched.
"""
import io
import json
import struct
import sys

from PIL import Image


def shrink(path: str, max_px: int) -> None:
    data = open(path, "rb").read()
    magic, version, _ = struct.unpack_from("<III", data, 0)
    assert magic == 0x46546C67 and version == 2, "not a glTF 2 binary"
    off = 12
    chunks = []
    while off < len(data):
        length, ctype = struct.unpack_from("<II", data, off)
        chunks.append((ctype, data[off + 8: off + 8 + length]))
        off += 8 + length
    gltf = json.loads(chunks[0][1])
    binary = chunks[1][1] if len(chunks) > 1 else b""
    image_views = {img["bufferView"]: img for img in gltf.get("images", []) if "bufferView" in img}
    out = bytearray()
    before = len(binary)
    for i, view in enumerate(gltf.get("bufferViews", [])):
        start = view.get("byteOffset", 0)
        blob = binary[start: start + view["byteLength"]]
        if i in image_views:
            img = Image.open(io.BytesIO(blob))
            opaque = img.mode in ("RGB", "L") or (img.mode in ("RGBA", "LA") and img.getchannel("A").getextrema()[0] == 255)
            if max(img.size) > max_px or (opaque and image_views[i].get("mimeType") == "image/png"):
                img.thumbnail((max_px, max_px), Image.LANCZOS)
                buf = io.BytesIO()
                if opaque:
                    img.convert("RGB").save(buf, "JPEG", quality=90)
                    image_views[i]["mimeType"] = "image/jpeg"
                else:
                    img.save(buf, "PNG", optimize=True)
                blob = buf.getvalue()
        while len(out) % 4:
            out.append(0)
        view["byteOffset"] = len(out)
        view["byteLength"] = len(blob)
        out += blob
    while len(out) % 4:
        out.append(0)
    gltf["buffers"][0]["byteLength"] = len(out)
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    total = 12 + 8 + len(js) + 8 + len(out)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(out), 0x004E4942) + out)
    print(f"{path}: {before // 1024} KB -> {len(out) // 1024} KB")


if __name__ == "__main__":
    args = sys.argv[1:]
    max_px = 1024
    if args and args[0] == "--max":
        max_px = int(args[1])
        args = args[2:]
    for p in args:
        shrink(p, max_px)
