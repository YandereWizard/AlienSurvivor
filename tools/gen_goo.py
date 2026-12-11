#!/usr/bin/env python3
"""Glossy goo blob, puddle, drips, splat, and slime overlay (navy-outline style)."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/weapons/goo"
ART = Path("/opt/cursor/artifacts")

NAVY = (37, 53, 76, 255)
GOO = (110, 196, 62, 200)
GOO_M = (142, 224, 70, 210)
GOO_H = (230, 255, 170, 230)
GOO_D = (62, 128, 42, 220)
GOO_CORE = (186, 236, 92, 160)
ACID = (186, 214, 64, 200)
ACID_H = (246, 255, 160, 230)
ACID_D = (118, 148, 36, 220)


def blank(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def put(im: Image.Image, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if not (0 <= x < im.size[0] and 0 <= y < im.size[1]) or col[3] <= 0:
        return
    cur = im.getpixel((x, y))
    if col[3] >= 250 or cur[3] == 0:
        im.putpixel((x, y), col)
        return
    a = col[3] / 255.0
    im.putpixel((x, y), (
        int(cur[0] * (1 - a) + col[0] * a),
        int(cur[1] * (1 - a) + col[1] * a),
        int(cur[2] * (1 - a) + col[2] * a),
        min(255, max(cur[3], col[3])),
    ))


def disc(im: Image.Image, cx: float, cy: float, rx: float, ry: float, col: tuple, hi: float = 36.0) -> None:
    x0, x1 = max(0, int(cx - rx - 2)), min(im.size[0] - 1, int(cx + rx + 2))
    y0, y1 = max(0, int(cy - ry - 2)), min(im.size[1] - 1, int(cy + ry + 2))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            u = (x + 0.5 - cx) / max(rx, 0.01)
            v = (y + 0.5 - cy) / max(ry, 0.01)
            d = u * u + v * v
            if d > 1.0:
                continue
            edge = 1.0 - math.sqrt(d)
            a = col[3]
            if edge < 0.16:
                a = int(a * edge / 0.16)
            lit = max(0.0, 1.0 - ((u + 0.4) ** 2 + (v + 0.5) ** 2) * 0.7)
            shade = max(0.0, (u * 0.3 + v * 0.5) * 0.35)
            r = min(255, max(0, int(col[0] + lit * hi - shade * 40)))
            g = min(255, max(0, int(col[1] + lit * (hi - 4) - shade * 32)))
            b = min(255, max(0, int(col[2] + lit * (hi - 12) - shade * 24)))
            put(im, x, y, (r, g, b, a))


def outline(src: Image.Image) -> Image.Image:
    w, h = src.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px, op = src.load(), out.load()
    for y in range(h):
        for x in range(w):
            a = px[x, y][3]
            if a > 60:
                op[x, y] = px[x, y]
                continue
            near = False
            for oy in (-1, 0, 1):
                for ox in (-1, 0, 1):
                    nx, ny = x + ox, y + oy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 60:
                        near = True
                        break
                if near:
                    break
            if near:
                op[x, y] = NAVY
    return out


def blob() -> Image.Image:
    im = blank(64, 48)
    disc(im, 32, 26, 22.0, 16.5, GOO, 40)
    disc(im, 32, 27, 16.0, 11.5, GOO_CORE, 20)
    disc(im, 24, 20, 7.5, 5.5, GOO_H, 0)
    disc(im, 22, 18, 2.4, 2.0, (255, 255, 255, 200), 0)
    return outline(im)


def drip() -> Image.Image:
    im = blank(12, 18)
    disc(im, 6, 6, 4.2, 5.2, GOO_M, 28)
    disc(im, 6, 12, 2.6, 4.4, GOO, 18)
    disc(im, 5, 5, 1.6, 1.4, GOO_H, 0)
    return outline(im)


def splat_drop() -> Image.Image:
    im = blank(16, 16)
    disc(im, 8, 8, 5.5, 4.4, GOO_M, 30)
    disc(im, 6, 6, 1.8, 1.6, GOO_H, 0)
    return outline(im)


def puddle(acid: bool = False) -> Image.Image:
    im = blank(96, 96)
    fill = ACID if acid else GOO
    dark = ACID_D if acid else GOO_D
    hi = ACID_H if acid else GOO_H
    # Irregular blob: overlapping ellipses, visual radius ~46px from center.
    disc(im, 48, 50, 42.0, 28.0, fill, 28)
    disc(im, 38, 46, 22.0, 18.0, fill, 22)
    disc(im, 60, 48, 20.0, 16.0, fill, 22)
    disc(im, 48, 58, 26.0, 14.0, dark, 16)
    disc(im, 40, 42, 10.0, 7.0, hi, 0)
    disc(im, 36, 40, 3.2, 2.4, (255, 255, 255, 160), 0)
    # Small bubbles
    disc(im, 58, 44, 3.4, 3.0, hi, 0)
    disc(im, 54, 56, 2.4, 2.2, hi, 0)
    disc(im, 44, 54, 2.0, 1.8, (255, 255, 255, 120), 0)
    return outline(im)


def slime_overlay() -> Image.Image:
    im = blank(64, 80)
    disc(im, 32, 22, 22.0, 16.0, GOO, 24)
    disc(im, 32, 28, 18.0, 14.0, GOO_CORE, 12)
    disc(im, 24, 16, 6.0, 4.5, GOO_H, 0)
    # Drips hanging off
    disc(im, 20, 44, 4.5, 10.0, GOO_M, 18)
    disc(im, 20, 56, 3.2, 8.0, GOO, 12)
    disc(im, 32, 48, 5.0, 12.0, GOO_M, 18)
    disc(im, 32, 62, 3.4, 9.0, GOO, 12)
    disc(im, 44, 42, 4.2, 9.0, GOO_M, 16)
    disc(im, 44, 54, 3.0, 7.0, GOO, 12)
    disc(im, 18, 40, 1.8, 1.5, GOO_H, 0)
    return outline(im)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    ART.mkdir(parents=True, exist_ok=True)
    blob().save(OUT / "blob.png")
    drip().save(OUT / "drip.png")
    splat_drop().save(OUT / "splat.png")
    puddle(False).save(OUT / "puddle.png")
    puddle(True).save(OUT / "puddle_acid.png")
    slime_overlay().save(OUT / "slime_overlay.png")
    sheet = Image.new("RGBA", (96 * 4 + 20, 100), (22, 32, 46, 255))
    sheet.alpha_composite(blob().resize((64, 48)), (8, 26))
    sheet.alpha_composite(puddle(False), (80, 2))
    sheet.alpha_composite(slime_overlay(), (184, 10))
    sheet.alpha_composite(drip().resize((24, 36)), (260, 30))
    sheet.save(ART / "goo_art_sheet.png")
    print("wrote goo art")


if __name__ == "__main__":
    main()
