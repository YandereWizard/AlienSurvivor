#!/usr/bin/env python3
"""Glass-jelly Juice Bubble fruit textures + tiny pop-particle glyphs.

Cute 2D top-down: translucent colored glass, lighter rim, bright speculars.
Silhouettes must read at gameplay zoom (~36% of a 128px sprite).
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/characters/juice_bubble"
VFX = ROOT / "art/vfx/juice"
ART = Path("/opt/cursor/artifacts")
W = 128
CX = CY = 64.0

NAVY = (37, 53, 76, 255)


def blank(w: int = W, h: int = W) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def clamp(v: float, lo: float = 0.0, hi: float = 255.0) -> int:
    return int(max(lo, min(hi, v)))


def mix(a: tuple, b: tuple, t: float) -> tuple:
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] * (1.0 - t) + b[i] * t) for i in range(4))


def put(im: Image.Image, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if col[3] <= 0:
        return
    w, h = im.size
    if not (0 <= x < w and 0 <= y < h):
        return
    cur = im.getpixel((x, y))
    if cur[3] == 0 or col[3] >= 250:
        im.putpixel((x, y), col)
        return
    sa = col[3] / 255.0
    da = cur[3] / 255.0
    out_a = sa + da * (1.0 - sa)
    if out_a <= 0.001:
        return
    im.putpixel((x, y), (
        int((col[0] * sa + cur[0] * da * (1.0 - sa)) / out_a),
        int((col[1] * sa + cur[1] * da * (1.0 - sa)) / out_a),
        int((col[2] * sa + cur[2] * da * (1.0 - sa)) / out_a),
        int(out_a * 255.0),
    ))


def jelly_shade(base: tuple, u: float, v: float, edge: float) -> tuple:
    """Glossy jelly: solid opaque body, brighter rim, AA only at the fringe."""
    lit = max(0.0, 1.0 - ((u + 0.32) ** 2 + (v + 0.42) ** 2) * 1.15)
    shade = max(0.0, (u * 0.28 + v * 0.55) * 0.42)
    rim = max(0.0, 1.0 - edge)  # 1 at surface
    r = clamp(base[0] + lit * 78 - shade * 52 + rim * 38)
    g = clamp(base[1] + lit * 70 - shade * 40 + rim * 44)
    b = clamp(base[2] + lit * 62 - shade * 28 + rim * 50)
    # Interior is fully opaque so nothing shows through. Only the outermost
    # pixels fall off for a soft halo / anti-alias.
    if edge > 0.16:
        a = 255
    else:
        a = clamp(int(255.0 * (0.45 + edge / 0.16 * 0.55)), 0, 255)
    return (r, g, b, a)


def outline_navy(im: Image.Image, thick: int = 2) -> Image.Image:
    w, h = im.size
    out = blank(w, h)
    alpha = im.split()[3]
    for y in range(h):
        for x in range(w):
            if alpha.getpixel((x, y)) < 20:
                near = False
                for dy in range(-thick, thick + 1):
                    for dx in range(-thick, thick + 1):
                        if dx * dx + dy * dy > thick * thick:
                            continue
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and alpha.getpixel((nx, ny)) >= 40:
                            near = True
                            break
                    if near:
                        break
                if near:
                    put(out, x, y, NAVY)
            else:
                put(out, x, y, im.getpixel((x, y)))
    return out


# --- silhouettes (signed distance, negative = inside) ---

def sd_circle(u: float, v: float, r: float) -> float:
    return math.hypot(u, v) - r


def sd_ellipse(u: float, v: float, rx: float, ry: float) -> float:
    if rx <= 0.001 or ry <= 0.001:
        return 1.0
    return math.hypot(u / rx, v / ry) - 1.0


def sd_heart(u: float, v: float) -> float:
    # Classic heart in ~[-1,1], point down (screen +y).
    x = u * 1.15
    y = -v * 1.15 - 0.18
    x2 = x * x
    y2 = y * y
    a = x2 + y2 - 1.0
    return a * a * a - x2 * y2 * y


def sd_lemon(u: float, v: float) -> float:
    # Elongated oval that tapers to points on the ±x ends. Fat enough to read at zoom.
    rx, ry = 0.96, 0.64
    taper = 1.0 - 0.32 * (u * u)
    return sd_ellipse(u, v, rx, max(0.22, ry * taper))


def sd_lime(u: float, v: float) -> float:
    return sd_ellipse(u, v, 0.78, 0.92)


def sd_bunch(u: float, v: float) -> float:
    # Fallback silhouette for the grape cluster (rounded triangle).
    t = (v + 1.05) * 0.5
    rx = 0.28 + 0.62 * t * t
    return sd_ellipse(u, v - 0.06, rx, 0.96)


def sd_blueberry(u: float, v: float) -> float:
    return sd_circle(u, v + 0.04, 0.82)


def sd_star(u: float, v: float, r: float = 0.22, n: int = 5) -> float:
    ang = math.atan2(u, -v)
    a = math.pi / n
    sector = abs((ang + math.pi) % (2 * a) - a)
    dist = math.hypot(u, v)
    inner = r * 0.42
    outer = r
    edge = inner + (outer - inner) * max(0.0, 1.0 - sector / a)
    return dist - edge


def body_sd(kind: str, u: float, v: float) -> float:
    if kind == "strawberry":
        return sd_heart(u, v)
    if kind == "blueberry":
        return sd_blueberry(u, v)
    if kind == "lime":
        return sd_lime(u, v)
    if kind == "lemon":
        return sd_lemon(u, v)
    return sd_bunch(u, v)


def _fill_jelly_pixel(im: Image.Image, x: int, y: int, u: float, v: float, edge: float, base: tuple) -> None:
    col = jelly_shade(base, u, v, edge)
    caustic = math.exp(-((u + 0.12) ** 2 * 8.0 + (v + 0.05) ** 2 * 14.0))
    col = (
        clamp(col[0] + caustic * 36),
        clamp(col[1] + caustic * 40),
        clamp(col[2] + caustic * 28),
        col[3],
    )
    put(im, x, y, col)


def paint_jelly(kind: str, base: tuple, extra_hi: tuple) -> Image.Image:
    im = blank()
    s = 46.0
    if kind == "strawberry":
        # sd_heart is an implicit curve, not a metric SDF: -d/0.18 stays tiny
        # down the sides and tip, baking a wide semi-transparent halo. Use true
        # Euclidean pixel distance from the silhouette boundary instead.
        mask = [[False] * W for _ in range(W)]
        for y in range(W):
            for x in range(W):
                u = (x - CX) / s
                v = (y - CY) / s
                mask[y][x] = body_sd(kind, u, v) <= 0.06
        edge_w = 14.0
        rmax = int(edge_w) + 1
        for y in range(W):
            for x in range(W):
                if not mask[y][x]:
                    continue
                best = edge_w
                y0 = max(0, y - rmax)
                y1 = min(W - 1, y + rmax)
                x0 = max(0, x - rmax)
                x1 = min(W - 1, x + rmax)
                for yy in range(y0, y1 + 1):
                    dy = yy - y
                    for xx in range(x0, x1 + 1):
                        if mask[yy][xx]:
                            continue
                        dist = math.hypot(xx - x, dy)
                        if dist < best:
                            best = dist
                edge = max(0.0, min(1.0, best / edge_w))
                u = (x - CX) / s
                v = (y - CY) / s
                _fill_jelly_pixel(im, x, y, u, v, edge, base)
    else:
        for y in range(W):
            for x in range(W):
                u = (x - CX) / s
                v = (y - CY) / s
                d = body_sd(kind, u, v)
                if d > 0.06:
                    continue
                edge = max(0.0, min(1.0, -d / 0.18))
                _fill_jelly_pixel(im, x, y, u, v, edge, base)
    # specular
    for y in range(W):
        for x in range(W):
            u = (x - CX + 14) / 11.0
            v = (y - CY + 16) / 8.0
            d2 = u * u + v * v
            if d2 < 1.0 and im.getpixel((x, y))[3] > 40:
                a = int((1.0 - d2) * 210)
                put(im, x, y, (255, 255, 255, a))
    # smaller glint
    for y in range(W):
        for x in range(W):
            u = (x - CX - 10) / 4.5
            v = (y - CY + 6) / 3.2
            d2 = u * u + v * v
            if d2 < 1.0 and im.getpixel((x, y))[3] > 40:
                put(im, x, y, (255, 255, 255, int((1.0 - d2) * 140)))
    # extra highlight wash
    if extra_hi:
        wash = blank()
        d = ImageDraw.Draw(wash)
        d.ellipse((38, 30, 78, 58), fill=extra_hi)
        wash = wash.filter(ImageFilter.GaussianBlur(4))
        im = Image.alpha_composite(im, wash)
    return outline_navy(im, 2)


def add_calyx_strawberry(im: Image.Image) -> Image.Image:
    d = ImageDraw.Draw(im)
    leaf = (62, 168, 78, 240)
    leaf_d = (36, 110, 52, 255)
    # five sepals around the top cleft
    pts = [
        [(64, 18), (52, 34), (64, 30), (76, 34)],
        [(48, 22), (40, 40), (56, 36)],
        [(80, 22), (88, 40), (72, 36)],
        [(56, 16), (50, 28), (62, 26)],
        [(72, 16), (78, 28), (66, 26)],
    ]
    for p in pts:
        d.polygon(p, fill=leaf)
    d.ellipse((60, 26, 68, 34), fill=leaf_d)
    return outline_navy(im, 1)


def add_star_blueberry(im: Image.Image) -> Image.Image:
    d = ImageDraw.Draw(im)
    crown = (48, 86, 168, 255)
    cx, cy, r = 64.0, 28.0, 11.0
    pts = []
    for i in range(10):
        ang = -math.pi / 2 + i * math.pi / 5
        rad = r if i % 2 == 0 else r * 0.42
        pts.append((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad))
    d.polygon(pts, fill=crown)
    d.ellipse((60, 26, 68, 34), fill=(30, 58, 120, 255))
    return outline_navy(im, 1)


def add_stem(im: Image.Image, x: int, y: int, nub: bool) -> Image.Image:
    d = ImageDraw.Draw(im)
    wood = (86, 140, 62, 255)
    wood_d = (52, 92, 40, 255)
    if nub:
        d.ellipse((x - 4, y - 4, x + 4, y + 5), fill=wood)
        d.ellipse((x - 2, y - 6, x + 3, y), fill=wood_d)
    else:
        d.polygon([(x - 3, y + 6), (x + 3, y + 6), (x + 2, y - 10), (x - 1, y - 12)], fill=wood)
        d.ellipse((x - 3, y - 14, x + 4, y - 6), fill=wood_d)
    return outline_navy(im, 1)


def paint_one_grape(im: Image.Image, gx: float, gy: float, r: float, base: tuple) -> None:
    iw, ih = im.size
    x0 = max(0, int(gx - r - 3))
    x1 = min(iw - 1, int(gx + r + 3))
    y0 = max(0, int(gy - r - 3))
    y1 = min(ih - 1, int(gy + r + 3))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            u = (x - gx) / r
            v = (y - gy) / r
            d = math.hypot(u, v) - 1.0
            if d > 0.08:
                continue
            edge = max(0.0, min(1.0, -d / 0.22))
            col = jelly_shade(base, u, v, edge)
            put(im, x, y, col)
    hx, hy = gx - r * 0.32, gy - r * 0.36
    hs = max(3, int(r * 0.45))
    for y in range(max(0, int(hy - hs)), min(ih, int(hy + hs + 1))):
        for x in range(max(0, int(hx - hs)), min(iw, int(hx + hs + 1))):
            u = (x - hx) / max(1.0, r * 0.28)
            v = (y - hy) / max(1.0, r * 0.22)
            d2 = u * u + v * v
            if d2 < 1.0 and im.getpixel((x, y))[3] > 40:
                put(im, x, y, (255, 255, 255, int((1.0 - d2) * 190)))


def draw_grapes() -> Image.Image:
    """Rounded-triangle bunch of glossy purple grape bubbles + a little stem."""
    im = blank()
    # Opaque bunch fill so gaps between berries never punch through.
    under = (118, 42, 152, 255)
    s = 46.0
    for y in range(W):
        for x in range(W):
            u = (x - CX) / s
            v = (y - CY) / s
            if sd_bunch(u, v) <= 0.02:
                put(im, x, y, under)
    base = (132, 48, 168, 255)
    # Back-to-front so overlaps read as a cluster. (x, y, radius)
    grapes = [
        (40, 78, 11.5),
        (88, 78, 11.2),
        (50, 96, 12.0),
        (74, 96, 12.2),
        (42, 62, 12.0),
        (86, 62, 12.0),
        (64, 84, 13.0),
        (52, 48, 12.0),
        (76, 48, 12.0),
        (64, 62, 12.5),
        (64, 34, 11.5),
        (54, 72, 10.5),
        (74, 72, 10.5),
    ]
    for gx, gy, r in grapes:
        paint_one_grape(im, gx, gy, r, base)
    # stem + tiny leaf at the peak
    d = ImageDraw.Draw(im)
    wood = (86, 140, 62, 255)
    wood_d = (52, 92, 40, 255)
    d.polygon([(62, 28), (66, 28), (65, 14), (62, 12)], fill=wood)
    d.ellipse((60, 8, 68, 16), fill=wood_d)
    d.polygon([(66, 14), (80, 10), (78, 18), (66, 18)], fill=(62, 168, 78, 240))
    d.line((66, 16, 78, 12), fill=wood_d)
    return outline_navy(im, 2)


def glyph_grape() -> Image.Image:
    im = blank(16, 16)
    paint_one_grape(im, 8.0, 8.5, 6.2, (132, 48, 168, 255))
    return outline_navy(im, 1)


def draw_fruit(kind: str) -> Image.Image:
    pal = {
        "strawberry": ((214, 52, 78, 255), (255, 190, 190, 50)),
        "blueberry": ((48, 78, 186, 255), (170, 200, 255, 45)),
        "lime": ((92, 196, 62, 255), (210, 255, 150, 45)),
        "lemon": ((244, 214, 48, 255), (255, 255, 190, 50)),
        "grapes": ((132, 48, 168, 255), (230, 170, 255, 45)),
    }
    if kind == "grapes":
        return draw_grapes()
    base, hi = pal[kind]
    im = paint_jelly(kind, base, hi)
    if kind == "strawberry":
        im = add_calyx_strawberry(im)
        d = ImageDraw.Draw(im)
        for sx, sy in ((54, 58), (72, 62), (60, 78), (70, 86), (50, 70), (64, 96)):
            d.ellipse((sx, sy, sx + 3, sy + 2), fill=(255, 214, 110, 180))
    elif kind == "blueberry":
        im = add_star_blueberry(im)
    elif kind == "lime":
        im = add_stem(im, 64, 22, True)
    elif kind == "lemon":
        im = add_stem(im, 64, 28, False)
    return im


def glyph_drop(col: tuple) -> Image.Image:
    im = blank(16, 16)
    d = ImageDraw.Draw(im)
    d.ellipse((4, 5, 12, 15), fill=col)
    d.polygon([(8, 1), (4, 8), (12, 8)], fill=col)
    d.ellipse((6, 7, 9, 10), fill=(255, 255, 255, 160))
    return im


def glyph_leaf() -> Image.Image:
    im = blank(16, 16)
    d = ImageDraw.Draw(im)
    d.polygon([(8, 1), (14, 8), (8, 15), (2, 8)], fill=(62, 168, 78, 255))
    d.line((8, 3, 8, 13), fill=(36, 110, 52, 255))
    return im


def glyph_zest(col: tuple) -> Image.Image:
    im = blank(12, 8)
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((1, 2, 11, 6), radius=2, fill=col)
    return im


def glyph_spark() -> Image.Image:
    im = blank(12, 12)
    d = ImageDraw.Draw(im)
    d.polygon([(6, 0), (7, 5), (12, 6), (7, 7), (6, 12), (5, 7), (0, 6), (5, 5)], fill=(255, 248, 180, 255))
    return im


def glyph_berry() -> Image.Image:
    im = blank(10, 10)
    d = ImageDraw.Draw(im)
    d.ellipse((1, 1, 9, 9), fill=(28, 48, 140, 255))
    d.ellipse((3, 3, 6, 6), fill=(180, 200, 255, 180))
    return im


def glyph_puddle() -> Image.Image:
    im = blank(48, 28)
    d = ImageDraw.Draw(im)
    d.ellipse((2, 6, 46, 24), fill=(110, 36, 140, 180))
    d.ellipse((10, 10, 30, 20), fill=(160, 80, 190, 90))
    return im.filter(ImageFilter.GaussianBlur(1))


def sheet(fruits: dict[str, Image.Image]) -> Image.Image:
    order = ["strawberry", "blueberry", "lime", "lemon", "grapes"]
    gap = 8
    sw = W * 5 + gap * 6
    sh = W + gap * 2
    im = Image.new("RGBA", (sw, sh), (28, 36, 52, 255))
    x = gap
    for name in order:
        im.paste(fruits[name], (x, gap), fruits[name])
        x += W + gap
    return im


def save(im: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path)
    print("wrote", path)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    VFX.mkdir(parents=True, exist_ok=True)
    ART.mkdir(parents=True, exist_ok=True)
    fruits = {k: draw_fruit(k) for k in ("strawberry", "blueberry", "lime", "lemon", "grapes")}
    for k, im in fruits.items():
        save(im, OUT / f"{k}.png")
    sh = sheet(fruits)
    save(sh, OUT / "sheet.png")
    save(sh, ART / "juice_bubble_sheet.png")
    save(glyph_drop((214, 52, 78, 255)), VFX / "drop_red.png")
    save(glyph_drop((36, 64, 170, 255)), VFX / "drop_blue.png")
    save(glyph_drop((92, 196, 62, 255)), VFX / "drop_green.png")
    save(glyph_drop((244, 214, 48, 255)), VFX / "drop_yellow.png")
    save(glyph_drop((148, 58, 176, 255)), VFX / "drop_purple.png")
    save(glyph_leaf(), VFX / "leaf.png")
    save(glyph_zest((170, 214, 70, 255)), VFX / "zest_lime.png")
    save(glyph_zest((255, 230, 80, 255)), VFX / "zest_lemon.png")
    save(glyph_spark(), VFX / "spark.png")
    save(glyph_berry(), VFX / "berry.png")
    save(glyph_grape(), VFX / "grape.png")
    save(glyph_puddle(), VFX / "puddle.png")


if __name__ == "__main__":
    main()
