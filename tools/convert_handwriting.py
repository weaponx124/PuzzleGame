#!/usr/bin/env python3
"""Make the handwritten labels (NothingYouCouldDo) readable in every room.

The labels were rendered at 40-64 px and scaled down, so the thin pen strokes blurred and paled.
Each one is now rendered at up to 3x the resolution at the same size on the paper (font_size up,
pixel_size down), with an outline in its own ink colour to thicken the strokes, and dark ink a
little darker. Labels already converted (outline_size > 0) are left alone, so it can be re-run.

    python3 tools/convert_handwriting.py scenes/levels/*.tscn

`handwriting()` is also used by the room generators for new labels.
"""
import re
import sys

MAX_FONT = 160
STROKE = 0.08  # outline width as a share of the font size


def handwriting(font_size, pixel_size, color):
    """New (font_size, pixel_size, outline_size, color) for a handwritten label."""
    k = max(1.0, min(3.0, MAX_FONT / font_size))
    fs = int(round(font_size * k))
    ps = pixel_size * font_size / fs
    r, g, b, a = color
    if 0.3 * r + 0.59 * g + 0.11 * b < 0.35:  # dark ink: darker still
        r, g, b = r * 0.6, g * 0.6, b * 0.6
    return fs, ps, max(2, int(round(fs * STROKE))), (r, g, b, a)


def fmt(v):
    return ("%.6f" % v).rstrip("0").rstrip(".")


def convert(path):
    s = open(path).read()
    if 'path="res://assets/fonts/NothingYouCouldDo-Regular.ttf"' not in s:
        return 0
    font_id = re.search(r'path="res://assets/fonts/NothingYouCouldDo-Regular.ttf" id="([^"]+)"', s).group(1)
    blocks = s.split("\n[")
    n = 0
    for i, blk in enumerate(blocks):
        head = blk.split("\n", 1)[0]
        if 'type="Label3D"' not in head or f'font = ExtResource("{font_id}")' not in blk:
            continue
        ol = re.search(r"\noutline_size = (\d+)", blk)
        if ol and int(ol.group(1)) > 0:
            continue
        fs_m = re.search(r"\nfont_size = (\d+)", blk)
        ps_m = re.search(r"\npixel_size = ([\d.e-]+)", blk)
        col_m = re.search(r"\nmodulate = Color\(([^)]*)\)", blk)
        fs0 = int(fs_m.group(1)) if fs_m else 32
        ps0 = float(ps_m.group(1)) if ps_m else 0.005
        col = tuple(float(c) for c in col_m.group(1).split(",")) if col_m else (1.0, 1.0, 1.0, 1.0)
        fs, ps, ol_size, c = handwriting(fs0, ps0, col)
        cs = "Color(%s)" % ", ".join(fmt(v) for v in c)
        w_m = re.search(r"\nwidth = ([\d.]+)", blk)  # autowrap width is in pixels: scale it too
        if w_m:
            blk = blk.replace(w_m.group(0), "\nwidth = %.1f" % (float(w_m.group(1)) * fs / fs0))
        blk = re.sub(r"\nfont_size = \d+", "", blk)
        blk = re.sub(r"\npixel_size = [\d.e-]+", "", blk)
        blk = re.sub(r"\noutline_size = \d+", "", blk)
        blk = re.sub(r"\nmodulate = Color\([^)]*\)", "", blk)
        blk = blk.rstrip("\n") + "\npixel_size = %s\nfont_size = %d\noutline_size = %d\nmodulate = %s\noutline_modulate = %s\n" % (
            fmt(ps), fs, ol_size, cs, cs)
        blocks[i] = blk
        n += 1
    open(path, "w").write("\n[".join(blocks))
    return n


if __name__ == "__main__":
    for p in sys.argv[1:]:
        print(p, convert(p))
