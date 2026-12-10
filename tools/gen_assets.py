#!/usr/bin/env python3
"""Generate palette-locked placeholder art and synthesized CC0 SFX for PEBBLE-9."""

from __future__ import annotations

import math
import os
import random
import struct
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]

# Locked palette
SILVER = (175, 206, 219, 255)
TEAL = (81, 191, 180, 255)
MUSTARD = (243, 199, 94, 255)
CORAL = (239, 118, 94, 255)
PURPLE = (136, 121, 196, 255)
NAVY = (37, 53, 76, 255)
CREAM = (244, 232, 209, 255)
WHITE = (255, 255, 255, 255)
ELECTRIC = (140, 230, 255, 255)
GREEN = (92, 224, 168, 255)
TRANSPARENT = (0, 0, 0, 0)


def ensure(path: Path) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    return path


def new_canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), TRANSPARENT)


def add_outline(img: Image.Image, color=NAVY, width: int = 2) -> Image.Image:
    alpha = img.split()[-1]
    dilated = alpha
    for _ in range(width):
        dilated = dilated.filter(ImageFilter.MaxFilter(3))
    ring = ImageChops.subtract(dilated, alpha)
    outline = Image.new("RGBA", img.size, color)
    outline.putalpha(ring)
    out = new_canvas(*img.size)
    out.alpha_composite(outline)
    out.alpha_composite(img)
    return out


def circle(draw: ImageDraw.ImageDraw, xy, r, fill):
    x, y = xy
    draw.ellipse((x - r, y - r, x + r, y + r), fill=fill)


def ellipse(draw: ImageDraw.ImageDraw, cx, cy, rx, ry, fill):
    draw.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=fill)


def save(img: Image.Image, rel: str) -> None:
    path = ensure(ROOT / rel)
    img.save(path, "PNG")


def lerp(a, b, t):
    return a + (b - a) * t


# ---------------------------------------------------------------------------
# Pebble-9
# ---------------------------------------------------------------------------

def draw_pebble(frame: str, i: int, n: int) -> Image.Image:
    img = new_canvas(64, 64)
    d = ImageDraw.Draw(img)
    t = i / max(n - 1, 1)
    bob = 0
    squash = 1.0
    lean = 0
    flash = False
    if frame == "idle":
        bob = int(round(math.sin(t * math.pi * 2) * 1.5))
        squash = 1.0 + math.sin(t * math.pi * 2) * 0.04
    elif frame == "walk":
        bob = int(round(abs(math.sin(t * math.pi * 2)) * 3))
        squash = 1.0 + math.sin(t * math.pi * 2) * 0.08
        lean = math.sin(t * math.pi * 2) * 2
    elif frame == "hurt":
        bob = -1
        flash = i == 0
        lean = -3 if i == 0 else 2

    body_col = PURPLE if not flash else WHITE
    head_col = SILVER if not flash else WHITE
    belly = TEAL if not flash else WHITE

    # shadow
    ellipse(d, 32, 58, 12, 4, (37, 53, 76, 70))

    # tiny body
    by = 50 - bob
    bx = 32 + lean
    brx, bry = 8, int(7 * squash)
    ellipse(d, bx, by, brx, bry, body_col)
    ellipse(d, bx, by + 1, 5, 3, belly)

    # arms
    d.ellipse((bx - 12, by - 4, bx - 4, by + 4), fill=head_col)
    d.ellipse((bx + 4, by - 4, bx + 12, by + 4), fill=head_col)

    # feet
    d.ellipse((bx - 9, by + 3, bx - 2, by + 8), fill=NAVY)
    d.ellipse((bx + 2, by + 3, bx + 9, by + 8), fill=NAVY)

    # giant head
    hy = 28 - bob
    hx = 32 + lean * 0.4
    hr = 16
    ellipse(d, hx, hy, hr, int(hr * (1.02 - (squash - 1) * 0.4)), head_col)
    # highlight
    ellipse(d, hx - 5, hy - 6, 5, 3, (255, 255, 255, 90))
    # antenna nub
    ellipse(d, hx, hy - 16, 3, 3, TEAL)
    return add_outline(img, NAVY, 2)


def draw_face(mood: str) -> Image.Image:
    img = new_canvas(64, 64)
    d = ImageDraw.Draw(img)
    hx, hy = 32, 28
    eye_y = hy + 2
    if mood == "cute":
        ellipse(d, hx - 6, eye_y, 5, 6, NAVY)
        ellipse(d, hx + 6, eye_y, 5, 6, NAVY)
        ellipse(d, hx - 5, eye_y - 2, 2, 2, CREAM)
        ellipse(d, hx + 7, eye_y - 2, 2, 2, CREAM)
        d.arc((hx - 5, eye_y + 5, hx + 5, eye_y + 12), 20, 160, fill=NAVY, width=2)
    elif mood == "mischief":
        ellipse(d, hx - 6, eye_y, 4, 4, NAVY)
        ellipse(d, hx + 6, eye_y + 1, 4, 4, NAVY)
        ellipse(d, hx - 5, eye_y - 1, 1, 1, CREAM)
        ellipse(d, hx + 7, eye_y, 1, 1, CREAM)
        d.line((hx - 8, hy - 4, hx - 2, hy - 6), fill=NAVY, width=2)
        d.arc((hx - 2, eye_y + 4, hx + 8, eye_y + 11), 0, 140, fill=NAVY, width=2)
    elif mood == "smug":
        ellipse(d, hx - 6, eye_y + 1, 5, 3, NAVY)
        ellipse(d, hx + 6, eye_y + 1, 5, 3, NAVY)
        ellipse(d, hx - 4, eye_y, 1, 1, CREAM)
        ellipse(d, hx + 8, eye_y, 1, 1, CREAM)
        d.arc((hx - 6, eye_y + 5, hx + 8, eye_y + 12), 10, 170, fill=NAVY, width=2)
        d.line((hx + 6, eye_y + 8, hx + 10, eye_y + 6), fill=NAVY, width=2)
    else:  # evil
        ellipse(d, hx - 7, eye_y, 6, 3, CORAL)
        ellipse(d, hx + 7, eye_y, 6, 3, CORAL)
        ellipse(d, hx - 7, eye_y, 3, 2, TEAL)
        ellipse(d, hx + 7, eye_y, 3, 2, TEAL)
        d.line((hx - 10, hy - 5, hx - 2, hy - 2), fill=NAVY, width=2)
        d.line((hx + 2, hy - 2, hx + 10, hy - 5), fill=NAVY, width=2)
        d.arc((hx - 7, eye_y + 4, hx + 7, eye_y + 14), 10, 170, fill=NAVY, width=2)
        d.polygon([(hx - 3, eye_y + 8), (hx - 1, eye_y + 12), (hx + 1, eye_y + 8)], fill=CREAM)
    return add_outline(img, NAVY, 1)


def draw_helmet(hp: int) -> Image.Image:
    img = new_canvas(64, 64)
    d = ImageDraw.Draw(img)
    cx, cy = 32, 26
    # glass fill
    glass = Image.new("RGBA", (64, 64), TRANSPARENT)
    gd = ImageDraw.Draw(glass)
    ellipse(gd, cx, cy, 20, 19, (175, 206, 219, 70))
    ellipse(gd, cx - 6, cy - 8, 7, 4, (255, 255, 255, 70))
    img.alpha_composite(glass)
    d = ImageDraw.Draw(img)
    # rim
    d.ellipse((cx - 20, cy - 19, cx + 20, cy + 19), outline=SILVER, width=2)
    d.ellipse((cx - 8, cy + 14, cx + 8, cy + 20), fill=SILVER)
    # cracks by remaining HP (5 pristine … 1 shattered)
    if hp <= 4:
        d.line((44, 16, 48, 22), fill=NAVY, width=1)
        d.line((46, 18, 50, 17), fill=SILVER, width=1)
    if hp <= 3:
        d.line((24, 18, 40, 36), fill=NAVY, width=2)
        d.line((25, 19, 39, 35), fill=SILVER, width=1)
    if hp <= 2:
        for ang in range(0, 360, 40):
            rad = math.radians(ang)
            d.line(
                (cx, cy, cx + int(math.cos(rad) * 16), cy + int(math.sin(rad) * 14)),
                fill=NAVY,
                width=1,
            )
    if hp <= 1:
        # missing shard (clear a wedge) + extra shatter
        clear = Image.new("RGBA", (64, 64), TRANSPARENT)
        cd = ImageDraw.Draw(clear)
        cd.polygon([(46, 10), (58, 18), (50, 28), (42, 16)], fill=(0, 0, 0, 255))
        mask = clear.split()[-1]
        img.putalpha(ImageChops.subtract(img.split()[-1], mask))
        d = ImageDraw.Draw(img)
        d.line((40, 14, 50, 26), fill=NAVY, width=2)
        d.line((38, 22, 52, 20), fill=SILVER, width=1)
        ellipse(d, 50, 12, 2, 2, ELECTRIC)
    return add_outline(img, NAVY, 1)


def draw_aura() -> Image.Image:
    img = new_canvas(80, 80)
    d = ImageDraw.Draw(img)
    ellipse(d, 40, 42, 28, 32, (136, 121, 196, 70))
    ellipse(d, 40, 42, 20, 24, (239, 118, 94, 40))
    return img


def draw_pip(filled: bool) -> Image.Image:
    img = new_canvas(24, 24)
    d = ImageDraw.Draw(img)
    col = SILVER if filled else (37, 53, 76, 180)
    ellipse(d, 12, 11, 8, 8, col if filled else (37, 53, 76, 120))
    if filled:
        ellipse(d, 12, 11, 6, 6, (175, 206, 219, 80))
        ellipse(d, 9, 8, 2, 1, CREAM)
    d.ellipse((8, 17, 16, 21), fill=TEAL if filled else NAVY)
    return add_outline(img, NAVY, 1)


def gen_pebble() -> None:
    specs = {"idle": 4, "walk": 6, "hurt": 2}
    for name, n in specs.items():
        for i in range(n):
            save(draw_pebble(name, i, n), f"art/characters/pebble9/{name}_{i}.png")
    for mood in ("cute", "mischief", "smug", "evil"):
        save(draw_face(mood), f"art/characters/pebble9/face_{mood}.png")
    for hp in range(1, 6):
        save(draw_helmet(hp), f"art/characters/pebble9/helmet_crack_{hp}.png")
    save(draw_aura(), "art/characters/pebble9/aura.png")
    # portrait composites cute face + pristine helmet
    port = draw_pebble("idle", 0, 4)
    port.alpha_composite(draw_face("cute"))
    port.alpha_composite(draw_helmet(5))
    save(port.resize((128, 128), Image.NEAREST), "art/characters/pebble9/portrait.png")
    save(draw_pip(True), "art/ui/pip_helmet.png")
    save(draw_pip(False), "art/ui/pip_helmet_empty.png")


# ---------------------------------------------------------------------------
# Farmer body (no hat, no pickaxe)
# ---------------------------------------------------------------------------

def draw_farmer_body(frame: str, i: int, n: int, panic: bool = False) -> Image.Image:
    img = new_canvas(64, 64)
    d = ImageDraw.Draw(img)
    t = i / max(n - 1, 1)
    bob = 0
    lean = 0.0
    squash = 1.0
    arm_up = 0
    if frame == "idle":
        bob = int(round(math.sin(t * math.pi * 2)))
    elif frame == "run":
        bob = int(round(abs(math.sin(t * math.pi * 2)) * 3))
        lean = math.sin(t * math.pi * 2) * 7  # goofy wobble
        squash = 1.0 + math.sin(t * math.pi * 2) * 0.08
    elif frame == "limp":
        bob = int(round(abs(math.sin(t * math.pi)) * 2))
        lean = 6 + math.sin(t * math.pi * 2) * 4
        squash = 1.0 + abs(math.sin(t * math.pi)) * 0.12
    elif frame == "windup":
        lean = -8 - t * 4
        arm_up = 10 + t * 8
        bob = -1
    elif frame == "swing":
        lean = -6 + t * 16
        arm_up = 16 - t * 24
        bob = 1
    elif frame == "stagger":
        lean = -10 + t * 6
        bob = -2
        squash = 0.9
    elif frame == "twitch":
        lean = math.sin(i * 4.2) * 8
        bob = int(math.sin(i * 7.1) * 3)

    cx = 32 + lean * 0.25
    # shadow
    ellipse(d, 32, 58, 14, 4, (37, 53, 76, 80))

    # boots
    fy = 54 - bob
    d.ellipse((cx - 14, fy - 2, cx - 2, fy + 6), fill=NAVY)
    d.ellipse((cx + 2, fy - 2, cx + 14, fy + 6), fill=NAVY)

    # legs
    overall = SILVER
    shirt = CREAM
    ellipse(d, cx - 6, 48 - bob, 5, int(8 / squash), overall)
    ellipse(d, cx + 6, 48 - bob, 5, int(8 / squash), overall)

    # torso / overalls
    ty = 38 - bob
    ellipse(d, cx, ty, 12, int(12 * squash), overall)
    # bib
    d.rectangle((cx - 6, ty - 10, cx + 6, ty + 2), fill=overall)
    # shirt
    ellipse(d, cx, ty - 8, 10, 6, shirt)
    # straps
    d.line((cx - 6, ty - 10, cx - 5, ty + 2), fill=MUSTARD, width=2)
    d.line((cx + 6, ty - 10, cx + 5, ty + 2), fill=MUSTARD, width=2)
    # pocket
    d.rectangle((cx - 3, ty - 1, cx + 3, ty + 5), fill=TEAL)

    # arms
    ay = ty - 2 - arm_up * 0.15
    d.ellipse((cx - 18, ay - 4, cx - 8, ay + 6), fill=CREAM)
    d.ellipse((cx + 8, ay - 4 - arm_up * 0.2, cx + 18, ay + 6 - arm_up * 0.2), fill=CREAM)

    # head
    hy = 18 - bob
    hx = cx + lean * 0.15
    ellipse(d, hx, hy, 11, 10, CREAM)
    # angry blush
    ellipse(d, hx - 8, hy + 2, 2, 1, (CORAL[0], CORAL[1], CORAL[2], 140))
    ellipse(d, hx + 8, hy + 2, 2, 1, (CORAL[0], CORAL[1], CORAL[2], 140))

    # brows + eyes
    brow = CORAL if panic else NAVY
    if panic:
        ellipse(d, hx - 4, hy - 1, 3, 4, NAVY)
        ellipse(d, hx + 5, hy - 1, 3, 4, NAVY)
        ellipse(d, hx - 4, hy - 2, 1, 1, CREAM)
        ellipse(d, hx + 6, hy - 2, 1, 1, CREAM)
        d.arc((hx - 4, hy + 3, hx + 4, hy + 9), 200, 340, fill=NAVY, width=2)
        d.line((hx - 8, hy - 6, hx - 2, hy - 8), fill=brow, width=2)
        d.line((hx + 2, hy - 8, hx + 8, hy - 6), fill=brow, width=2)
    else:
        ellipse(d, hx - 4, hy, 3, 3, NAVY)
        ellipse(d, hx + 5, hy, 3, 3, NAVY)
        d.line((hx - 8, hy - 6, hx - 1, hy - 4), fill=NAVY, width=2)
        d.line((hx + 1, hy - 4, hx + 8, hy - 6), fill=NAVY, width=2)
        d.line((hx - 3, hy + 5, hx + 4, hy + 6), fill=NAVY, width=2)

    return add_outline(img, NAVY, 2)


def draw_hat(crooked: bool = False) -> Image.Image:
    img = new_canvas(64, 40)
    d = ImageDraw.Draw(img)
    cx, cy = 32, 22
    # brim
    ellipse(d, cx, cy + 6, 22, 7, MUSTARD)
    # crown
    ellipse(d, cx, cy - 2, 12, 10, MUSTARD)
    d.rectangle((cx - 12, cy - 2, cx + 12, cy + 6), fill=MUSTARD)
    # band
    d.rectangle((cx - 12, cy + 3, cx + 12, cy + 6), fill=CORAL)
    out = add_outline(img, NAVY, 2)
    if crooked:
        out = out.rotate(-28, resample=Image.NEAREST, expand=False)
    return out


def draw_pickaxe() -> Image.Image:
    img = new_canvas(48, 48)
    d = ImageDraw.Draw(img)
    # handle
    d.line((16, 40, 30, 10), fill=MUSTARD, width=4)
    # head
    d.polygon([(26, 8), (42, 14), (28, 16)], fill=SILVER)
    d.polygon([(26, 8), (10, 18), (26, 16)], fill=PURPLE)
    return add_outline(img, NAVY, 2)


def draw_panic_eyes() -> Image.Image:
    img = new_canvas(32, 16)
    d = ImageDraw.Draw(img)
    ellipse(d, 8, 8, 5, 6, CREAM)
    ellipse(d, 24, 8, 5, 6, CREAM)
    ellipse(d, 8, 8, 3, 4, NAVY)
    ellipse(d, 24, 8, 3, 4, NAVY)
    ellipse(d, 9, 6, 1, 1, CREAM)
    ellipse(d, 25, 6, 1, 1, CREAM)
    return add_outline(img, NAVY, 1)


def draw_skeleton(i: int, bone=CREAM, outline=ELECTRIC) -> Image.Image:
    img = new_canvas(64, 64)
    d = ImageDraw.Draw(img)
    jx = math.sin(i * 3.1) * 3
    jy = math.cos(i * 2.7) * 2
    # skull
    ellipse(d, 32 + jx, 18 + jy, 9, 8, bone)
    ellipse(d, 28 + jx, 18 + jy, 2, 3, NAVY)
    ellipse(d, 36 + jx, 18 + jy, 2, 3, NAVY)
    d.line((29 + jx, 22 + jy, 35 + jx, 22 + jy), fill=NAVY, width=1)
    # ribs
    ellipse(d, 32 + jx, 36 + jy, 8, 10, bone)
    for k in range(3):
        y = 32 + k * 4 + jy
        d.line((26 + jx, y, 38 + jx, y), fill=NAVY, width=1)
    # limbs
    d.line((24 + jx, 36 + jy, 16 + jx, 48 + jy), fill=bone, width=3)
    d.line((40 + jx, 36 + jy, 48 + jx, 48 + jy), fill=bone, width=3)
    d.line((28 + jx, 46 + jy, 24 + jx, 58 + jy), fill=bone, width=3)
    d.line((36 + jx, 46 + jy, 40 + jx, 58 + jy), fill=bone, width=3)
    return add_outline(img, outline, 1)


def draw_lightning(i: int) -> Image.Image:
    img = new_canvas(64, 64)
    d = ImageDraw.Draw(img)
    rng = random.Random(40 + i * 17)
    for _ in range(4):
        x = 20 + rng.random() * 24
        y = 6
        points = [(x, y)]
        while y < 58:
            x += rng.uniform(-8, 8)
            y += rng.uniform(6, 12)
            points.append((x, y))
        d.line(points, fill=ELECTRIC, width=2)
        d.line(points, fill=TEAL, width=1)
        # forks
        if len(points) > 3:
            px, py = points[2]
            d.line([(px, py), (px + rng.uniform(-12, 12), py + 8)], fill=SILVER, width=1)
    return img


def gen_farmer() -> None:
    specs = {
        "idle": 4,
        "run": 6,
        "limp": 6,
        "windup": 4,
        "swing": 4,
        "stagger": 3,
        "twitch": 4,
    }
    for name, n in specs.items():
        panic = name in ("limp", "twitch", "stagger")
        for i in range(n):
            save(draw_farmer_body(name, i, n, panic=panic), f"art/characters/farmer/{name}_{i}.png")
    save(draw_hat(False), "art/characters/farmer/hat.png")
    save(draw_hat(True), "art/characters/farmer/hat_crooked.png")
    save(draw_pickaxe(), "art/characters/farmer/pickaxe.png")
    save(draw_panic_eyes(), "art/characters/farmer/panic_eyes.png")
    for i in range(4):
        save(draw_skeleton(i), f"art/characters/farmer/skeleton_{i}.png")
        save(draw_skeleton(i, bone=GREEN, outline=TEAL), f"art/characters/farmer/skeleton_green_{i}.png")
        save(draw_lightning(i), f"art/characters/farmer/lightning_{i}.png")


# ---------------------------------------------------------------------------
# Zapper + bolt
# ---------------------------------------------------------------------------

def gen_zapper() -> None:
    img = new_canvas(32, 20)
    d = ImageDraw.Draw(img)
    d.rectangle((6, 8, 18, 14), fill=NAVY)
    d.rectangle((16, 9, 28, 13), fill=TEAL)
    d.rectangle((10, 13, 14, 18), fill=MUSTARD)
    d.ellipse((24, 7, 30, 15), fill=ELECTRIC)
    save(add_outline(img, NAVY, 1), "art/weapons/zapper/zapper.png")

    for i in range(3):
        b = new_canvas(20, 10)
        bd = ImageDraw.Draw(b)
        col = TEAL if i != 1 else ELECTRIC
        bd.ellipse((2, 2, 18, 8), fill=col)
        bd.ellipse((10, 3, 18, 7), fill=SILVER)
        save(add_outline(b, CREAM, 1), f"art/weapons/zapper/bolt_{i}.png")

    flash = new_canvas(16, 16)
    fd = ImageDraw.Draw(flash)
    fd.polygon([(8, 0), (10, 6), (16, 8), (10, 10), (8, 16), (6, 10), (0, 8), (6, 6)], fill=ELECTRIC)
    save(flash, "art/weapons/zapper/muzzle.png")


# ---------------------------------------------------------------------------
# World
# ---------------------------------------------------------------------------

def gen_world() -> None:
    rng = random.Random(9)
    grass = new_canvas(128, 128)
    gd = ImageDraw.Draw(grass)
    gd.rectangle((0, 0, 128, 128), fill=(70, 168, 150, 255))
    for _ in range(400):
        x, y = rng.randrange(128), rng.randrange(128)
        col = TEAL if rng.random() > 0.4 else (90, 186, 168, 255)
        gd.point((x, y), fill=col)
        if rng.random() > 0.7:
            gd.line((x, y, x, y - 2), fill=MUSTARD if rng.random() > 0.85 else col)
    # subtle blotches
    for _ in range(18):
        x, y = rng.randrange(128), rng.randrange(128)
        ellipse(gd, x, y, rng.randint(4, 12), rng.randint(3, 8), (81, 191, 180, 40))
    save(grass, "art/world/grass.png")

    dirt = new_canvas(64, 64)
    dd = ImageDraw.Draw(dirt)
    dd.rectangle((0, 0, 64, 64), fill=(196, 168, 120, 255))
    for _ in range(120):
        x, y = rng.randrange(64), rng.randrange(64)
        dd.point((x, y), fill=MUSTARD if rng.random() > 0.5 else (160, 130, 90, 255))
    save(dirt, "art/world/dirt.png")

    hay = new_canvas(48, 32)
    hd = ImageDraw.Draw(hay)
    ellipse(hd, 24, 20, 20, 10, MUSTARD)
    ellipse(hd, 24, 14, 18, 9, (243, 210, 120, 255))
    hd.rectangle((8, 16, 40, 20), fill=CORAL)
    hd.rectangle((10, 10, 38, 13), fill=NAVY)
    save(add_outline(hay, NAVY, 2), "art/world/hay_bale.png")

    fence = new_canvas(48, 32)
    fd = ImageDraw.Draw(fence)
    fd.rectangle((8, 6, 12, 30), fill=CREAM)
    fd.rectangle((36, 6, 40, 30), fill=CREAM)
    fd.rectangle((6, 10, 42, 14), fill=SILVER)
    fd.rectangle((6, 18, 42, 22), fill=SILVER)
    save(add_outline(fence, NAVY, 2), "art/world/fence.png")

    post = new_canvas(12, 28)
    pd = ImageDraw.Draw(post)
    pd.rectangle((4, 2, 8, 26), fill=CREAM)
    save(add_outline(post, NAVY, 1), "art/world/post.png")

    # large farm backdrop (unique, not tiled seams in the middle)
    W, H = 2048, 2048
    farm = Image.new("RGBA", (W, H), (70, 168, 150, 255))
    arr = np.array(farm)
    yy, xx = np.mgrid[0:H, 0:W]
    noise = (
        np.sin(xx * 0.031 + 1.7) * np.cos(yy * 0.027)
        + np.sin(xx * 0.09) * 0.35
        + np.cos(yy * 0.08 + xx * 0.02) * 0.4
    )
    grass_a = np.array(TEAL[:3], dtype=np.float32)
    grass_b = np.array((70, 168, 150), dtype=np.float32)
    grass_c = np.array((95, 186, 170), dtype=np.float32)
    n01 = (noise - noise.min()) / (noise.max() - noise.min())
    mix = grass_b * (1 - n01[..., None]) + grass_a * n01[..., None]
    mix += (n01[..., None] > 0.72) * (grass_c - mix) * 0.35
    arr[..., :3] = np.clip(mix, 0, 255).astype(np.uint8)
    arr[..., 3] = 255
    farm = Image.fromarray(arr, "RGBA")
    fd = ImageDraw.Draw(farm)

    def path_band(p0, p1, width):
        # draw a dirt quad-ish by many circles
        steps = int(math.hypot(p1[0] - p0[0], p1[1] - p0[1]) / 8)
        for s in range(steps + 1):
            t = s / max(steps, 1)
            x = lerp(p0[0], p1[0], t)
            y = lerp(p0[1], p1[1], t)
            w = width + math.sin(t * 9) * 6
            ellipse(fd, x, y, w, w * 0.55, (196, 168, 120, 255))
            if s % 3 == 0:
                ellipse(fd, x + 4, y - 2, 3, 2, (160, 130, 90, 180))

    path_band((0, 900), (2048, 1180), 54)
    path_band((700, 0), (1100, 2048), 42)
    path_band((200, 1600), (1800, 1500), 36)
    path_band((1400, 400), (1900, 900), 28)
    save(farm, "art/world/farm_ground.png")


# ---------------------------------------------------------------------------
# VFX
# ---------------------------------------------------------------------------

def gen_vfx() -> None:
    spark = new_canvas(8, 8)
    sd = ImageDraw.Draw(spark)
    sd.polygon([(4, 0), (5, 3), (8, 4), (5, 5), (4, 8), (3, 5), (0, 4), (3, 3)], fill=ELECTRIC)
    save(spark, "art/vfx/spark.png")

    smoke = new_canvas(16, 16)
    md = ImageDraw.Draw(smoke)
    ellipse(md, 8, 8, 6, 5, (136, 121, 196, 140))
    ellipse(md, 6, 7, 4, 3, (37, 53, 76, 90))
    save(smoke, "art/vfx/smoke.png")

    burst = new_canvas(16, 16)
    bd = ImageDraw.Draw(burst)
    bd.polygon([(8, 0), (10, 6), (16, 8), (10, 10), (8, 16), (6, 10), (0, 8), (6, 6)], fill=TEAL)
    ellipse(bd, 8, 8, 3, 3, ELECTRIC)
    save(burst, "art/vfx/burst.png")

    gburst = new_canvas(16, 16)
    gbd = ImageDraw.Draw(gburst)
    gbd.polygon([(8, 0), (10, 6), (16, 8), (10, 10), (8, 16), (6, 10), (0, 8), (6, 6)], fill=GREEN)
    ellipse(gbd, 8, 8, 3, 3, CREAM)
    save(gburst, "art/vfx/green_burst.png")

    leak = new_canvas(10, 10)
    ld = ImageDraw.Draw(leak)
    ellipse(ld, 5, 5, 4, 3, (175, 206, 219, 140))
    save(leak, "art/vfx/air_puff.png")

    scorch = new_canvas(32, 20)
    scd = ImageDraw.Draw(scorch)
    ellipse(scd, 16, 10, 14, 7, (37, 53, 76, 180))
    ellipse(scd, 16, 10, 8, 4, (80, 50, 70, 160))
    ellipse(scd, 12, 9, 3, 2, (81, 191, 180, 80))
    save(scorch, "art/vfx/scorch.png")

    shadow = new_canvas(32, 12)
    shd = ImageDraw.Draw(shadow)
    ellipse(shd, 16, 6, 14, 5, (37, 53, 76, 90))
    save(shadow, "art/vfx/shadow.png")

    # damage number atlas not needed; HUD uses labels
    pop = new_canvas(48, 24)
    pd = ImageDraw.Draw(pop)
    ellipse(pd, 24, 12, 22, 10, MUSTARD)
    save(add_outline(pop, NAVY, 2), "art/vfx/pop_bubble.png")


# ---------------------------------------------------------------------------
# UI bits
# ---------------------------------------------------------------------------

def gen_ui() -> None:
    heart = new_canvas(16, 16)
    d = ImageDraw.Draw(heart)
    d.polygon([(8, 14), (2, 8), (2, 5), (5, 3), (8, 6), (11, 3), (14, 5), (14, 8)], fill=CORAL)
    save(add_outline(heart, NAVY, 1), "art/ui/heart.png")

    panel = new_canvas(32, 32)
    d = ImageDraw.Draw(panel)
    d.rounded_rectangle((1, 1, 30, 30), radius=4, fill=NAVY, outline=SILVER, width=2)
    save(panel, "art/ui/panel.png")


# ---------------------------------------------------------------------------
# Audio
# ---------------------------------------------------------------------------

def write_wav(rel: str, samples: np.ndarray, rate: int = 44100) -> None:
    samples = np.clip(samples, -1.0, 1.0)
    pcm = (samples * 32767).astype(np.int16)
    path = ensure(ROOT / rel)
    with wave.open(str(path), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())


def env(n, a=0.01, d=0.08, s=0.4, r=0.2):
    e = np.zeros(n)
    na, nd, nr = int(n * a), int(n * d), int(n * r)
    ns = max(n - na - nd - nr, 1)
    if na:
        e[:na] = np.linspace(0, 1, na)
    e[na : na + nd] = np.linspace(1, s, max(nd, 1))
    e[na + nd : na + nd + ns] = s
    if nr:
        e[-nr:] = np.linspace(e[-nr] if nr else s, 0, nr)
    return e


def tone(freq, dur, rate=44100, kind="sine"):
    n = int(dur * rate)
    t = np.arange(n) / rate
    if kind == "sine":
        return np.sin(2 * np.pi * freq * t)
    if kind == "square":
        return np.sign(np.sin(2 * np.pi * freq * t))
    if kind == "saw":
        return 2 * ((t * freq) % 1) - 1
    if kind == "tri":
        return 2 * np.abs(2 * ((t * freq) % 1) - 1) - 1
    return np.sin(2 * np.pi * freq * t)


def noise(n):
    return np.random.default_rng(3).uniform(-1, 1, n)


def sweep(f0, f1, dur, rate=44100, kind="sine"):
    n = int(dur * rate)
    t = np.arange(n) / rate
    freq = np.linspace(f0, f1, n)
    phase = 2 * np.pi * np.cumsum(freq) / rate
    if kind == "square":
        return np.sign(np.sin(phase))
    return np.sin(phase)


def mix_to(n, *parts):
    out = np.zeros(n)
    for p in parts:
        out[: min(n, len(p))] += p[: min(n, len(p))]
    return out


def gen_audio() -> None:
    rng = np.random.default_rng(11)
    rate = 44100

    # zap shot: chirp + sparkle
    zap = sweep(2200, 420, 0.09, kind="sine") * env(int(0.09 * rate), 0.02, 0.2, 0.3, 0.5)
    sparkle = sweep(3400, 900, 0.07, kind="square") * 0.15 * env(int(0.07 * rate), 0.01, 0.3, 0.2, 0.4)
    nlen = max(len(zap), len(sparkle))
    z = np.zeros(nlen)
    z[: len(zap)] += zap * 0.7
    z[: len(sparkle)] += sparkle
    z += rng.uniform(-1, 1, nlen) * 0.05 * env(nlen, 0.01, 0.2, 0.2, 0.6)
    write_wav("audio/sfx/zap_shot.wav", z)

    # hit
    hit_a = tone(180, 0.07, kind="sine") * env(int(0.07 * rate), 0.01, 0.2, 0.2, 0.6) * 0.5
    hit_b = tone(90, 0.08, kind="tri") * env(int(0.08 * rate), 0.01, 0.3, 0.2, 0.5) * 0.4
    hn = noise(int(0.05 * rate)) * env(int(0.05 * rate), 0.01, 0.3, 0.1, 0.5) * 0.35
    write_wav("audio/sfx/hit.wav", mix_to(int(0.09 * rate), hit_a, hit_b, hn))

    # hat pop / boing
    pop = mix_to(
        int(0.16 * rate),
        sweep(520, 180, 0.16, kind="sine") * env(int(0.16 * rate), 0.01, 0.15, 0.4, 0.4),
        tone(740, 0.12, kind="tri") * env(int(0.12 * rate), 0.02, 0.2, 0.3, 0.5) * 0.3,
    )
    write_wav("audio/sfx/hat_pop.wav", pop * 0.8)

    # electric burst
    dur = 0.38
    n = int(dur * rate)
    burst = rng.uniform(-1, 1, n) * env(n, 0.01, 0.1, 0.5, 0.4)
    # crackle AM
    am = (np.sin(2 * np.pi * 48 * np.arange(n) / rate) * 0.5 + 0.5) ** 3
    burst *= 0.4 + am * 0.7
    burst += sweep(1600, 200, dur, kind="square") * 0.12 * env(n, 0.02, 0.2, 0.3, 0.5)
    sw = sweep(2800, 400, 0.2, kind="sine") * 0.2
    burst[: min(n, len(sw))] += sw[: min(n, len(sw))]
    write_wav("audio/sfx/electric_burst.wav", burst * 0.7)

    # farmer yelp
    yelp = sweep(340, 160, 0.18, kind="saw") * env(int(0.18 * rate), 0.05, 0.2, 0.4, 0.4)
    yt = tone(220, 0.18, kind="sine") * 0.2
    yelp[: min(len(yelp), len(yt))] += yt[: min(len(yelp), len(yt))]
    write_wav("audio/sfx/farmer_yelp.wav", yelp * 0.45)

    # farmer grunt
    grunt = sweep(140, 90, 0.16, kind="saw") * env(int(0.16 * rate), 0.08, 0.2, 0.5, 0.3)
    grunt += rng.uniform(-1, 1, len(grunt)) * 0.08
    write_wav("audio/sfx/farmer_grunt.wav", grunt * 0.5)

    # pickaxe swing whoosh
    who = rng.uniform(-1, 1, int(0.16 * rate))
    # crude highpass by differentiating
    who = np.diff(who, prepend=0)
    who *= env(len(who), 0.15, 0.2, 0.5, 0.3)
    whs = sweep(900, 220, 0.14, kind="tri") * 0.15
    who[: min(len(who), len(whs))] += whs[: min(len(who), len(whs))]
    write_wav("audio/sfx/pickaxe_swing.wav", who * 0.55)

    # player hurt
    hurt = sweep(300, 90, 0.14, kind="square") * env(int(0.14 * rate), 0.02, 0.2, 0.3, 0.5) * 0.3
    ht = tone(160, 0.14, kind="sine") * 0.2
    hurt[: min(len(hurt), len(ht))] += ht[: min(len(hurt), len(ht))]
    write_wav("audio/sfx/player_hurt.wav", hurt)

    # ui
    click = tone(880, 0.05, kind="sine") * env(int(0.05 * rate), 0.01, 0.2, 0.2, 0.6)
    ck = tone(1320, 0.04, kind="sine") * 0.3
    click[: min(len(click), len(ck))] += ck[: min(len(click), len(ck))]
    write_wav("audio/sfx/ui_click.wav", click * 0.4)

    # kill ping
    ping = tone(660, 0.12, kind="sine") * env(int(0.12 * rate), 0.01, 0.15, 0.4, 0.5)
    pg = tone(990, 0.1, kind="sine") * 0.4 * env(int(0.1 * rate), 0.01, 0.2, 0.3, 0.5)
    ping[: min(len(ping), len(pg))] += pg[: min(len(ping), len(pg))]
    write_wav("audio/sfx/kill_pop.wav", ping * 0.45)

    # tiny title blip loop (optional one-shot sting)
    sting = np.zeros(int(0.6 * rate))
    notes = [392, 494, 587, 784]
    pos = 0
    for f in notes:
        nte = tone(f, 0.12, kind="tri") * env(int(0.12 * rate), 0.02, 0.2, 0.4, 0.4) * 0.25
        sting[pos : pos + len(nte)] += nte
        pos += int(0.12 * rate)
    write_wav("audio/sfx/title_sting.wav", sting)

    # glass crack: high ticks + brittle noise
    n = int(0.12 * rate)
    crack = rng.uniform(-1, 1, n) * env(n, 0.01, 0.15, 0.15, 0.6) * 0.35
    tck = sweep(4200, 1800, 0.08, kind="square") * env(int(0.08 * rate), 0.01, 0.2, 0.2, 0.5) * 0.22
    tck2 = sweep(5200, 2400, 0.05, kind="sine") * env(int(0.05 * rate), 0.01, 0.3, 0.1, 0.5) * 0.18
    write_wav("audio/sfx/glass_crack.wav", mix_to(n, crack, tck, tck2))

    # disintegrate crumble: cool shimmer
    dn = int(0.32 * rate)
    diss = sweep(1400, 280, 0.32, kind="sine") * env(dn, 0.02, 0.15, 0.4, 0.4) * 0.25
    diss = mix_to(dn, diss, rng.uniform(-1, 1, dn) * env(dn, 0.05, 0.2, 0.4, 0.4) * 0.2)
    write_wav("audio/sfx/disintegrate.wav", diss)

    # very quiet pad loop for "music" bus test
    dur = 4.0
    n = int(dur * rate)
    t = np.arange(n) / rate
    pad = 0.12 * np.sin(2 * np.pi * 110 * t)
    pad += 0.08 * np.sin(2 * np.pi * 164.8 * t)
    pad += 0.05 * np.sin(2 * np.pi * 196 * t)
    pad *= 0.5 + 0.5 * np.sin(2 * np.pi * 0.25 * t)
    # fade loop
    fade = int(0.15 * rate)
    pad[:fade] *= np.linspace(0, 1, fade)
    pad[-fade:] *= np.linspace(1, 0, fade)
    write_wav("audio/music/farm_hum.wav", pad * 0.4)


def write_readmes() -> None:
    (ROOT / "art/characters/pebble9/README.md").write_text(
        """# Pebble-9 sprite drop-in

Replace these placeholder PNGs with final art. Keep filenames, sizes, and origins.

- Frame size: **64×64** PNG, transparent background, deep-navy outline (`#25354C`)
- Pivot: visual feet / shadow near `(32, 58)`; big head centered near `(32, 28)`
- Recommended filter: Nearest

## Animations (used by `AnimatedSprite2D`)

| Name | Files | Frames | Notes |
|------|-------|--------|-------|
| idle | `idle_0.png` … `idle_3.png` | 4 | Gentle hover bob |
| walk | `walk_0.png` … `walk_5.png` | 6 | Top-down 3/4, readable silhouette |
| hurt | `hurt_0.png` `hurt_1.png` | 2 | i-frame flash pose |

`portrait.png` is a 128×128 title-screen still (optional).

Body frames are **faceless** (head + suit only). Overlay sprites:

| File | Role |
|------|------|
| `face_cute.png` | Default mood |
| `face_mischief.png` | Combo ~10 |
| `face_smug.png` | Combo ~25 |
| `face_evil.png` | Combo ~50+ |
| `helmet_crack_5.png` | Pristine glass bubble |
| `helmet_crack_4.png` | Chip |
| `helmet_crack_3.png` | Crack line |
| `helmet_crack_2.png` | Spiderweb |
| `helmet_crack_1.png` | Shattered, missing shard |
| `aura.png` | Faint evil-combo aura |

The Zapper is a **separate** sprite parented to the hand (`art/weapons/zapper/zapper.png`) and rotates toward the current target. Do not bake the gun into walk cycles if you can avoid it.

Optional future rows (not required for this prototype): `win`, `death`.
""",
        encoding="utf-8",
    )
    (ROOT / "art/characters/farmer/README.md").write_text(
        """# Pickaxe farmer sprite drop-in

The farmer is composited from **body frames + hat + pickaxe** so the progressive damage system can knock the hat off and fling the pickaxe as physical props.

- Body frame size: **64×64** PNG
- Pivot: feet / shadow near `(32, 58)`
- Body sheets should **not** include the hat or pickaxe
- Outline: deep navy `#25354C`

## Body animations

| Name | Files | Frames | When |
|------|-------|--------|------|
| idle | `idle_0` … `idle_3` | 4 | Rare |
| run | `run_0` … `run_5` | 6 | Stage 1 chase, goofy wobble |
| limp | `limp_0` … `limp_5` | 6 | Stage 2 panicked limp |
| windup | `windup_0` … `windup_3` | 4 | Melee tell |
| swing | `swing_0` … `swing_3` | 4 | Pickaxe attack |
| stagger | `stagger_0` … `stagger_2` | 3 | On hit |
| twitch | `twitch_0` … `twitch_3` | 4 | Stage 3 skeleton-flash |

## Props / overlays

| File | Role |
|------|------|
| `hat.png` | Default hat (child sprite, pops off at Stage 2) |
| `hat_crooked.png` | Brief pre-pop tilt |
| `pickaxe.png` | Held tool; clatters away on kill |
| `panic_eyes.png` | Stage 2 overlay |
| `skeleton_0` … `skeleton_3` | Zapper comic skeleton flash (cream / electric) |
| `skeleton_green_0` … `skeleton_green_3` | Disintegrator x-ray skeleton (cool lime-teal) |
| `lightning_0` … `lightning_3` | Electricity crawl overlay |

When swapping in real sheets, keep these node names on `farmer.tscn`: `Body`, `Hat`, `Pickaxe`, `Lightning`, `Skeleton`.
""",
        encoding="utf-8",
    )
    (ROOT / "art/weapons/zapper/README.md").write_text(
        """# Zapper sprite drop-in

| File | Size | Notes |
|------|------|-------|
| `zapper.png` | 32×20 | Held pistol. Origin at grip; barrel points +X |
| `bolt_0` … `bolt_2` | 20×10 | Projectile frames, teal / electric-blue |
| `muzzle.png` | 16×16 | Muzzle flash |

Chain lightning is a `Line2D` effect, not a sprite sheet.
""",
        encoding="utf-8",
    )
    (ROOT / "art/world/README.md").write_text(
        """# Farm world drop-in

| File | Use |
|------|-----|
| `farm_ground.png` | 2048×2048 painted farm (grass + dirt paths) |
| `grass.png` | 128×128 tile if you switch to a repeating layer |
| `dirt.png` | 64×64 path tile |
| `hay_bale.png` | Non-blocking decor |
| `fence.png` | Non-blocking decor |
| `post.png` | Fence post |

Decor is placed by `arena.gd` and has **no collision**. Keep lots of open space.
""",
        encoding="utf-8",
    )
    (ROOT / "art/vfx/README.md").write_text(
        """# VFX textures

Pooled CPU particle textures + scorch mark.

| File | Use |
|------|-----|
| `spark.png` | Stage 1 hit sparks, zap impact |
| `smoke.png` | Stage 2 puffs |
| `burst.png` | Stage 3 electric burst |
| `scorch.png` | Ground mark that fades |
| `shadow.png` | Blob under characters |
| `pop_bubble.png` | Kill pop backing |

Keep textures small; the pool reuses emitters so 50+ farmers stay readable.
""",
        encoding="utf-8",
    )


def main() -> None:
    random.seed(9)
    gen_pebble()
    gen_farmer()
    gen_zapper()
    gen_world()
    gen_vfx()
    gen_ui()
    gen_audio()
    write_readmes()
    print("assets generated")


if __name__ == "__main__":
    main()
