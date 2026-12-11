#!/usr/bin/env python3
"""Held-weapon props: silver-blue alien guns, readable at small size."""
from __future__ import annotations

import math
import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/weapons/held"
SHEET = OUT / "preview_sheet.png"

NAVY = (37, 53, 76, 255)
SILVER = (175, 206, 219, 255)
CHROME = (214, 226, 236, 255)
TEAL = (81, 191, 180, 255)
GRIP = (36, 58, 108, 255)
PURPLE = (136, 121, 196, 255)
CORAL = (239, 118, 94, 255)
PINK = (244, 143, 177, 255)
LIME = (142, 224, 70, 255)
ICE = (140, 232, 255, 255)
MUSTARD = (243, 199, 94, 255)
CREAM = (244, 232, 209, 255)
W, H = 64, 40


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
                if edge < 0.22:
                    a = int(a * edge / 0.22)
                hi = max(0.0, 1.0 - ((u + 0.35) ** 2 + (v + 0.45) ** 2) * 0.75)
                put(im, x, y, (
                    min(255, int(col[0] + hi * 36)),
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
    out = src.copy()
    px = src.load()
    op = out.load()
    for y in range(h):
        for x in range(w):
            if px[x, y][3] > 70:
                continue
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 70:
                    op[x, y] = NAVY
                    break
    return out


def probe() -> Image.Image:
    im = blank()
    rect(im, 18, 22, 38, 36, GRIP, 3)
    rect(im, 14, 14, 48, 26, SILVER, 5)
    rect(im, 16, 15, 46, 20, CHROME, 3)
    disc(im, 32, 12, 9, 9, PURPLE)
    disc(im, 30, 10, 4, 4, (210, 200, 255, 230))
    disc(im, 32, 13, 3, 3, TEAL)
    rect(im, 48, 17, 58, 23, (120, 136, 154, 255), 2)
    disc(im, 58, 20, 3, 3, TEAL)
    return outline(im)


def grenade() -> Image.Image:
    im = blank()
    rect(im, 16, 22, 34, 36, GRIP, 3)
    rect(im, 8, 12, 50, 26, SILVER, 6)
    rect(im, 10, 13, 48, 19, CHROME, 3)
    disc(im, 22, 19, 8, 8, CORAL)
    disc(im, 20, 17, 3.5, 3.5, (255, 200, 170, 220))
    rect(im, 48, 16, 60, 24, (120, 136, 154, 255), 2)
    rect(im, 50, 18, 62, 22, CORAL, 1)
    return outline(im)


def cryo() -> Image.Image:
    im = blank()
    rect(im, 14, 22, 32, 36, GRIP, 3)
    rect(im, 8, 13, 46, 25, SILVER, 5)
    rect(im, 10, 14, 44, 19, CHROME, 3)
    disc(im, 28, 12, 7, 8, ICE)
    disc(im, 26, 10, 3, 3, (255, 255, 255, 200))
    rect(im, 44, 16, 60, 22, (150, 210, 230, 255), 2)
    disc(im, 60, 19, 3, 3, ICE)
    return outline(im)


def disc_gun() -> Image.Image:
    im = blank()
    rect(im, 14, 22, 34, 36, GRIP, 3)
    rect(im, 12, 16, 42, 28, SILVER, 4)
    rect(im, 14, 17, 40, 21, CHROME, 2)
    disc(im, 46, 18, 12, 12, PINK)
    disc(im, 46, 18, 5, 5, NAVY)
    disc(im, 42, 14, 3, 3, (255, 220, 235, 220))
    return outline(im)


def goo() -> Image.Image:
    im = blank()
    rect(im, 18, 22, 38, 36, GRIP, 3)
    rect(im, 10, 12, 46, 26, SILVER, 5)
    rect(im, 12, 13, 44, 19, CHROME, 3)
    disc(im, 28, 16, 10, 8, LIME)
    disc(im, 26, 14, 4, 3, (220, 255, 140, 220))
    rect(im, 46, 15, 60, 23, (120, 136, 154, 255), 2)
    disc(im, 60, 19, 3, 3, LIME)
    return outline(im)


def rain() -> Image.Image:
    im = blank()
    rect(im, 16, 22, 36, 36, GRIP, 3)
    rect(im, 14, 16, 40, 28, SILVER, 4)
    rect(im, 16, 17, 38, 21, CHROME, 2)
    disc(im, 46, 14, 13, 8, ICE)
    disc(im, 46, 14, 8, 5, (40, 140, 180, 255))
    disc(im, 46, 14, 3, 3, TEAL)
    rect(im, 44, 20, 48, 28, SILVER, 1)
    return outline(im)


def saucer() -> Image.Image:
    im = blank()
    rect(im, 22, 10, 42, 34, SILVER, 6)
    rect(im, 24, 12, 40, 22, CHROME, 4)
    disc(im, 32, 16, 7, 4, MUSTARD)
    disc(im, 32, 14, 4, 4, (190, 230, 245, 230))
    rect(im, 14, 18, 24, 24, GRIP, 2)
    disc(im, 16, 21, 4, 4, TEAL)
    rect(im, 28, 28, 36, 36, NAVY, 2)
    disc(im, 32, 24, 2, 2, CORAL)
    return outline(im)


def disintegrator() -> Image.Image:
    im = blank()
    rect(im, 16, 22, 34, 36, GRIP, 3)
    rect(im, 10, 12, 44, 26, SILVER, 5)
    rect(im, 12, 13, 42, 19, CHROME, 3)
    disc(im, 28, 16, 8, 8, LIME)
    disc(im, 26, 14, 3, 3, (230, 255, 180, 230))
    rect(im, 44, 16, 58, 24, (120, 160, 140, 255), 2)
    disc(im, 58, 20, 4, 4, LIME)
    return outline(im)


def tk_aura() -> Image.Image:
    """Soft violet ring used as throw/lock VFX. Not a held gun."""
    size = 48
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    cx = cy = size / 2.0
    vio = (155, 122, 232, 255)
    for y in range(size):
        for x in range(size):
            dx = x + 0.5 - cx
            dy = y + 0.5 - cy
            d = math.sqrt(dx * dx + dy * dy)
            ring = abs(d - 16.0)
            a = 0
            if ring < 6.0:
                a = int(200 * (1.0 - ring / 6.0))
            elif d < 16.0:
                a = int(40 * (1.0 - d / 16.0))
            if a > 0:
                hi = max(0.0, 1.0 - ((dx + 6) ** 2 + (dy + 8) ** 2) / 400.0)
                put(im, x, y, (
                    min(255, int(vio[0] + hi * 40)),
                    min(255, int(vio[1] + hi * 36)),
                    min(255, int(vio[2] + hi * 20)),
                    a,
                ))
    return im


def sheet(items: list[tuple[str, Image.Image]]) -> Image.Image:
    cols, rows = 3, 3
    pad, label_h = 16, 22
    cell_w, cell_h = W + pad * 2, H + pad + label_h
    im = Image.new("RGBA", (cols * cell_w, rows * cell_h), (26, 36, 51, 255))
    d = ImageDraw.Draw(im)
    try:
        font = ImageFont.load_default()
    except Exception:
        font = None
    for i, (name, spr) in enumerate(items):
        c, r = i % cols, i // cols
        x, y = c * cell_w, r * cell_h
        d.rounded_rectangle((x + 6, y + 6, x + cell_w - 6, y + cell_h - 6), 8, fill=(20, 30, 44, 255))
        im.alpha_composite(spr, (x + pad, y + 10))
        d.text((x + pad, y + 10 + H + 2), name, fill=CREAM, font=font)
    return im


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    src_zap = ROOT / "art/weapons/zapper/zapper.png"
    dst_zap = OUT / "zapper.png"
    shutil.copy2(src_zap, dst_zap)
    print("copied", dst_zap.relative_to(ROOT))
    made = {"zapper": Image.open(dst_zap).convert("RGBA")}
    builders = {
        "probe": probe,
        "grenade": grenade,
        "cryo": cryo,
        "disc": disc_gun,
        "goo": goo,
        "probe_rain": rain,
        "saucer": saucer,
        "disintegrator": disintegrator,
    }
    for wid, fn in builders.items():
        im = fn()
        path = OUT / f"{wid}.png"
        im.save(path)
        made[wid] = im
        print("wrote", path.relative_to(ROOT))
    order = ["zapper", "probe", "grenade", "cryo", "disc", "goo", "probe_rain", "saucer", "disintegrator"]
    sh = sheet([(n, made[n]) for n in order])
    sh.save(SHEET)
    print("wrote", SHEET.relative_to(ROOT))
    aura_dir = ROOT / "art/weapons/telekinesis"
    aura_dir.mkdir(parents=True, exist_ok=True)
    aura_path = aura_dir / "aura.png"
    tk_aura().save(aura_path)
    print("wrote", aura_path.relative_to(ROOT))
    held_tk = OUT / "telekinesis.png"
    if held_tk.exists():
        held_tk.unlink()
        print("removed", held_tk.relative_to(ROOT))


if __name__ == "__main__":
    main()
