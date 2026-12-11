#!/usr/bin/env python3
"""Joanna's companion aliens: teardrop-head, three almond eyes, mint skin."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/characters/companion"
NAVY = (37, 53, 76, 255)
MINT = (168, 214, 186, 255)
MINT_H = (214, 236, 214, 255)
MINT_D = (118, 168, 142, 255)
CREAM = (244, 232, 209, 255)
TEAL = (64, 168, 158, 255)
TEAL_D = (36, 110, 108, 255)
ORANGE = (232, 132, 72, 255)
ORANGE_D = (176, 78, 42, 255)
VIOLET = (132, 102, 186, 255)
VIOLET_D = (86, 62, 132, 255)
VIOLET_H = (198, 176, 232, 255)
EYE = (22, 28, 40, 255)
GLOSS = (255, 255, 255, 230)
BEAD = (180, 255, 230, 255)
W, H = 64, 80


def blank() -> Image.Image:
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def put(im: Image.Image, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if 0 <= x < im.size[0] and 0 <= y < im.size[1] and col[3] > 0:
        im.putpixel((x, y), col)


def disc(im: Image.Image, cx: float, cy: float, rx: float, ry: float, col: tuple) -> None:
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            u = (x + 0.5 - cx) / max(rx, 0.01)
            v = (y + 0.5 - cy) / max(ry, 0.01)
            d = u * u + v * v
            if d <= 1.0:
                edge = 1.0 - math.sqrt(d)
                a = col[3]
                if edge < 0.18:
                    a = int(a * edge / 0.18)
                hi = max(0.0, 1.0 - ((u + 0.35) ** 2 + (v + 0.5) ** 2) * 0.7)
                put(im, x, y, (
                    min(255, int(col[0] + hi * 40)),
                    min(255, int(col[1] + hi * 36)),
                    min(255, int(col[2] + hi * 28)),
                    a,
                ))


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple, rad: int = 0) -> None:
    xa, xb = min(x0, x1), max(x0, x1)
    ya, yb = min(y0, y1), max(y0, y1)
    for y in range(ya, yb + 1):
        for x in range(xa, xb + 1):
            if rad > 0:
                dx = min(x - xa, xb - x)
                dy = min(y - ya, yb - y)
                if dx < rad and dy < rad and (rad - dx) ** 2 + (rad - dy) ** 2 > rad * rad:
                    continue
            put(im, x, y, col)


def outline(src: Image.Image) -> Image.Image:
    w, h = src.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = src.load()
    op = out.load()
    for y in range(h):
        for x in range(w):
            a = px[x, y][3]
            if a > 70:
                op[x, y] = px[x, y]
                continue
            near = False
            for oy in (-1, 0, 1):
                for ox in (-1, 0, 1):
                    nx, ny = x + ox, y + oy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 70:
                        near = True
            if near:
                op[x, y] = NAVY
    return out


def almond(im: Image.Image, cx: float, cy: float, rx: float, ry: float) -> None:
    disc(im, cx, cy, rx, ry, EYE)
    disc(im, cx - rx * 0.25, cy - ry * 0.28, rx * 0.28, ry * 0.28, GLOSS)
    disc(im, cx + rx * 0.15, cy + ry * 0.12, rx * 0.12, ry * 0.12, GLOSS)


def base_body() -> Image.Image:
    im = blank()
    # teardrop / gumdrop head: round lower, slight point on top
    disc(im, 32, 26, 16, 18, MINT)
    disc(im, 32, 16, 10, 12, MINT)
    disc(im, 32, 8, 4.2, 5.5, MINT)
    disc(im, 32, 4.5, 2.2, 2.2, BEAD)
    disc(im, 31, 3.5, 1.0, 1.0, GLOSS)
    # pearly sheen
    disc(im, 26, 20, 5, 7, MINT_H)
    # cheeks + faint freckles
    disc(im, 22, 30, 3.2, 2.2, (210, 170, 160, 90))
    disc(im, 42, 30, 3.2, 2.2, (210, 170, 160, 90))
    for fx, fy in ((21, 29), (24, 31), (41, 29), (44, 31), (22, 32)):
        put(im, fx, fy, (140, 110, 100, 140))
    # three almond eyes in a triangle: two side, middle a little higher
    almond(im, 23.5, 23.0, 4.6, 3.4)
    almond(im, 40.5, 23.0, 4.6, 3.4)
    almond(im, 32.0, 17.5, 4.2, 3.2)
    # small smile
    rect(im, 28, 32, 36, 33, (70, 50, 60, 200), 1)
    put(im, 27, 31, (70, 50, 60, 180))
    put(im, 37, 31, (70, 50, 60, 180))
    # small torso
    disc(im, 32, 48, 9, 11, MINT)
    # noodle arms
    disc(im, 16, 48, 4.5, 9, MINT)
    disc(im, 48, 48, 4.5, 9, MINT)
    # three-finger mitten hands
    disc(im, 14, 58, 4.5, 3.5, MINT)
    disc(im, 50, 58, 4.5, 3.5, MINT)
    for hx in (12, 14, 16):
        disc(im, hx, 61, 1.3, 2.0, MINT)
    for hx in (48, 50, 52):
        disc(im, hx, 61, 1.3, 2.0, MINT)
    # stubby legs
    disc(im, 27, 66, 4.2, 7, MINT)
    disc(im, 37, 66, 4.2, 7, MINT)
    disc(im, 27, 73, 4.5, 2.6, MINT_D)
    disc(im, 37, 73, 4.5, 2.6, MINT_D)
    return im


def support_outfit(im: Image.Image) -> Image.Image:
    # teal utility vest
    rect(im, 24, 40, 40, 56, TEAL, 3)
    rect(im, 26, 42, 38, 48, TEAL_D, 2)
    put(im, 28, 44, CREAM)
    put(im, 36, 44, CREAM)
    rect(im, 30, 50, 34, 55, (40, 70, 80, 255), 1)
    # headset mic: band + boom
    rect(im, 16, 14, 48, 16, TEAL_D, 1)
    disc(im, 17, 18, 2.4, 2.4, TEAL)
    rect(im, 12, 18, 18, 20, TEAL, 1)
    disc(im, 12, 22, 2.0, 2.0, CREAM)
    return im


def firepower_outfit(im: Image.Image) -> Image.Image:
    rect(im, 23, 39, 41, 57, ORANGE, 4)
    rect(im, 25, 41, 39, 47, ORANGE_D, 2)
    rect(im, 24, 50, 28, 56, ORANGE_D, 1)
    rect(im, 36, 50, 40, 56, ORANGE_D, 1)
    disc(im, 32, 44, 2, 2, CREAM)
    return im


def psychic_outfit(im: Image.Image) -> Image.Image:
    rect(im, 24, 40, 40, 58, VIOLET, 3)
    rect(im, 26, 42, 38, 50, VIOLET_D, 2)
    # thin plain purple headband, no gem
    rect(im, 18, 12, 46, 15, VIOLET, 1)
    rect(im, 19, 13, 45, 14, VIOLET_H, 0)
    return im


def radio() -> Image.Image:
    im = Image.new("RGBA", (32, 24), (0, 0, 0, 0))
    rect(im, 6, 8, 26, 21, (120, 140, 150, 255), 3)
    rect(im, 8, 10, 24, 14, (70, 90, 100, 255), 1)
    disc(im, 12, 17, 2, 2, ORANGE)
    disc(im, 18, 17, 2, 2, TEAL)
    rect(im, 15, 2, 17, 9, (90, 110, 120, 255), 1)
    disc(im, 16, 2, 2, 2, CREAM)
    return outline(im)


def glow_eyes(src: Image.Image) -> Image.Image:
    im = src.copy()
    almond(im, 23.5, 23.0, 4.6, 3.4)
    almond(im, 40.5, 23.0, 4.6, 3.4)
    almond(im, 32.0, 17.5, 4.2, 3.2)
    for cx, cy in ((23.5, 23.0), (40.5, 23.0), (32.0, 17.5)):
        disc(im, cx, cy, 3.2, 2.4, (180, 140, 255, 160))
    return outline(im)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    body = base_body()
    variants = {
        "support": support_outfit(body.copy()),
        "firepower": firepower_outfit(body.copy()),
        "psychic": psychic_outfit(body.copy()),
    }
    for name, im in variants.items():
        path = OUT / f"{name}.png"
        outline(im).save(path)
        print("wrote", path.relative_to(ROOT))
    glow = glow_eyes(psychic_outfit(body.copy()))
    glow.save(OUT / "psychic_glow.png")
    print("wrote", (OUT / "psychic_glow.png").relative_to(ROOT))
    radio().save(OUT / "radio.png")
    print("wrote", (OUT / "radio.png").relative_to(ROOT))


if __name__ == "__main__":
    main()
