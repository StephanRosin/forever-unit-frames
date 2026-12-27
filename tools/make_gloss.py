#!/usr/bin/env python3
"""Writes the three bar textures the addon ships (Media/*Bar.tga),
our own drawing. No dependencies beyond the standard library.

256 x 32, uncompressed 32-bit TGA, opaque greys (the bar's colour
multiplies them), every column the same so a bar can end anywhere: a
bright rim, a sheen fading towards the middle, a soft step into the
darker lower half and light coming back at the bottom.

Run from the repository root:  python3 tools/make_gloss.py
The output is deterministic; re-running it must not change the file.
"""
import os
import struct

WIDTH, HEIGHT = 256, 32


def smooth(a, b, v):
    t = min(1.0, max(0.0, (v - a) / (b - a)))
    return t * t * (3 - 2 * t)


def grey(v):
    """Brightness at height v: 0 the top edge, 1 the bottom edge."""
    sheen = 1.0 - 0.20 * smooth(0.0, 0.46, v)
    depth = 0.60 + 0.24 * smooth(0.55, 1.0, v)
    step = smooth(0.42, 0.54, v)
    value = sheen * (1 - step) + depth * step
    return value * (1 - 0.22 * smooth(0.94, 1.0, v))


def silk(v):
    """Almost flat, lit from above."""
    return 1 - 0.14 * smooth(0.0, 1.0, v)


def ridge(v):
    """Two curved faces with a narrow highlight near the top."""
    top = 0.70 + 0.30 * smooth(0, 0.14, v)
    return top - 0.38 * smooth(0.14, 0.85, v) + 0.16 * smooth(0.85, 1, v)


def write(name, brightness):
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media", name + "Bar.tga")
    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, WIDTH, HEIGHT, 32, 8)
    rows = []
    for y in range(HEIGHT - 1, -1, -1):  # bottom row first
        c = round(brightness((y + 0.5) / HEIGHT) * 255)
        rows.append(bytes((c, c, c, 255)) * WIDTH)
    with open(path, "wb") as fh:
        fh.write(header + b"".join(rows))


if __name__ == "__main__":
    write("Gloss", grey)
    write("Silk", silk)
    write("Ridge", ridge)
