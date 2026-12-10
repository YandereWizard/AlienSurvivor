#!/usr/bin/env python3
"""Paint game-scale sprites for Goo Blaster, Probe Rain, and Saucer Shadow."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]


def blank(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(im: Image.Image, x: int, y: int, rgba: tuple[int, int, int, int]) -> None:
    if 0 <= x < im.size[0] and 0 <= y < im.size[1] and rgba[3] > 0:
        p = im.getpixel((x, y))
        if p[3] == 0:
            im.putpixel((x, y), rgba)
        else:
            a = rgba[3] / 255.0
            im.putpixel(
                (x, y),
                (
                    int(p[0] * (1 - a) + rgba[0] * a),
                    int(p[1] * (1 - a) + rgba[1] * a),
                    int(p[2] * (1 - a) + rgba[2] * a),
                    min(255, p[3] + rgba[3]),
                ),
            )


def disc(im: Image.Image, cx: float, cy: float, rx: float, ry: float, col: tuple) -> None:
    w, h = im.size
    for y in range(h):
        for x in range(w):
            u = (x + 0.5 - cx) / max(rx, 0.01)
            v = (y + 0.5 - cy) / max(ry, 0.01)
            d = u * u + v * v
            if d <= 1.0:
                edge = 1.0 - math.sqrt(d)
                a = col[3]
                if edge < 0.18:
                    a = int(a * edge / 0.18)
                hi = max(0.0, 1.0 - ((u + 0.35) ** 2 + (v + 0.4) ** 2) * 0.7)
                r = min(255, int(col[0] + hi * 40))
                g = min(255, int(col[1] + hi * 40))
                b = min(255, int(col[2] + hi * 30))
                put(im, x, y, (r, g, b, a))


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple, rad: int = 0) -> None:
    for y in range(min(y0, y1), max(y0, y1) + 1):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            if rad > 0:
                # cheap rounded: skip far corners
                dx = min(x - min(x0, x1), max(x0, x1) - x)
                dy = min(y - min(y0, y1), max(y0, y1) - y)
                if dx < rad and dy < rad and (rad - dx) ** 2 + (rad - dy) ** 2 > rad * rad:
                    continue
            put(im, x, y, col)


def save(im: Image.Image, rel: str) -> None:
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path)
    print("wrote", path)


def goo_gun() -> Image.Image:
    im = blank(64, 36)
    # navy grip
    rect(im, 28, 18, 40, 33, (28, 48, 92, 255), 3)
    rect(im, 30, 20, 36, 31, (44, 70, 120, 255), 2)
    # chrome body
    rect(im, 8, 10, 44, 24, (168, 184, 198, 255), 5)
    rect(im, 10, 12, 42, 18, (214, 226, 236, 255), 3)
    # lime tank glass
    disc(im, 28, 16, 11, 8, (168, 230, 70, 255))
    disc(im, 26, 15, 6, 4, (210, 255, 140, 220))
    # muzzle rings
    rect(im, 2, 13, 10, 21, (120, 136, 150, 255), 2)
    disc(im, 4, 17, 3, 3, (90, 102, 118, 255))
    # vents
    rect(im, 14, 12, 16, 22, (90, 104, 120, 200))
    rect(im, 18, 12, 20, 22, (90, 104, 120, 200))
    # trigger
    disc(im, 34, 24, 2, 2, (40, 58, 96, 255))
    return im


def goo_blob() -> Image.Image:
    im = blank(18, 14)
    disc(im, 9, 8, 7.5, 5.5, (150, 220, 55, 255))
    disc(im, 11, 6, 3.2, 2.4, (210, 255, 120, 220))
    # drip tail
    disc(im, 3, 8, 2.2, 2.6, (140, 210, 50, 240))
    return im


def goo_puddle(acid: bool) -> Image.Image:
    im = blank(56, 28)
    if acid:
        base = (150, 90, 200, 210)
        hi = (200, 140, 230, 180)
        spot = (90, 210, 70, 200)
    else:
        base = (130, 210, 50, 210)
        hi = (190, 240, 90, 180)
        spot = (90, 170, 40, 200)
    disc(im, 28, 16, 26, 10, base)
    disc(im, 24, 14, 14, 6, hi)
    # splat lobes
    disc(im, 8, 12, 6, 4, base)
    disc(im, 48, 18, 7, 4.5, base)
    disc(im, 36, 8, 5, 3.5, base)
    disc(im, 16, 22, 5, 3, spot)
    if acid:
        disc(im, 34, 18, 6, 3.5, (170, 80, 210, 200))
    return im


def rain_sat() -> Image.Image:
    im = blank(28, 28)
    disc(im, 14, 16, 11, 11, (188, 200, 214, 255))
    disc(im, 12, 14, 5, 5, (230, 240, 248, 220))
    # cyan eye
    disc(im, 14, 17, 5.5, 5.5, (20, 80, 120, 255))
    disc(im, 14, 17, 4.2, 4.2, (40, 180, 220, 255))
    disc(im, 13, 16, 1.6, 1.6, (230, 255, 255, 255))
    # antenna
    rect(im, 13, 2, 15, 8, (170, 184, 200, 255))
    disc(im, 14, 3, 2.4, 2.4, (50, 190, 230, 255))
    # side ears
    disc(im, 4, 16, 2.5, 3.5, (176, 190, 206, 255))
    disc(im, 24, 16, 2.5, 3.5, (176, 190, 206, 255))
    return im


def rain_dart() -> Image.Image:
    im = blank(10, 22)
    # fins
    rect(im, 1, 2, 8, 7, (70, 190, 220, 255), 1)
    # body
    rect(im, 3, 4, 6, 16, (176, 188, 202, 255), 1)
    rect(im, 3, 5, 5, 12, (210, 220, 230, 255))
    # cyan band
    rect(im, 3, 10, 6, 13, (40, 170, 210, 255))
    # red tip
    disc(im, 5, 18, 2.2, 3.2, (210, 50, 50, 255))
    disc(im, 5, 17, 1.1, 1.1, (255, 180, 80, 255))
    return im


def rain_reticle() -> Image.Image:
    im = blank(32, 18)
    col = (80, 230, 255, 220)
    # ellipse ring
    for y in range(18):
        for x in range(32):
            u = (x + 0.5 - 16) / 14.0
            v = (y + 0.5 - 9) / 7.0
            d = math.sqrt(u * u + v * v)
            if 0.78 <= d <= 1.02:
                put(im, x, y, col)
    # ticks
    rect(im, 15, 2, 16, 6, col)
    rect(im, 15, 12, 16, 16, col)
    rect(im, 4, 8, 8, 9, col)
    rect(im, 23, 8, 27, 9, col)
    return im


def saucer() -> Image.Image:
    im = blank(40, 28)
    # rim
    disc(im, 20, 18, 18, 7, (168, 180, 196, 255))
    disc(im, 20, 17, 14, 5, (210, 220, 232, 255))
    # dome
    disc(im, 20, 12, 8, 8, (150, 210, 235, 230))
    disc(im, 20, 11, 6.5, 6.5, (190, 230, 245, 200))
    disc(im, 18, 9, 2.4, 2.2, (255, 255, 255, 180))
    # mini alien
    disc(im, 20, 12, 3.2, 3.6, (170, 220, 235, 255))
    disc(im, 18.5, 11.5, 1.1, 1.4, (20, 40, 70, 255))
    disc(im, 21.5, 11.5, 1.1, 1.4, (20, 40, 70, 255))
    # rim lights
    lights = [
        (8, 18, (255, 90, 90, 255)),
        (14, 21, (90, 220, 255, 255)),
        (20, 22, (255, 220, 70, 255)),
        (26, 21, (90, 255, 140, 255)),
        (32, 18, (255, 90, 200, 255)),
    ]
    for x, y, c in lights:
        disc(im, x, y, 1.7, 1.7, c)
    return im


def saucer_scorch() -> Image.Image:
    im = blank(36, 18)
    disc(im, 18, 10, 16, 7, (90, 30, 18, 160))
    disc(im, 18, 10, 10, 4.5, (210, 80, 30, 180))
    disc(im, 18, 10, 4, 2.2, (255, 200, 80, 200))
    return im


def main() -> None:
    save(goo_gun(), "art/weapons/goo/gun.png")
    save(goo_blob(), "art/weapons/goo/blob.png")
    save(goo_puddle(False), "art/weapons/goo/puddle.png")
    save(goo_puddle(True), "art/weapons/goo/puddle_acid.png")
    save(rain_sat(), "art/weapons/probe_rain/sat.png")
    save(rain_dart(), "art/weapons/probe_rain/dart.png")
    save(rain_reticle(), "art/weapons/probe_rain/reticle.png")
    save(saucer(), "art/weapons/saucer/craft.png")
    save(saucer_scorch(), "art/weapons/saucer/scorch.png")


if __name__ == "__main__":
    main()
