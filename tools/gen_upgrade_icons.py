#!/usr/bin/env python3
"""High-res (512²) upgrade-card icons. Bold silhouette, navy outline, soft glow."""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/ui/upgrade_icons"
SHEET = ROOT / "art/ui/upgrade_icons/contact_sheet.png"
SIZE = 512
CX = CY = SIZE // 2

NAVY = (37, 53, 76, 255)
CREAM = (244, 232, 209, 255)
TEAL = (81, 191, 180, 255)
TEAL_H = (175, 220, 232, 255)
MUSTARD = (243, 199, 94, 255)
CORAL = (239, 118, 94, 255)
LIME = (140, 232, 90, 255)
LIME_D = (72, 150, 58, 255)
PURPLE = (136, 121, 196, 255)
PURPLE_H = (198, 176, 232, 255)
ICE = (140, 220, 255, 255)
ICE_D = (70, 140, 190, 255)
WHITE = (255, 255, 255, 255)
SILVER = (175, 206, 219, 255)


def blank() -> Image.Image:
    return Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))


def mask() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    m = Image.new("L", (SIZE, SIZE), 0)
    return m, ImageDraw.Draw(m)


def colorize(m: Image.Image, rgba: tuple[int, int, int, int]) -> Image.Image:
    im = blank()
    im.paste(rgba, mask=m)
    return im


def dilate(m: Image.Image, px: int) -> Image.Image:
    if px <= 0:
        return m
    # MaxFilter size must be odd.
    k = px * 2 + 1
    return m.filter(ImageFilter.MaxFilter(k))


def compose(layers: list[Image.Image]) -> Image.Image:
    out = blank()
    for layer in layers:
        out = Image.alpha_composite(out, layer)
    return out


def glow(m: Image.Image, rgba: tuple[int, int, int, int], radius: int = 28, alpha: int = 160) -> Image.Image:
    col = (rgba[0], rgba[1], rgba[2], alpha)
    g = colorize(dilate(m, 10), col).filter(ImageFilter.GaussianBlur(radius))
    return g


def outlined(fill_mask: Image.Image, fill: tuple, outline: tuple = NAVY, width: int = 14) -> list[Image.Image]:
    rim = dilate(fill_mask, width)
    hi = fill_mask.filter(ImageFilter.GaussianBlur(2))
    inner = Image.new("L", (SIZE, SIZE), 0)
    # soft inner light: erode by pasting a smaller copy
    small = fill_mask.copy()
    # highlight from top-left
    hi_m, hd = mask()
    # use fill_mask as base, multiply a vertical gradient later
    layers = [
        glow(fill_mask, fill),
        colorize(rim, outline),
        colorize(fill_mask, fill),
    ]
    # cream inner edge
    inner_edge = dilate(fill_mask, 0)
    erode_k = 7
    eroded = Image.new("L", (SIZE, SIZE), 0)
    # simple erode: invert, dilate, invert
    inv = Image.eval(fill_mask, lambda p: 255 - p)
    inv_d = dilate(inv, 4)
    inner_line = Image.eval(inv_d, lambda p: 255 - p)
    # ring = fill - inner
    ring = Image.new("L", (SIZE, SIZE), 0)
    fp = fill_mask.load()
    ip = inner_line.load()
    rp = ring.load()
    for y in range(SIZE):
        for x in range(SIZE):
            if fp[x, y] > 80 and ip[x, y] < 40:
                rp[x, y] = min(fp[x, y], 180)
    layers.append(colorize(ring, (min(255, fill[0] + 50), min(255, fill[1] + 50), min(255, fill[2] + 50), 160)))
    # top-left shine blob
    shine_m, sd = mask()
    sd.ellipse((CX - 90, CY - 140, CX + 20, CY - 20), fill=255)
    shine_m = Image.eval(ImageChops_multiply(shine_m, fill_mask), lambda p: p)
    layers.append(colorize(shine_m, (255, 255, 255, 70)))
    return layers


def ImageChops_multiply(a: Image.Image, b: Image.Image) -> Image.Image:
    from PIL import ImageChops
    return ImageChops.multiply(a, b)


def poly(d: ImageDraw.ImageDraw, pts: list[tuple[float, float]], fill=255) -> None:
    d.polygon([(int(x), int(y)) for x, y in pts], fill=fill)


def rot(pts: list[tuple[float, float]], origin: tuple[float, float], ang: float) -> list[tuple[float, float]]:
    c, s = math.cos(ang), math.sin(ang)
    ox, oy = origin
    out = []
    for x, y in pts:
        dx, dy = x - ox, y - oy
        out.append((ox + dx * c - dy * s, oy + dx * s + dy * c))
    return out


def bolt_pts(cx: float, cy: float, h: float, w: float) -> list[tuple[float, float]]:
    return [
        (cx - w * 0.15, cy - h),
        (cx + w * 0.35, cy - h * 0.12),
        (cx + w * 0.05, cy - h * 0.12),
        (cx + w * 0.45, cy + h),
        (cx - w * 0.05, cy + h * 0.18),
        (cx + w * 0.18, cy + h * 0.18),
        (cx - w * 0.42, cy - h * 0.05),
        (cx - w * 0.08, cy - h * 0.05),
    ]


def snowflake(d: ImageDraw.ImageDraw, cx: int, cy: int, r: int, w: int = 18) -> None:
    for i in range(6):
        ang = i * math.pi / 3.0
        x2 = cx + int(math.cos(ang) * r)
        y2 = cy + int(math.sin(ang) * r)
        d.line((cx, cy, x2, y2), fill=255, width=w)
        # arms
        bx = cx + int(math.cos(ang) * r * 0.55)
        by = cy + int(math.sin(ang) * r * 0.55)
        for side in (-1, 1):
            a2 = ang + side * 0.7
            d.line((bx, by, bx + int(math.cos(a2) * r * 0.28), by + int(math.sin(a2) * r * 0.28)), fill=255, width=max(10, w - 6))
    d.ellipse((cx - 22, cy - 22, cx + 22, cy + 22), fill=255)


def save(img: Image.Image, name: str) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / name
    img.save(path)
    print("wrote", path)


def stamp(draw_mask, fill, outline=NAVY, width=14) -> Image.Image:
    m, d = mask()
    draw_mask(d)
    return compose(outlined(m, fill, outline, width))


# --- individual icons -------------------------------------------------


def zapper_new() -> Image.Image:
    m, d = mask()
    # grip
    grip = rot([(CX - 10, CY + 10), (CX + 55, CY + 30), (CX + 40, CY + 145), (CX - 30, CY + 125)], (CX, CY + 40), 0.35)
    poly(d, grip)
    # body
    d.rounded_rectangle((CX - 150, CY - 40, CX + 90, CY + 55), radius=36, fill=255)
    # barrel
    d.rounded_rectangle((CX + 70, CY - 18, CX + 175, CY + 28), radius=14, fill=255)
    # tesla bulb
    d.ellipse((CX - 55, CY - 145, CX + 55, CY - 25), fill=255)
    # muzzle nub
    d.ellipse((CX + 155, CY - 22, CX + 195, CY + 32), fill=255)
    img = compose(outlined(m, TEAL, NAVY, 13))
    # bulb glass
    glass, gd = mask()
    gd.ellipse((CX - 40, CY - 132, CX + 40, CY - 40), fill=255)
    img = compose([img, glow(glass, TEAL_H, 22, 200), colorize(dilate(glass, 6), NAVY), colorize(glass, TEAL_H)])
    hi, hd = mask()
    hd.ellipse((CX - 22, CY - 118, CX + 8, CY - 80), fill=255)
    img = Image.alpha_composite(img, colorize(hi, (255, 255, 255, 160)))
    # coral trigger
    tr, td = mask()
    td.ellipse((CX - 8, CY + 28, CX + 38, CY + 74), fill=255)
    img = Image.alpha_composite(img, colorize(dilate(tr, 5), NAVY))
    img = Image.alpha_composite(img, colorize(tr, CORAL))
    return img


def zapper_chain() -> Image.Image:
    m, d = mask()
    for i, ang in enumerate((-0.55, 0.0, 0.55)):
        pts = bolt_pts(CX, CY - 10, 170, 70)
        poly(d, rot(pts, (CX, CY), ang))
    img = compose(outlined(m, TEAL, NAVY, 12))
    core, cd = mask()
    cd.ellipse((CX - 36, CY - 36, CX + 36, CY + 36), fill=255)
    img = compose([img, glow(core, CREAM, 18, 180), colorize(dilate(core, 6), NAVY), colorize(core, CREAM)])
    return img


def zapper_voltage() -> Image.Image:
    m, d = mask()
    poly(d, bolt_pts(CX, CY, 195, 110))
    d.ellipse((CX - 28, CY - 200, CX + 28, CY - 145), fill=255)
    d.ellipse((CX - 34, CY + 145, CX + 34, CY + 210), fill=255)
    return compose(outlined(m, TEAL_H, NAVY, 14))


def zapper_overload() -> Image.Image:
    m, d = mask()
    spikes = 8
    r0, r1 = 70, 200
    pts = []
    for i in range(spikes * 2):
        ang = i * math.pi / spikes - math.pi / 2
        r = r1 if i % 2 == 0 else r0
        pts.append((CX + math.cos(ang) * r, CY + math.sin(ang) * r))
    poly(d, pts)
    d.ellipse((CX - 80, CY - 80, CX + 80, CY + 80), fill=255)
    img = compose(outlined(m, CORAL, NAVY, 13))
    core, cd = mask()
    cd.ellipse((CX - 48, CY - 48, CX + 48, CY + 48), fill=255)
    img = compose([img, colorize(dilate(core, 6), NAVY), colorize(core, MUSTARD)])
    return img


def dis_new() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 110, CY - 110, CX + 110, CY + 110), fill=255)
    # ring as thick ellipse outline via two ellipses difference is hard; draw a rotated oval bar
    ring, rd = mask()
    rd.ellipse((CX - 175, CY - 48, CX + 175, CY + 48), fill=255)
    inner, idr = mask()
    idr.ellipse((CX - 140, CY - 28, CX + 140, CY + 28), fill=255)
    from PIL import ImageChops
    ring = ImageChops.subtract(ring, inner)
    m = ImageChops.lighter(m, ring)
    img = compose(outlined(m, LIME, NAVY, 13))
    hi, hd = mask()
    hd.ellipse((CX - 70, CY - 80, CX - 10, CY - 20), fill=255)
    img = Image.alpha_composite(img, colorize(hi, (230, 255, 200, 140)))
    return img


def dis_blast() -> Image.Image:
    m, d = mask()
    for r, w in ((200, 22), (145, 22), (90, 22)):
        d.ellipse((CX - r, CY - r, CX + r, CY + r), outline=255, width=w)
    d.ellipse((CX - 40, CY - 40, CX + 40, CY + 40), fill=255)
    return compose(outlined(m, LIME, NAVY, 12))


def dis_payload() -> Image.Image:
    m, d = mask()
    d.rounded_rectangle((CX - 55, CY - 175, CX + 55, CY + 175), radius=55, fill=255)
    d.ellipse((CX - 70, CY - 200, CX + 70, CY - 120), fill=255)
    d.ellipse((CX - 70, CY + 120, CX + 70, CY + 200), fill=255)
    img = compose(outlined(m, LIME_D, NAVY, 13))
    band, bd = mask()
    bd.rectangle((CX - 70, CY - 28, CX + 70, CY + 28), fill=255)
    img = compose([img, colorize(dilate(band, 4), NAVY), colorize(band, LIME)])
    return img


def dis_shatter() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 125, CY - 125, CX + 125, CY + 125), fill=255)
    shards = [
        [(CX + 90, CY - 40), (CX + 210, CY - 90), (CX + 150, CY + 20)],
        [(CX - 30, CY + 100), (CX - 140, CY + 200), (CX + 40, CY + 170)],
        [(CX - 110, CY - 60), (CX - 210, CY - 20), (CX - 150, CY + 70)],
        [(CX + 40, CY - 130), (CX + 20, CY - 220), (CX + 120, CY - 170)],
    ]
    for s in shards:
        poly(d, s)
    img = compose(outlined(m, LIME, NAVY, 12))
    crack, cd = mask()
    cd.line((CX - 20, CY - 90, CX + 10, CY - 10), fill=255, width=14)
    cd.line((CX + 10, CY - 10, CX - 40, CY + 80), fill=255, width=12)
    cd.line((CX + 10, CY - 10, CX + 80, CY + 30), fill=255, width=12)
    img = Image.alpha_composite(img, colorize(dilate(crack, 3), NAVY))
    img = Image.alpha_composite(img, colorize(crack, CREAM))
    return img


def probe_new() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 130, CY - 110, CX + 130, CY + 150), fill=255)
    # antenna
    d.rectangle((CX - 12, CY - 200, CX + 12, CY - 90), fill=255)
    d.ellipse((CX - 32, CY - 230, CX + 32, CY - 166), fill=255)
    img = compose(outlined(m, PURPLE, NAVY, 13))
    # silver ring
    ring, rd = mask()
    rd.ellipse((CX - 155, CY + 10, CX + 155, CY + 70), fill=255)
    inn, idr = mask()
    idr.ellipse((CX - 125, CY + 22, CX + 125, CY + 58), fill=255)
    from PIL import ImageChops
    ring = ImageChops.subtract(ring, inn)
    img = compose([img, colorize(dilate(ring, 5), NAVY), colorize(ring, SILVER)])
    # lens
    lens, ld = mask()
    ld.ellipse((CX - 48, CY - 20, CX + 48, CY + 76), fill=255)
    img = compose([img, colorize(dilate(lens, 6), NAVY), colorize(lens, PURPLE_H)])
    hi, hd = mask()
    hd.ellipse((CX - 22, CY - 6, CX + 6, CY + 28), fill=255)
    img = Image.alpha_composite(img, colorize(hi, (255, 255, 255, 150)))
    # coral antenna tip
    tip, td = mask()
    td.ellipse((CX - 26, CY - 226, CX + 26, CY - 174), fill=255)
    img = compose([img, colorize(dilate(tip, 5), NAVY), colorize(tip, CORAL)])
    return img


def probe_swarm() -> Image.Image:
    m, d = mask()
    spots = [(CX, CY - 95), (CX - 110, CY + 70), (CX + 110, CY + 70)]
    rs = [78, 70, 70]
    for (x, y), r in zip(spots, rs):
        d.ellipse((x - r, y - r, x + r, y + r), fill=255)
        d.rectangle((x - 8, y - r - 50, x + 8, y - r + 8), fill=255)
        d.ellipse((x - 20, y - r - 70, x + 20, y - r - 30), fill=255)
    img = compose(outlined(m, PURPLE, NAVY, 12))
    for (x, y), r in zip(spots, rs):
        lens, ld = mask()
        ld.ellipse((x - 22, y - 8, x + 22, y + 36), fill=255)
        img = compose([img, colorize(dilate(lens, 4), NAVY), colorize(lens, PURPLE_H)])
    return img


def probe_needle() -> Image.Image:
    m, d = mask()
    pts = [
        (CX + 20, CY - 210),
        (CX + 55, CY + 40),
        (CX + 10, CY + 40),
        (CX - 10, CY + 200),
        (CX - 55, CY + 200),
        (CX - 20, CY + 40),
        (CX - 50, CY + 40),
    ]
    poly(d, rot(pts, (CX, CY), 0.35))
    d.ellipse((CX - 70, CY - 20, CX + 50, CY + 100), fill=255)
    return compose(outlined(m, PURPLE_H, NAVY, 13))


def probe_tag() -> Image.Image:
    m, d = mask()
    r = 175
    d.arc((CX - r, CY - r, CX + r, CY + r), 0, 360, fill=255, width=28)
    d.rectangle((CX - 16, CY - 210, CX + 16, CY - 130), fill=255)
    d.rectangle((CX - 16, CY + 130, CX + 16, CY + 210), fill=255)
    d.rectangle((CX - 210, CY - 16, CX - 130, CY + 16), fill=255)
    d.rectangle((CX + 130, CY - 16, CX + 210, CY + 16), fill=255)
    # diamond mark
    poly(d, [(CX, CY - 70), (CX + 70, CY), (CX, CY + 70), (CX - 70, CY)])
    img = compose(outlined(m, PURPLE, NAVY, 12))
    core, cd = mask()
    poly(cd, [(CX, CY - 40), (CX + 40, CY), (CX, CY + 40), (CX - 40, CY)])
    img = compose([img, colorize(core, MUSTARD)])
    return img


def cryo_new() -> Image.Image:
    m, d = mask()
    # hex crystal
    r = 160
    hexpts = [(CX + r * math.cos(i * math.pi / 3 - math.pi / 6), CY + r * math.sin(i * math.pi / 3 - math.pi / 6) - 10) for i in range(6)]
    poly(d, hexpts)
    poly(d, [(CX, CY - 210), (CX + 55, CY - 80), (CX - 55, CY - 80)])
    ring, rd = mask()
    rd.ellipse((CX - 170, CY + 70, CX + 170, CY + 150), fill=255)
    inn, idr = mask()
    idr.ellipse((CX - 135, CY + 88, CX + 135, CY + 132), fill=255)
    from PIL import ImageChops
    ring = ImageChops.subtract(ring, inn)
    m = ImageChops.lighter(m, ring)
    img = compose(outlined(m, ICE, NAVY, 13))
    hi, hd = mask()
    hd.polygon([(CX - 40, CY - 40), (CX - 10, CY - 150), (CX + 8, CY - 40)], fill=255)
    img = Image.alpha_composite(img, colorize(hi, (255, 255, 255, 120)))
    return img


def cryo_hail() -> Image.Image:
    m, d = mask()
    crystals = [(CX - 110, CY - 40, 70), (CX + 20, CY - 110, 90), (CX + 120, CY + 40, 64)]
    for x, y, r in crystals:
        hexpts = [(x + r * math.cos(i * math.pi / 3 - math.pi / 6), y + r * math.sin(i * math.pi / 3 - math.pi / 6)) for i in range(6)]
        poly(d, hexpts)
        poly(d, [(x, y - r * 1.15), (x + r * 0.4, y - r * 0.2), (x - r * 0.4, y - r * 0.2)])
    return compose(outlined(m, ICE, NAVY, 12))


def cryo_frost() -> Image.Image:
    m, d = mask()
    snowflake(d, CX, CY, 195, 22)
    return compose(outlined(m, ICE, NAVY, 12))


def cryo_permafrost() -> Image.Image:
    m, d = mask()
    d.rounded_rectangle((CX - 150, CY - 150, CX + 150, CY + 170), radius=28, fill=255)
    # inner crystal
    r = 90
    hexpts = [(CX + r * math.cos(i * math.pi / 3 - math.pi / 6), CY + r * math.sin(i * math.pi / 3 - math.pi / 6) - 10) for i in range(6)]
    poly(d, hexpts)
    img = compose(outlined(m, ICE_D, NAVY, 13))
    lock, ld = mask()
    ld.rounded_rectangle((CX - 50, CY + 10, CX + 50, CY + 90), radius=12, fill=255)
    ld.arc((CX - 38, CY - 50, CX + 38, CY + 30), 180, 0, fill=255, width=18)
    img = compose([img, colorize(dilate(lock, 5), NAVY), colorize(lock, MUSTARD)])
    return img


PINK = (244, 143, 177, 255)
PINK_H = (255, 190, 214, 255)
EMBER = (239, 118, 94, 255)
GOLD = (243, 199, 94, 255)


def grenade_new() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 110, CY - 90, CX + 110, CY + 130), fill=255)
    d.rectangle((CX - 22, CY - 150, CX + 22, CY - 70), fill=255)
    d.ellipse((CX - 40, CY - 190, CX + 40, CY - 110), fill=255)
    return compose(outlined(m, EMBER, NAVY, 13))


def grenade_blast() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 70, CY - 70, CX + 70, CY + 70), fill=255)
    for i in range(10):
        ang = i * math.tau / 10
        x2 = CX + int(math.cos(ang) * 200)
        y2 = CY + int(math.sin(ang) * 200)
        d.line((CX, CY, x2, y2), fill=255, width=22)
        d.ellipse((x2 - 22, y2 - 22, x2 + 22, y2 + 22), fill=255)
    return compose(outlined(m, EMBER, NAVY, 12))


def grenade_trigger() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 150, CY - 40, CX + 150, CY + 160), fill=255)
    d.ellipse((CX - 90, CY - 180, CX + 90, CY + 20), fill=255)
    img = compose(outlined(m, EMBER, NAVY, 12))
    # white blink dot
    blink, bd = mask()
    bd.ellipse((CX - 36, CY - 150, CX + 36, CY - 78), fill=255)
    img = compose([img, colorize(dilate(blink, 5), NAVY), colorize(blink, WHITE)])
    return img


def grenade_barrage() -> Image.Image:
    m, d = mask()
    for dx, dy, r in ((-110, 40, 78), (0, -30, 90), (110, 50, 78)):
        d.ellipse((CX + dx - r, CY + dy - r, CX + dx + r, CY + dy + r), fill=255)
    return compose(outlined(m, EMBER, NAVY, 12))


def disc_new() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 170, CY - 170, CX + 170, CY + 170), fill=255)
    inn, idr = mask()
    idr.ellipse((CX - 70, CY - 70, CX + 70, CY + 70), fill=255)
    from PIL import ImageChops
    ring = ImageChops.subtract(m, inn)
    return compose(outlined(ring, PINK, NAVY, 13))


def disc_volley() -> Image.Image:
    m, d = mask()
    for dx, dy, r in ((-120, 40, 88), (0, -70, 88), (120, 40, 88)):
        d.ellipse((CX + dx - r, CY + dy - r, CX + dx + r, CY + dy + r), fill=255)
        inn = Image.new("L", (SIZE, SIZE), 0)
        ImageDraw.Draw(inn).ellipse((CX + dx - r * 0.4, CY + dy - r * 0.4, CX + dx + r * 0.4, CY + dy + r * 0.4), fill=255)
        from PIL import ImageChops
        m = ImageChops.lighter(m, ImageChops.subtract(Image.new("L", (SIZE, SIZE), 0), inn) if False else m)
    # three rings: draw outer then punch holes via subtract after
    m, d = mask()
    from PIL import ImageChops
    acc = Image.new("L", (SIZE, SIZE), 0)
    for dx, dy, r in ((-120, 40, 88), (0, -70, 88), (120, 40, 88)):
        ring = Image.new("L", (SIZE, SIZE), 0)
        rd = ImageDraw.Draw(ring)
        rd.ellipse((CX + dx - r, CY + dy - r, CX + dx + r, CY + dy + r), fill=255)
        hole = Image.new("L", (SIZE, SIZE), 0)
        ImageDraw.Draw(hole).ellipse((CX + dx - r * 0.42, CY + dy - r * 0.42, CX + dx + r * 0.42, CY + dy + r * 0.42), fill=255)
        acc = ImageChops.lighter(acc, ImageChops.subtract(ring, hole))
    return compose(outlined(acc, PINK, NAVY, 12))


def disc_orbit() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 36, CY - 36, CX + 36, CY + 36), fill=255)
    d.arc((CX - 110, CY - 110, CX + 110, CY + 110), 210, 70, fill=255, width=24)
    d.arc((CX - 190, CY - 190, CX + 190, CY + 190), 40, 280, fill=255, width=28)
    d.ellipse((CX + 140, CY - 50, CX + 200, CY + 10), fill=255)
    return compose(outlined(m, PINK, NAVY, 12))


def disc_edge() -> Image.Image:
    m, d = mask()
    pts = [
        (CX, CY - 200),
        (CX + 40, CY - 40),
        (CX + 200, CY),
        (CX + 40, CY + 40),
        (CX, CY + 200),
        (CX - 40, CY + 40),
        (CX - 200, CY),
        (CX - 40, CY - 40),
    ]
    poly(d, pts)
    return compose(outlined(m, PINK_H, NAVY, 13))


def heal() -> Image.Image:
    m, d = mask()
    # helmet dome
    d.ellipse((CX - 150, CY - 170, CX + 150, CY + 90), fill=255)
    d.pieslice((CX - 150, CY - 40, CX + 150, CY + 160), 0, 180, fill=255)
    d.rounded_rectangle((CX - 160, CY + 40, CX + 160, CY + 110), radius=20, fill=255)
    img = compose(outlined(m, TEAL_H, NAVY, 13))
    # glass shine
    hi, hd = mask()
    hd.ellipse((CX - 90, CY - 120, CX + 20, CY - 10), fill=255)
    img = Image.alpha_composite(img, colorize(hi, (255, 255, 255, 90)))
    # plus
    plus, pd = mask()
    pd.rounded_rectangle((CX - 22, CY - 70, CX + 22, CY + 50), radius=10, fill=255)
    pd.rounded_rectangle((CX - 70, CY - 22, CX + 70, CY + 22), radius=10, fill=255)
    img = compose([img, colorize(dilate(plus, 6), NAVY), colorize(plus, MUSTARD)])
    return img


LIME_G = (150, 220, 55, 255)
LIME_G_D = (90, 160, 40, 255)
ACID = (170, 90, 210, 255)
CYAN_R = (50, 200, 230, 255)
SAUCER_Y = (255, 210, 70, 255)
SAUCER_R = (230, 70, 50, 255)
MINT = (140, 230, 180, 255)


def goo_new() -> Image.Image:
    m, d = mask()
    d.rounded_rectangle((CX - 160, CY - 50, CX + 90, CY + 50), radius=40, fill=255)
    d.ellipse((CX + 70, CY - 28, CX + 190, CY + 28), fill=255)
    d.rounded_rectangle((CX - 20, CY + 20, CX + 50, CY + 150), radius=22, fill=255)
    img = compose(outlined(m, SILVER, NAVY, 13))
    tank, td = mask()
    td.ellipse((CX - 70, CY - 40, CX + 50, CY + 40), fill=255)
    img = compose([img, glow(tank, LIME_G, 20, 180), colorize(dilate(tank, 6), NAVY), colorize(tank, LIME_G)])
    hi, hd = mask()
    hd.ellipse((CX - 40, CY - 28, CX - 8, CY + 4), fill=255)
    img = Image.alpha_composite(img, colorize(hi, (230, 255, 160, 150)))
    return img


def goo_gloop() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 170, CY - 40, CX + 170, CY + 90), fill=255)
    d.ellipse((CX - 90, CY - 110, CX + 40, CY + 20), fill=255)
    d.ellipse((CX + 40, CY - 20, CX + 190, CY + 80), fill=255)
    return compose(outlined(m, LIME_G, NAVY, 13))


def goo_stickier() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 150, CY - 80, CX + 150, CY + 140), fill=255)
    img = compose(outlined(m, LIME_G_D, NAVY, 13))
    drop, dd = mask()
    dd.ellipse((CX - 40, CY - 160, CX + 40, CY - 40), fill=255)
    dd.polygon([(CX - 20, CY - 50), (CX + 20, CY - 50), (CX, CY + 40)], fill=255)
    img = compose([img, colorize(dilate(drop, 6), NAVY), colorize(drop, LIME_G)])
    return img


def goo_splatter() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 50, CY - 50, CX + 50, CY + 50), fill=255)
    for ang, r in ((-0.6, 160), (0.15, 190), (0.9, 150), (2.4, 170), (-2.2, 140)):
        x = CX + math.cos(ang) * r
        y = CY + math.sin(ang) * r
        d.ellipse((x - 38, y - 28, x + 38, y + 28), fill=255)
    return compose(outlined(m, LIME_G, NAVY, 12))


def rain_new() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 130, CY - 90, CX + 130, CY + 170), fill=255)
    d.rectangle((CX - 12, CY - 200, CX + 12, CY - 70), fill=255)
    d.ellipse((CX - 34, CY - 230, CX + 34, CY - 162), fill=255)
    img = compose(outlined(m, SILVER, NAVY, 13))
    eye, ed = mask()
    ed.ellipse((CX - 55, CY - 10, CX + 55, CY + 100), fill=255)
    img = compose([img, glow(eye, CYAN_R, 18, 180), colorize(dilate(eye, 6), NAVY), colorize(eye, CYAN_R)])
    hi, hd = mask()
    hd.ellipse((CX - 20, CY + 10, CX + 10, CY + 48), fill=255)
    img = Image.alpha_composite(img, colorize(hi, (255, 255, 255, 170)))
    return img


def rain_volley() -> Image.Image:
    m, d = mask()
    for dx in (-90, 0, 90):
        d.polygon([(CX + dx, CY - 190), (CX + dx + 28, CY + 40), (CX + dx - 28, CY + 40)], fill=255)
        d.ellipse((CX + dx - 22, CY + 20, CX + dx + 22, CY + 170), fill=255)
    return compose(outlined(m, CYAN_R, NAVY, 12))


def rain_homing() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 40, CY - 40, CX + 40, CY + 40), fill=255)
    d.arc((CX - 160, CY - 160, CX + 160, CY + 160), 200, 520, fill=255, width=28)
    d.polygon([(CX + 40, CY - 180), (CX + 90, CY - 40), (CX - 10, CY - 70)], fill=255)
    return compose(outlined(m, CYAN_R, NAVY, 13))


def rain_impact() -> Image.Image:
    m, d = mask()
    for r, w in ((190, 22), (130, 22), (70, 22)):
        d.ellipse((CX - r, CY - r * 0.55, CX + r, CY + r * 0.55), outline=255, width=w)
    d.ellipse((CX - 28, CY - 28, CX + 28, CY + 28), fill=255)
    return compose(outlined(m, CYAN_R, NAVY, 12))


def saucer_new() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 190, CY - 20, CX + 190, CY + 90), fill=255)
    d.ellipse((CX - 90, CY - 140, CX + 90, CY + 40), fill=255)
    img = compose(outlined(m, SILVER, NAVY, 13))
    dome, dd = mask()
    dd.ellipse((CX - 70, CY - 130, CX + 70, CY + 10), fill=255)
    img = compose([img, glow(dome, ICE, 16, 160), colorize(dilate(dome, 5), NAVY), colorize(dome, ICE)])
    return img


def saucer_beam() -> Image.Image:
    m, d = mask()
    d.polygon([(CX - 18, CY - 200), (CX + 18, CY - 200), (CX + 110, CY + 200), (CX - 110, CY + 200)], fill=255)
    img = compose(outlined(m, SAUCER_Y, NAVY, 12))
    core, cd = mask()
    cd.polygon([(CX - 8, CY - 180), (CX + 8, CY - 180), (CX + 40, CY + 180), (CX - 40, CY + 180)], fill=255)
    img = compose([img, colorize(core, SAUCER_R)])
    return img


def saucer_squadron() -> Image.Image:
    m, d = mask()
    for cx, cy, s in ((CX, CY - 90, 1.0), (CX - 110, CY + 70, 0.78), (CX + 110, CY + 70, 0.78)):
        d.ellipse((cx - 90 * s, cy - 18 * s, cx + 90 * s, cy + 40 * s), fill=255)
        d.ellipse((cx - 40 * s, cy - 70 * s, cx + 40 * s, cy + 10 * s), fill=255)
    return compose(outlined(m, SILVER, NAVY, 12))


def saucer_abduct() -> Image.Image:
    m, d = mask()
    d.polygon([(CX - 30, CY - 160), (CX + 30, CY - 160), (CX + 150, CY + 180), (CX - 150, CY + 180)], fill=255)
    d.ellipse((CX - 80, CY - 200, CX + 80, CY - 80), fill=255)
    return compose(outlined(m, MINT, NAVY, 13))


VIOLET = (155, 122, 232, 255)
VIOLET_H = (210, 190, 255, 255)


def tk_new() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 70, CY - 170, CX + 70, CY - 20), fill=255)
    d.polygon([(CX - 20, CY - 30), (CX + 20, CY - 30), (CX + 55, CY + 160), (CX - 55, CY + 160)], fill=255)
    d.ellipse((CX + 40, CY - 40, CX + 170, CY + 90), fill=255)
    img = compose(outlined(m, SILVER, NAVY, 13))
    glow_m, gd = mask()
    gd.ellipse((CX - 50, CY - 150, CX + 50, CY - 40), fill=255)
    img = compose([img, glow(glow_m, VIOLET, 22, 190), colorize(dilate(glow_m, 5), NAVY), colorize(glow_m, VIOLET_H)])
    return img


def tk_lift() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 40, CY - 200, CX + 40, CY - 110), fill=255)
    d.polygon([(CX - 28, CY - 120), (CX + 28, CY - 120), (CX + 48, CY + 40), (CX - 48, CY + 40)], fill=255)
    d.ellipse((CX - 150, CY + 80, CX + 150, CY + 200), outline=255, width=22)
    return compose(outlined(m, VIOLET, NAVY, 13))


def tk_hurl() -> Image.Image:
    m, d = mask()
    d.arc((CX - 200, CY - 80, CX + 80, CY + 200), 200, 430, fill=255, width=28)
    d.ellipse((CX + 70, CY - 160, CX + 160, CY - 70), fill=255)
    d.ellipse((CX - 40, CY + 90, CX + 40, CY + 170), fill=255)
    return compose(outlined(m, VIOLET, NAVY, 12))


def tk_mind() -> Image.Image:
    m, d = mask()
    d.ellipse((CX - 90, CY - 140, CX + 90, CY + 60), fill=255)
    d.arc((CX - 160, CY - 160, CX + 160, CY + 160), 30, 330, fill=255, width=24)
    d.ellipse((CX - 24, CY + 80, CX + 24, CY + 190), fill=255)
    return compose(outlined(m, VIOLET_H, NAVY, 13))


ICONS = {
    "zapper.png": zapper_new,
    "zapper_targets.png": zapper_chain,
    "zapper_damage.png": zapper_voltage,
    "zapper_stun.png": zapper_overload,
    "disintegrator.png": dis_new,
    "disintegrator_blast.png": dis_blast,
    "disintegrator_damage.png": dis_payload,
    "disintegrator_execute.png": dis_shatter,
    "probe.png": probe_new,
    "probe_drones.png": probe_swarm,
    "probe_damage.png": probe_needle,
    "probe_mark.png": probe_tag,
    "cryo.png": cryo_new,
    "cryo_pierce.png": cryo_hail,
    "cryo_damage.png": cryo_frost,
    "cryo_freeze.png": cryo_permafrost,
    "heal.png": heal,
    "grenade.png": grenade_new,
    "grenade_blast.png": grenade_blast,
    "grenade_trigger.png": grenade_trigger,
    "grenade_barrage.png": grenade_barrage,
    "disc.png": disc_new,
    "disc_volley.png": disc_volley,
    "disc_orbit.png": disc_orbit,
    "disc_edge.png": disc_edge,
    "goo.png": goo_new,
    "goo_gloop.png": goo_gloop,
    "goo_stickier.png": goo_stickier,
    "goo_splatter.png": goo_splatter,
    "probe_rain.png": rain_new,
    "probe_rain_volley.png": rain_volley,
    "probe_rain_homing.png": rain_homing,
    "probe_rain_impact.png": rain_impact,
    "saucer.png": saucer_new,
    "saucer_beam.png": saucer_beam,
    "saucer_squadron.png": saucer_squadron,
    "saucer_abduct.png": saucer_abduct,
    "telekinesis.png": tk_new,
    "telekinesis_lift.png": tk_lift,
    "telekinesis_hurl.png": tk_hurl,
    "telekinesis_mind.png": tk_mind,
}

LABELS = [
    ("zapper.png", "Zapper"),
    ("zapper_targets.png", "Chain"),
    ("zapper_damage.png", "Voltage"),
    ("zapper_stun.png", "Overload"),
    ("disintegrator.png", "Disintegrator"),
    ("disintegrator_blast.png", "Blast"),
    ("disintegrator_damage.png", "Payload"),
    ("disintegrator_execute.png", "Shatter"),
    ("probe.png", "Probe"),
    ("probe_drones.png", "Swarm"),
    ("probe_damage.png", "Needle"),
    ("probe_mark.png", "Tag"),
    ("cryo.png", "Cryo"),
    ("cryo_pierce.png", "Hail"),
    ("cryo_damage.png", "Frost"),
    ("cryo_freeze.png", "Permafrost"),
    ("heal.png", "Heal"),
    ("grenade.png", "Grenade"),
    ("grenade_blast.png", "Blast"),
    ("grenade_trigger.png", "Trigger"),
    ("grenade_barrage.png", "Barrage"),
    ("disc.png", "Disc"),
    ("disc_volley.png", "Volley"),
    ("disc_orbit.png", "Loop"),
    ("disc_edge.png", "Edge"),
    ("goo.png", "Goo Blaster"),
    ("goo_gloop.png", "Gloop"),
    ("goo_stickier.png", "Stickier"),
    ("goo_splatter.png", "Splatter"),
    ("probe_rain.png", "Probe Rain"),
    ("probe_rain_volley.png", "Volley"),
    ("probe_rain_homing.png", "Homing"),
    ("probe_rain_impact.png", "Impact"),
    ("saucer.png", "Saucer"),
    ("saucer_beam.png", "Beam"),
    ("saucer_squadron.png", "Squadron"),
    ("saucer_abduct.png", "Abduct"),
    ("telekinesis.png", "Telekinesis"),
    ("telekinesis_lift.png", "Lift"),
    ("telekinesis_hurl.png", "Hurl"),
    ("telekinesis_mind.png", "Mind"),
]


def contact_sheet() -> None:
    cols, rows = 5, 9
    cell = 280
    pad = 24
    sheet = Image.new("RGBA", (cols * cell + pad * 2, rows * cell + pad * 2 + 20), (37, 53, 76, 255))
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
    d = ImageDraw.Draw(sheet)
    for i, (name, label) in enumerate(LABELS):
        img = Image.open(OUT / name).convert("RGBA").resize((200, 200), Image.Resampling.LANCZOS)
        x = pad + (i % cols) * cell + 40
        y = pad + (i // cols) * cell + 8
        # badge
        d.rounded_rectangle((x - 16, y - 8, x + 216, y + 236), radius=24, fill=(26, 36, 51, 255), outline=(175, 206, 219, 255), width=4)
        sheet.alpha_composite(img, (x, y))
        tw = d.textlength(label, font=font)
        d.text((x + 100 - tw / 2, y + 204), label, font=font, fill=CREAM)
    OUT.mkdir(parents=True, exist_ok=True)
    sheet.save(SHEET)
    print("wrote", SHEET)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, fn in ICONS.items():
        save(fn(), name)
    contact_sheet()


if __name__ == "__main__":
    main()
