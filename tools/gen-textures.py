#!/usr/bin/env python3
"""Generates the panel textures in shell/assets/textures/ (Settings → Appearance → Texture).

Each one is a 128×128 tile that repeats without seams: white, with the pattern in
the alpha channel. components/Surface.qml tints it with the text color (light on
dark themes, dark on light ones) and draws it faintly over the panel's color.

Plain Python (no libraries), with a fixed seed: running it again gives the same
files. Usage: python3 tools/gen-textures.py
"""
import math
import random
import struct
import zlib
from pathlib import Path

SIZE = 128
OUT = Path(__file__).resolve().parent.parent / "shell" / "assets" / "textures"


def write_png(path, alpha):
    """alpha: SIZE×SIZE values 0–255 → a white RGBA PNG"""
    raw = b"".join(b"\x00" + bytes(v for a in row for v in (255, 255, 255, a)) for row in alpha)

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(raw, 9))
           + chunk(b"IEND", b""))
    path.write_bytes(png)


def clamp(v):
    return max(0, min(255, round(v)))


def grain(rng):
    # Film grain: every pixel random, more faint specks than strong ones
    return [[clamp(rng.random() ** 2 * 160) for _ in range(SIZE)] for _ in range(SIZE)]


def value_noise(rng, cells):
    """Smooth noise from a cells×cells random grid, wrapping at the edges (seamless)"""
    grid = [[rng.random() for _ in range(cells)] for _ in range(cells)]
    step = SIZE / cells

    def at(x, y):
        gx, gy = x / step, y / step
        x0, y0 = int(gx), int(gy)
        fx, fy = gx - x0, gy - y0
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)   # smoothstep
        a = grid[y0 % cells][x0 % cells]
        b = grid[y0 % cells][(x0 + 1) % cells]
        c = grid[(y0 + 1) % cells][x0 % cells]
        d = grid[(y0 + 1) % cells][(x0 + 1) % cells]
        return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy

    return [[at(x, y) for x in range(SIZE)] for y in range(SIZE)]


def paper(rng):
    # Paper: faint cloudy fibers (noise in four sizes, finer ones weaker) plus
    # fine grain, so no single size shows as blocks
    octaves = [(value_noise(rng, cells), weight) for cells, weight in ((4, 0.35), (8, 0.3), (16, 0.2), (32, 0.15))]
    return [[clamp(sum(n[y][x] * w for n, w in octaves) ** 2.2 * 190 + rng.random() ** 2 * 60)
             for x in range(SIZE)] for y in range(SIZE)]


def dots(rng):
    # A grid of small round dots, 8 px apart (antialiased: 4×4 samples per pixel)
    gap, r = 8, 1.1
    alpha = []
    for y in range(SIZE):
        row = []
        for x in range(SIZE):
            hits = 0
            for sy in range(4):
                for sx in range(4):
                    px, py = x + (sx + 0.5) / 4, y + (sy + 0.5) / 4
                    cx, cy = (px // gap) * gap + gap / 2, (py // gap) * gap + gap / 2
                    hits += math.hypot(px - cx, py - cy) <= r
            row.append(clamp(hits / 16 * 255))
        alpha.append(row)
    return alpha


OUT.mkdir(parents=True, exist_ok=True)
for name, make in (("grain", grain), ("paper", paper), ("dots", dots)):
    write_png(OUT / f"{name}.png", make(random.Random(name)))
    print(f"{OUT / name}.png")
