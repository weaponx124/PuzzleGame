#!/usr/bin/env python3
"""Replace one embedded image in a .glb (in place), e.g. after repainting an extracted texture.

usage: tools/glb_replace_image.py model.glb <image_index> new_image.jpg|png
Godot extracts a model's embedded textures next to it (model_0.jpg, ...); edit that file,
then run this so the .glb and the extracted copy agree and a fresh import keeps the edit.
"""
import json
import struct
import sys


def replace(path: str, index: int, image_path: str) -> None:
    data = open(path, "rb").read()
    off = 12
    chunks = []
    while off < len(data):
        length, ctype = struct.unpack_from("<II", data, off)
        chunks.append(data[off + 8: off + 8 + length])
        off += 8 + length
    gltf = json.loads(chunks[0])
    binary = chunks[1]
    image = gltf["images"][index]
    target = image["bufferView"]
    image["mimeType"] = "image/png" if image_path.lower().endswith(".png") else "image/jpeg"
    new_blob = open(image_path, "rb").read()
    out = bytearray()
    for i, view in enumerate(gltf["bufferViews"]):
        start = view.get("byteOffset", 0)
        blob = new_blob if i == target else binary[start: start + view["byteLength"]]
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
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(out)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(out), 0x004E4942) + out)
    print(f"{path}: image {index} <- {image_path}")


if __name__ == "__main__":
    replace(sys.argv[1], int(sys.argv[2]), sys.argv[3])
