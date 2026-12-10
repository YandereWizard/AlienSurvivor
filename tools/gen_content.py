#!/usr/bin/env python3
"""Farm props, corn, tractor, armed/police/cow art, layered SFX and music."""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_assets import (  # noqa: E402
    CREAM,
    CORAL,
    ELECTRIC,
    GREEN,
    MUSTARD,
    NAVY,
    PURPLE,
    SILVER,
    TEAL,
    WHITE,
    add_outline,
    ellipse,
    env,
    mix_to,
    new_canvas,
    noise,
    save,
    sweep,
    tone,
    write_wav,
)

ROOT = Path(__file__).resolve().parents[1]
WARM_ORANGE = (243, 140, 70, 255)
WARM_YELLOW = (243, 199, 94, 255)
BARN_RED = (196, 72, 64, 255)
POLICE_BLUE = (50, 78, 140, 255)
CORN_GREEN = (86, 150, 62, 255)
CORN_LEAF = (120, 176, 70, 255)


def lowpass(x: np.ndarray, k: int = 18) -> np.ndarray:
    k = max(3, min(k, max(3, len(x) // 8)))
    ker = np.ones(k, dtype=np.float64) / k
    return np.convolve(x, ker, mode="same")


def soft(x: np.ndarray, k: int = 14) -> np.ndarray:
    return np.clip(lowpass(x, k), -1.0, 1.0)


# ---------------------------------------------------------------------------
# World props
# ---------------------------------------------------------------------------

def gen_buildings() -> None:
    # Farmhouse
    img = new_canvas(96, 80)
    d = ImageDraw.Draw(img)
    d.rectangle((18, 34, 78, 72), fill=CREAM)
    d.polygon([(12, 36), (48, 10), (84, 36)], fill=CORAL)
    d.rectangle((40, 48, 56, 72), fill=NAVY)
    d.rectangle((24, 42, 36, 54), fill=ELECTRIC)
    d.rectangle((60, 42, 72, 54), fill=ELECTRIC)
    d.rectangle((44, 8, 52, 22), fill=(90, 90, 100, 255))
    save(add_outline(img, NAVY, 2), "art/world/farmhouse.png")

    # Red barn
    img = new_canvas(110, 90)
    d = ImageDraw.Draw(img)
    d.rectangle((12, 28, 98, 84), fill=BARN_RED)
    d.polygon([(8, 32), (55, 6), (102, 32)], fill=(160, 50, 46, 255))
    d.rectangle((40, 50, 70, 84), fill=NAVY)
    d.polygon([(40, 50), (55, 38), (70, 50)], fill=MUSTARD)
    d.rectangle((20, 40, 32, 52), fill=MUSTARD)
    d.rectangle((78, 40, 90, 52), fill=MUSTARD)
    save(add_outline(img, NAVY, 2), "art/world/barn.png")

    # Silo
    img = new_canvas(48, 96)
    d = ImageDraw.Draw(img)
    d.rectangle((10, 22, 38, 90), fill=SILVER)
    ellipse(d, 24, 22, 14, 10, CREAM)
    d.rectangle((20, 8, 28, 22), fill=BARN_RED)
    d.rectangle((18, 50, 30, 62), fill=NAVY)
    save(add_outline(img, NAVY, 2), "art/world/silo.png")

    # Tractor prop (parked)
    img = new_canvas(72, 48)
    d = ImageDraw.Draw(img)
    d.rectangle((18, 14, 58, 32), fill=BARN_RED)
    d.rectangle((44, 6, 62, 22), fill=MUSTARD)
    ellipse(d, 24, 36, 10, 10, NAVY)
    ellipse(d, 54, 38, 8, 8, NAVY)
    ellipse(d, 24, 36, 4, 4, SILVER)
    save(add_outline(img, NAVY, 2), "art/world/tractor_prop.png")

    # Trough
    img = new_canvas(48, 24)
    d = ImageDraw.Draw(img)
    d.rectangle((4, 8, 44, 20), fill=SILVER)
    d.rectangle((8, 10, 40, 16), fill=ELECTRIC)
    save(add_outline(img, NAVY, 1), "art/world/trough.png")

    # Scarecrow
    img = new_canvas(40, 64)
    d = ImageDraw.Draw(img)
    d.rectangle((18, 20, 22, 56), fill=CREAM)
    d.rectangle((8, 26, 32, 32), fill=MUSTARD)
    ellipse(d, 20, 16, 8, 8, CORAL)
    d.polygon([(12, 8), (28, 8), (20, 2)], fill=BARN_RED)
    save(add_outline(img, NAVY, 1), "art/world/scarecrow.png")

    # Tree
    img = new_canvas(48, 64)
    d = ImageDraw.Draw(img)
    d.rectangle((20, 36, 28, 60), fill=(120, 86, 50, 255))
    ellipse(d, 24, 24, 16, 16, CORN_GREEN)
    ellipse(d, 16, 28, 10, 10, CORN_LEAF)
    ellipse(d, 32, 28, 10, 10, (70, 140, 60, 255))
    save(add_outline(img, NAVY, 1), "art/world/tree.png")

    # Bush
    img = new_canvas(36, 24)
    d = ImageDraw.Draw(img)
    ellipse(d, 18, 14, 14, 8, CORN_GREEN)
    ellipse(d, 10, 16, 8, 6, CORN_LEAF)
    ellipse(d, 26, 16, 8, 6, (70, 140, 60, 255))
    save(add_outline(img, NAVY, 1), "art/world/bush.png")

    # Police car placeholder
    img = new_canvas(80, 40)
    d = ImageDraw.Draw(img)
    d.rectangle((8, 14, 72, 30), fill=POLICE_BLUE)
    d.rectangle((24, 6, 56, 16), fill=SILVER)
    d.rectangle((34, 2, 46, 8), fill=CORAL)
    ellipse(d, 22, 30, 8, 8, NAVY)
    ellipse(d, 58, 30, 8, 8, NAVY)
    d.rectangle((8, 18, 18, 24), fill=CREAM)
    d.rectangle((62, 18, 72, 24), fill=BARN_RED)
    save(add_outline(img, NAVY, 2), "art/world/police_car.png")

    # Charge lane arrow
    img = new_canvas(48, 24)
    d = ImageDraw.Draw(img)
    d.polygon([(2, 12), (30, 4), (30, 9), (46, 12), (30, 15), (30, 20)], fill=WARM_ORANGE)
    save(add_outline(img, NAVY, 1), "art/vfx/charge_arrow.png")

    # Kernel / husk
    k = new_canvas(8, 8)
    kd = ImageDraw.Draw(k)
    ellipse(kd, 4, 4, 3, 3, MUSTARD)
    save(k, "art/vfx/kernel.png")
    h = new_canvas(10, 8)
    hd = ImageDraw.Draw(h)
    hd.polygon([(1, 4), (5, 1), (9, 4), (5, 7)], fill=CORN_LEAF)
    save(h, "art/vfx/husk.png")

    pip = new_canvas(16, 16)
    pd = ImageDraw.Draw(pip)
    ellipse(pd, 8, 8, 6, 6, CORAL)
    ellipse(pd, 8, 8, 3, 3, CREAM)
    save(add_outline(pip, NAVY, 1), "art/vfx/health_pip.png")


def gen_corn() -> None:
    rng = random.Random(7)
    for i in range(3):
        img = new_canvas(28, 56)
        d = ImageDraw.Draw(img)
        sway = i - 1
        d.rectangle((12 + sway, 18, 16 + sway, 52), fill=(90, 140, 50, 255))
        for leaf in range(4):
            y = 16 + leaf * 8
            d.polygon(
                [(14 + sway, y), (4 + sway - rng.randint(0, 2), y + 6), (14 + sway, y + 4)],
                fill=CORN_LEAF if leaf % 2 == 0 else CORN_GREEN,
            )
            d.polygon(
                [(14 + sway, y + 2), (24 + sway + rng.randint(0, 2), y + 8), (14 + sway, y + 6)],
                fill=CORN_GREEN,
            )
        ellipse(d, 14 + sway, 12, 6, 8, MUSTARD)
        ellipse(d, 14 + sway, 12, 3, 5, (230, 180, 70, 255))
        save(add_outline(img, NAVY, 1), f"art/world/corn_stalk_{i}.png")


def gen_tractor_boss() -> None:
    img = new_canvas(128, 80)
    d = ImageDraw.Draw(img)
    d.rectangle((28, 22, 108, 52), fill=BARN_RED)
    d.rectangle((78, 8, 112, 34), fill=MUSTARD)
    d.rectangle((86, 12, 104, 24), fill=ELECTRIC)
    ellipse(d, 40, 58, 16, 16, NAVY)
    ellipse(d, 96, 60, 12, 12, NAVY)
    ellipse(d, 40, 58, 6, 6, SILVER)
    ellipse(d, 96, 60, 5, 5, SILVER)
    d.rectangle((20, 28, 30, 38), fill=(60, 60, 70, 255))  # exhaust
    d.rectangle((48, 16, 70, 24), fill=CREAM)  # driver cabin lip
    save(add_outline(img, NAVY, 2), "art/characters/tractor/body.png")

    dent = img.copy()
    dd = ImageDraw.Draw(dent)
    dd.arc((40, 26, 70, 50), 20, 200, fill=NAVY, width=2)
    dd.line((90, 18, 100, 30), fill=NAVY, width=2)
    save(dent, "art/characters/tractor/body_dent.png")

    hub = new_canvas(20, 20)
    hd = ImageDraw.Draw(hub)
    ellipse(hd, 10, 10, 8, 8, SILVER)
    ellipse(hd, 10, 10, 3, 3, NAVY)
    save(add_outline(hub, NAVY, 1), "art/characters/tractor/hubcap.png")

    ex = new_canvas(16, 20)
    ed = ImageDraw.Draw(ex)
    ed.rectangle((5, 2, 11, 18), fill=(70, 70, 80, 255))
    ellipse(ed, 8, 4, 4, 3, NAVY)
    save(add_outline(ex, NAVY, 1), "art/characters/tractor/exhaust.png")

    drv = new_canvas(24, 28)
    dd = ImageDraw.Draw(drv)
    ellipse(dd, 12, 8, 6, 6, CREAM)
    dd.polygon([(6, 4), (18, 4), (12, 0)], fill=BARN_RED)
    dd.rectangle((7, 14, 17, 26), fill=CORAL)
    save(add_outline(drv, NAVY, 1), "art/characters/tractor/driver.png")

    smoke = new_canvas(16, 16)
    sd = ImageDraw.Draw(smoke)
    ellipse(sd, 8, 8, 6, 5, (80, 80, 90, 160))
    save(smoke, "art/characters/tractor/rev_smoke.png")


def gen_guns_and_cops() -> None:
    b = new_canvas(36, 16)
    d = ImageDraw.Draw(b)
    d.rectangle((4, 6, 16, 12), fill=NAVY)
    d.polygon([(16, 4), (34, 7), (34, 11), (16, 12)], fill=(90, 70, 50, 255))
    save(add_outline(b, NAVY, 1), "art/characters/farmer/blunderbuss.png")

    r = new_canvas(40, 12)
    d = ImageDraw.Draw(r)
    d.rectangle((2, 4, 14, 10), fill=NAVY)
    d.rectangle((14, 5, 38, 8), fill=SILVER)
    save(add_outline(r, NAVY, 1), "art/characters/farmer/rifle.png")

    s = new_canvas(34, 14)
    d = ImageDraw.Draw(s)
    d.rectangle((2, 5, 14, 11), fill=NAVY)
    d.rectangle((14, 4, 32, 10), fill=(90, 70, 50, 255))
    save(add_outline(s, NAVY, 1), "art/characters/farmer/shotgun.png")

    flash = new_canvas(16, 16)
    fd = ImageDraw.Draw(flash)
    fd.polygon([(2, 8), (14, 2), (10, 8), (14, 14)], fill=WARM_YELLOW)
    save(flash, "art/vfx/muzzle_warm.png")

    pel = new_canvas(10, 8)
    pd = ImageDraw.Draw(pel)
    ellipse(pd, 5, 4, 4, 3, WARM_ORANGE)
    save(add_outline(pel, CREAM, 1), "art/weapons/enemy/pellet.png")

    tr = new_canvas(16, 6)
    td = ImageDraw.Draw(tr)
    td.ellipse((1, 1, 15, 5), fill=WARM_YELLOW)
    save(add_outline(tr, CREAM, 1), "art/weapons/enemy/tracer.png")

    hayp = new_canvas(20, 14)
    hd = ImageDraw.Draw(hayp)
    ellipse(hd, 10, 8, 8, 5, MUSTARD)
    save(add_outline(hayp, NAVY, 1), "art/weapons/enemy/hay_proj.png")

    sg = new_canvas(28, 16)
    sd = ImageDraw.Draw(sg)
    sd.rectangle((4, 6, 24, 12), fill=NAVY)
    sd.rectangle((18, 4, 26, 10), fill=SILVER)
    save(add_outline(sg, NAVY, 1), "art/characters/police/pistol.png")

    hat = new_canvas(28, 16)
    hd = ImageDraw.Draw(hat)
    hd.rectangle((4, 6, 24, 12), fill=POLICE_BLUE)
    hd.rectangle((8, 2, 20, 8), fill=POLICE_BLUE)
    hd.rectangle((12, 4, 16, 8), fill=MUSTARD)
    save(add_outline(hat, NAVY, 1), "art/characters/police/hat.png")

    sun = new_canvas(24, 10)
    sud = ImageDraw.Draw(sun)
    sud.rectangle((2, 3, 22, 8), fill=NAVY)
    ellipse(sud, 8, 5, 5, 4, (20, 20, 30, 255))
    ellipse(sud, 16, 5, 5, 4, (20, 20, 30, 255))
    save(add_outline(sun, SILVER, 1), "art/characters/police/sunglasses.png")

    badge = new_canvas(12, 12)
    bd = ImageDraw.Draw(badge)
    bd.polygon([(6, 1), (11, 5), (8, 11), (4, 11), (1, 5)], fill=MUSTARD)
    save(add_outline(badge, NAVY, 1), "art/characters/police/badge.png")


def gen_cow() -> None:
    for i in range(4):
        img = new_canvas(56, 40)
        d = ImageDraw.Draw(img)
        bob = int(math.sin(i * 1.2) * 1)
        ellipse(d, 28, 22 + bob, 18, 10, CREAM)
        ellipse(d, 44, 16 + bob, 8, 7, CREAM)
        ellipse(d, 18, 18 + bob, 5, 4, NAVY)
        ellipse(d, 30, 24 + bob, 4, 3, NAVY)
        d.rectangle((16, 28 + bob, 20, 38), fill=NAVY)
        d.rectangle((24, 28 + bob, 28, 38), fill=NAVY)
        d.rectangle((32, 28 + bob, 36, 38), fill=NAVY)
        d.rectangle((38, 28 + bob, 42, 38), fill=NAVY)
        ellipse(d, 48, 14 + bob, 2, 2, NAVY)
        save(add_outline(img, NAVY, 1), f"art/characters/cow/idle_{i}.png")
    look = new_canvas(56, 40)
    d = ImageDraw.Draw(look)
    ellipse(d, 28, 22, 18, 10, CREAM)
    ellipse(d, 12, 16, 8, 7, CREAM)
    ellipse(d, 8, 14, 2, 2, NAVY)
    d.rectangle((16, 28, 20, 38), fill=NAVY)
    d.rectangle((24, 28, 28, 38), fill=NAVY)
    d.rectangle((32, 28, 36, 38), fill=NAVY)
    d.rectangle((38, 28, 42, 38), fill=NAVY)
    save(add_outline(look, NAVY, 1), "art/characters/cow/look.png")
    poof = new_canvas(32, 32)
    pd = ImageDraw.Draw(poof)
    ellipse(pd, 16, 16, 12, 10, CREAM)
    ellipse(pd, 16, 16, 6, 5, SILVER)
    save(poof, "art/vfx/cow_poof.png")


def gen_farm_ground() -> None:
    rng = random.Random(11)
    W, H = 2048, 2048
    farm = Image.new("RGBA", (W, H), (70, 168, 150, 255))
    arr = np.array(farm)
    yy, xx = np.mgrid[0:H, 0:W]
    nse = np.sin(xx * 0.028 + 1.2) * np.cos(yy * 0.024) + np.sin(xx * 0.08) * 0.3
    n01 = (nse - nse.min()) / (nse.max() - nse.min() + 1e-6)
    grass_a = np.array((70, 168, 150), dtype=np.float32)
    grass_b = np.array((81, 191, 180), dtype=np.float32)
    mix = grass_a * (1 - n01[..., None]) + grass_b * n01[..., None]
    arr[..., :3] = np.clip(mix, 0, 255).astype(np.uint8)
    arr[..., 3] = 255
    farm = Image.fromarray(arr, "RGBA")
    fd = ImageDraw.Draw(farm)

    def dirt(p0, p1, width):
        steps = int(math.hypot(p1[0] - p0[0], p1[1] - p0[1]) / 7)
        for s in range(steps + 1):
            t = s / max(steps, 1)
            x = p0[0] + (p1[0] - p0[0]) * t
            y = p0[1] + (p1[1] - p0[1]) * t
            w = width + math.sin(t * 8) * 8
            ellipse(fd, x, y, w, w * 0.5, (196, 168, 120, 255))

    dirt((0, 1024), (2048, 1100), 58)
    dirt((980, 0), (1080, 2048), 48)
    dirt((200, 400), (900, 1024), 36)
    dirt((1100, 1100), (1800, 1600), 40)
    dirt((400, 1500), (1600, 1700), 34)
    # corn-tinted plots
    for rect in [(80, 220, 520, 820), (1280, 1280, 1900, 1860), (140, 1280, 620, 1780)]:
        fd.rectangle(rect, fill=(90, 160, 70, 90))
        for _ in range(80):
            x = rng.randint(rect[0], rect[2])
            y = rng.randint(rect[1], rect[3])
            fd.point((x, y), fill=MUSTARD)
    save(farm, "art/world/farm_ground.png")


# ---------------------------------------------------------------------------
# Audio
# ---------------------------------------------------------------------------

def click_body_tail(rate=44100) -> np.ndarray:
    rng = np.random.default_rng(21)
    n = int(0.22 * rate)
    click = sweep(1800, 900, 0.018, kind="sine") * env(int(0.018 * rate), 0.01, 0.4, 0.1, 0.5) * 0.35
    body_a = tone(110, 0.08, kind="sine") * env(int(0.08 * rate), 0.01, 0.2, 0.4, 0.5) * 0.55
    body_b = tone(55, 0.1, kind="sine") * env(int(0.1 * rate), 0.02, 0.3, 0.4, 0.4) * 0.35
    tail = rng.uniform(-1, 1, int(0.12 * rate)) * env(int(0.12 * rate), 0.01, 0.2, 0.2, 0.6) * 0.12
    tail = soft(tail, 10)
    return soft(mix_to(n, click, body_a, body_b, tail), 8)


def gen_audio_pack() -> None:
    rng = np.random.default_rng(19)
    rate = 44100

    write_wav("audio/sfx/hit.wav", click_body_tail())
    write_wav("audio/sfx/hit_thump.wav", soft(
        mix_to(
            int(0.18 * rate),
            tone(70, 0.12, kind="sine") * env(int(0.12 * rate), 0.01, 0.2, 0.4, 0.5) * 0.7,
            tone(42, 0.16, kind="sine") * env(int(0.16 * rate), 0.02, 0.3, 0.3, 0.5) * 0.5,
        ),
        12,
    ))

    # Zapper: zap / chain / shock
    zap = soft(mix_to(
        int(0.11 * rate),
        sweep(1600, 420, 0.09, kind="sine") * env(int(0.09 * rate), 0.02, 0.25, 0.25, 0.5) * 0.45,
        sweep(900, 280, 0.07, kind="tri") * env(int(0.07 * rate), 0.02, 0.3, 0.2, 0.5) * 0.2,
    ), 10)
    write_wav("audio/sfx/zap_shot.wav", zap)
    write_wav("audio/sfx/zap_chain.wav", soft(
        mix_to(int(0.1 * rate), sweep(1200, 500, 0.08, kind="sine") * env(int(0.08 * rate), 0.01, 0.3, 0.2, 0.5) * 0.3,
               rng.uniform(-1, 1, int(0.06 * rate)) * env(int(0.06 * rate), 0.01, 0.3, 0.15, 0.5) * 0.08),
        12,
    ))
    write_wav("audio/sfx/zap_shock.wav", soft(
        mix_to(int(0.28 * rate),
               sweep(700, 180, 0.22, kind="sine") * env(int(0.22 * rate), 0.04, 0.2, 0.4, 0.4) * 0.4,
               tone(90, 0.18, kind="sine") * 0.25),
        14,
    ))

    write_wav("audio/sfx/probe_shot.wav", soft(
        mix_to(int(0.09 * rate), sweep(520, 980, 0.07, kind="sine") * env(int(0.07 * rate), 0.02, 0.3, 0.2, 0.5) * 0.28,
               tone(240, 0.05, kind="tri") * 0.12),
        10,
    ))
    write_wav("audio/sfx/probe_impact.wav", soft(tone(180, 0.08, kind="sine") * env(int(0.08 * rate), 0.01, 0.3, 0.2, 0.5) * 0.35, 8))

    write_wav("audio/sfx/disintegrate.wav", soft(
        mix_to(int(0.36 * rate),
               sweep(900, 220, 0.3, kind="sine") * env(int(0.3 * rate), 0.04, 0.2, 0.4, 0.4) * 0.32,
               rng.uniform(-1, 1, int(0.2 * rate)) * env(int(0.2 * rate), 0.05, 0.2, 0.3, 0.5) * 0.08),
        16,
    ))
    write_wav("audio/sfx/disintegrate_charge.wav", soft(
        sweep(200, 640, 0.22, kind="sine") * env(int(0.22 * rate), 0.2, 0.2, 0.6, 0.2) * 0.28, 12
    ))
    write_wav("audio/sfx/disintegrate_crumble.wav", soft(
        mix_to(int(0.28 * rate),
               sweep(400, 90, 0.24, kind="tri") * env(int(0.24 * rate), 0.05, 0.2, 0.3, 0.5) * 0.3,
               rng.uniform(-1, 1, int(0.2 * rate)) * env(int(0.2 * rate), 0.04, 0.2, 0.2, 0.5) * 0.1),
        14,
    ))

    write_wav("audio/sfx/cryo_shot.wav", soft(sweep(1200, 700, 0.09, kind="sine") * env(int(0.09 * rate), 0.02, 0.25, 0.25, 0.5) * 0.32, 12))
    write_wav("audio/sfx/freeze.wav", soft(sweep(400, 1100, 0.16, kind="sine") * env(int(0.16 * rate), 0.08, 0.2, 0.4, 0.4) * 0.28, 14))
    write_wav("audio/sfx/ice_shatter.wav", soft(
        mix_to(int(0.2 * rate),
               sweep(1400, 500, 0.14, kind="sine") * env(int(0.14 * rate), 0.01, 0.2, 0.2, 0.5) * 0.28,
               rng.uniform(-1, 1, int(0.1 * rate)) * env(int(0.1 * rate), 0.01, 0.25, 0.15, 0.55) * 0.1),
        12,
    ))

    # Cartoony gun: pop + boing, no harsh highs
    pop = soft(mix_to(
        int(0.16 * rate),
        tone(180, 0.05, kind="sine") * env(int(0.05 * rate), 0.01, 0.3, 0.2, 0.5) * 0.4,
        sweep(420, 140, 0.12, kind="sine") * env(int(0.12 * rate), 0.02, 0.2, 0.3, 0.5) * 0.35,
        tone(90, 0.08, kind="sine") * 0.2,
    ), 10)
    write_wav("audio/sfx/gun_pop.wav", pop)
    write_wav("audio/sfx/gun_boing.wav", soft(sweep(280, 90, 0.14, kind="tri") * env(int(0.14 * rate), 0.02, 0.2, 0.3, 0.5) * 0.32, 10))

    write_wav("audio/sfx/police_whistle.wav", soft(
        mix_to(int(0.28 * rate),
               tone(880, 0.12, kind="sine") * env(int(0.12 * rate), 0.05, 0.2, 0.5, 0.3) * 0.18,
               tone(980, 0.12, kind="sine") * env(int(0.12 * rate), 0.05, 0.2, 0.5, 0.3) * 0.16),
        16,
    ))
    chatter = np.zeros(int(0.35 * rate))
    for i, f in enumerate([220, 260, 200, 240]):
        nte = tone(f, 0.06, kind="tri") * env(int(0.06 * rate), 0.05, 0.2, 0.4, 0.4) * 0.18
        chatter[int(i * 0.07 * rate) : int(i * 0.07 * rate) + len(nte)] += nte
    write_wav("audio/sfx/police_radio.wav", soft(chatter, 12))

    write_wav("audio/sfx/stun.wav", soft(
        mix_to(int(0.18 * rate),
               tone(520, 0.1, kind="sine") * env(int(0.1 * rate), 0.02, 0.3, 0.3, 0.4) * 0.22,
               tone(780, 0.08, kind="tri") * 0.12),
        12,
    ))

    moo = soft(mix_to(
        int(0.55 * rate),
        sweep(220, 140, 0.4, kind="sine") * env(int(0.4 * rate), 0.08, 0.15, 0.6, 0.3) * 0.4,
        tone(110, 0.45, kind="sine") * env(int(0.45 * rate), 0.1, 0.2, 0.5, 0.3) * 0.25,
    ), 16)
    write_wav("audio/sfx/cow_moo.wav", moo)
    write_wav("audio/sfx/cow_moo_sad.wav", soft(
        mix_to(int(0.5 * rate),
               sweep(180, 90, 0.4, kind="sine") * env(int(0.4 * rate), 0.1, 0.2, 0.5, 0.3) * 0.38,
               tone(80, 0.4, kind="sine") * 0.2),
        16,
    ))

    write_wav("audio/sfx/corn_rustle.wav", soft(rng.uniform(-1, 1, int(0.12 * rate)) * env(int(0.12 * rate), 0.05, 0.2, 0.3, 0.5) * 0.12, 20))

    # XP chime (base); pitch is scaled in-engine
    write_wav("audio/sfx/xp_pickup.wav", soft(
        mix_to(int(0.12 * rate),
               tone(660, 0.08, kind="sine") * env(int(0.08 * rate), 0.01, 0.2, 0.3, 0.5) * 0.28,
               tone(880, 0.07, kind="sine") * env(int(0.07 * rate), 0.01, 0.25, 0.25, 0.5) * 0.18),
        10,
    ))
    # Level-up fanfare
    fan = np.zeros(int(0.7 * rate))
    for i, f in enumerate([392, 494, 587, 784, 988]):
        nte = tone(f, 0.12, kind="tri") * env(int(0.12 * rate), 0.02, 0.2, 0.45, 0.4) * 0.22
        pos = int(i * 0.09 * rate)
        fan[pos : pos + len(nte)] += nte
    fan = mix_to(len(fan), fan, tone(196, 0.55, kind="sine") * env(int(0.55 * rate), 0.05, 0.2, 0.4, 0.4) * 0.12)
    write_wav("audio/sfx/level_up.wav", soft(fan, 12))

    write_wav("audio/sfx/ui_click.wav", soft(tone(720, 0.05, kind="sine") * env(int(0.05 * rate), 0.01, 0.25, 0.2, 0.55) * 0.28, 8))
    write_wav("audio/sfx/menu_open.wav", soft(
        mix_to(int(0.16 * rate), tone(392, 0.1, kind="sine") * env(int(0.1 * rate), 0.02, 0.2, 0.4, 0.4) * 0.2,
               tone(523, 0.12, kind="sine") * 0.16),
        10,
    ))

    write_wav("audio/sfx/tractor_rev.wav", soft(
        mix_to(int(0.55 * rate),
               sweep(70, 140, 0.5, kind="saw") * env(int(0.5 * rate), 0.15, 0.2, 0.6, 0.2) * 0.22,
               tone(55, 0.5, kind="sine") * 0.28,
               rng.uniform(-1, 1, int(0.5 * rate)) * env(int(0.5 * rate), 0.1, 0.2, 0.5, 0.3) * 0.06),
        18,
    ))
    write_wav("audio/sfx/tractor_charge.wav", soft(
        mix_to(int(0.7 * rate),
               tone(48, 0.65, kind="sine") * env(int(0.65 * rate), 0.05, 0.15, 0.7, 0.2) * 0.45,
               sweep(80, 40, 0.6, kind="saw") * env(int(0.6 * rate), 0.05, 0.2, 0.6, 0.2) * 0.12),
        20,
    ))
    # Defeat stinger
    sting = np.zeros(int(1.1 * rate))
    for i, f in enumerate([196, 247, 330, 392, 523]):
        nte = tone(f, 0.18, kind="tri") * env(int(0.18 * rate), 0.02, 0.2, 0.4, 0.45) * 0.22
        pos = int(0.08 * i * rate)
        sting[pos : pos + min(len(nte), len(sting) - pos)] += nte[: min(len(nte), len(sting) - pos)]
    boom = tone(48, 0.4, kind="sine") * env(int(0.4 * rate), 0.01, 0.2, 0.4, 0.4) * 0.4
    sting = mix_to(len(sting), sting, boom)
    write_wav("audio/sfx/boss_defeat.wav", soft(sting, 14))

    write_wav("audio/sfx/victory.wav", soft(
        mix_to(int(0.9 * rate),
               tone(523, 0.2, kind="tri") * env(int(0.2 * rate), 0.02, 0.2, 0.4, 0.4) * 0.22,
               tone(659, 0.24, kind="tri") * env(int(0.24 * rate), 0.02, 0.2, 0.4, 0.4) * 0.2,
               tone(784, 0.4, kind="sine") * env(int(0.4 * rate), 0.03, 0.2, 0.5, 0.3) * 0.24),
        12,
    ))

    write_wav("audio/sfx/beam.wav", soft(sweep(400, 900, 0.3, kind="sine") * env(int(0.3 * rate), 0.1, 0.2, 0.6, 0.2) * 0.18, 16))
    write_wav("audio/sfx/cooked.wav", soft(sweep(500, 120, 0.26, kind="sine") * env(int(0.26 * rate), 0.05, 0.2, 0.4, 0.4) * 0.28, 12))
    write_wav("audio/sfx/electric_burst.wav", soft(
        mix_to(int(0.22 * rate),
               sweep(900, 200, 0.18, kind="sine") * env(int(0.18 * rate), 0.02, 0.2, 0.3, 0.5) * 0.3,
               tone(70, 0.12, kind="sine") * 0.2),
        12,
    ))

    gen_music(rate)


def melody(notes, dur, rate, kind="sine", gap=0.04):
    out = np.zeros(int(dur * rate))
    pos = 0
    step = int((dur / max(len(notes), 1)) * rate)
    for f in notes:
        if f <= 0:
            pos += step
            continue
        n = int((step / rate - gap) * rate)
        n = max(n, 1)
        nte = tone(f, n / rate, kind=kind) * env(n, 0.02, 0.15, 0.45, 0.4) * 0.22
        out[pos : pos + len(nte)] += nte[: max(0, len(out) - pos)]
        pos += step
    return out


def gen_music(rate=44100) -> None:
    # Farm chase: banjo pentatonic + wobbling theremin, ~8s loop
    dur = 8.0
    n = int(dur * rate)
    t = np.arange(n) / rate
    bass = 0.16 * np.sin(2 * np.pi * 98 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.5 * t))
    ther = 0.12 * np.sin(2 * np.pi * (392 + 18 * np.sin(2 * np.pi * 5.0 * t)) * t)
    ther += 0.06 * np.sin(2 * np.pi * (494 + 12 * np.sin(2 * np.pi * 3.0 * t)) * t)
    banjo = melody([392, 440, 494, 392, 330, 392, 494, 587, 494, 440, 392, 330, 294, 330, 392, 0], dur, rate, "tri", 0.03)
    bed = soft(bass + ther + banjo * 0.7, 22)
    fade = int(0.2 * rate)
    bed[:fade] *= np.linspace(0, 1, fade)
    bed[-fade:] *= np.linspace(1, 0, fade)
    write_wav("audio/music/farm_chase.wav", bed * 0.55)
    write_wav("audio/music/farm_hum.wav", bed * 0.55)

    # Tenser police variant: minor, faster pulse
    bass2 = 0.18 * np.sin(2 * np.pi * 110 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 1.5 * t))
    ther2 = 0.11 * np.sin(2 * np.pi * (415 + 22 * np.sin(2 * np.pi * 6.0 * t)) * t)
    ban2 = melody([415, 349, 311, 415, 494, 415, 349, 277, 311, 349, 415, 0, 311, 349, 415, 494], dur, rate, "tri", 0.02)
    pulse = 0.05 * ((np.sin(2 * np.pi * 4.0 * t) > 0.4).astype(float)) * np.sin(2 * np.pi * 80 * t)
    pol = soft(bass2 + ther2 + ban2 * 0.65 + pulse, 20)
    pol[:fade] *= np.linspace(0, 1, fade)
    pol[-fade:] *= np.linspace(1, 0, fade)
    write_wav("audio/music/police_chase.wav", pol * 0.55)

    # Title: slower theremin fanfare
    dur_t = 6.0
    nt = int(dur_t * rate)
    tt = np.arange(nt) / rate
    pad = 0.14 * np.sin(2 * np.pi * 130.8 * tt) + 0.08 * np.sin(2 * np.pi * 196 * tt)
    ther_t = 0.14 * np.sin(2 * np.pi * (330 + 14 * np.sin(2 * np.pi * 3.0 * tt)) * tt)
    mel = melody([330, 392, 494, 392, 330, 262, 330, 392], dur_t, rate, "sine", 0.06)
    title = soft(pad + ther_t + mel * 0.8, 24)
    ft = int(0.25 * rate)
    title[:ft] *= np.linspace(0, 1, ft)
    title[-ft:] *= np.linspace(1, 0, ft)
    write_wav("audio/music/title_theme.wav", title * 0.5)
    write_wav("audio/sfx/title_sting.wav", title[: int(1.2 * rate)] * 0.6)


def write_credits() -> None:
    (ROOT / "audio/CREDITS.md").write_text(
        """# Audio credits

All SFX and music in this prototype were **synthesized in-repo** (procedural
waveforms, no sampled recordings or third-party packs). Original to PEBBLE-9
and released as **CC0 1.0 Universal**.

Generated by `tools/gen_assets.py` and `tools/gen_content.py`.

## SFX (SFX bus)

Layered hits use a short transient + body + tail, with in-engine pitch / volume
jitter and per-id voice caps so dense fights do not clip.

| File | Role |
|------|------|
| `sfx/hit.wav` | Layered farmer/enemy hit |
| `sfx/hit_thump.wav` | Low-end thump on hit-stop kills |
| `sfx/zap_shot.wav` / `zap_chain.wav` / `zap_shock.wav` | Zapper shot, hop, cooked shock |
| `sfx/probe_shot.wav` / `probe_impact.wav` | Probe pew + tick |
| `sfx/disintegrate_charge.wav` / `disintegrate.wav` / `disintegrate_crumble.wav` | Disintegrator |
| `sfx/cryo_shot.wav` / `freeze.wav` / `ice_shatter.wav` | Cryo |
| `sfx/gun_pop.wav` / `gun_boing.wav` | Cartoony enemy guns |
| `sfx/police_whistle.wav` / `police_radio.wav` | Police barks |
| `sfx/stun.wav` | Zapper stun stars |
| `sfx/cow_moo.wav` / `cow_moo_sad.wav` | Cows |
| `sfx/corn_rustle.wav` | Corn sway |
| `sfx/xp_pickup.wav` | Gem chime (pitch climbs with combo) |
| `sfx/level_up.wav` | Level-up fanfare |
| `sfx/ui_click.wav` / `menu_open.wav` | Menus |
| `sfx/tractor_rev.wav` / `tractor_charge.wav` / `boss_defeat.wav` | Ol' Betsy |
| `sfx/victory.wav` | Level clear |
| `sfx/beam.wav` | Cow abduct beam |
| plus existing glass / hat / jab / yelp / cooked / electric_burst |

## Music (Music bus)

1950s sci-fi theremin + banjo farm-chase loops. Music ducks slightly under
hit-stop, boss charge, and level-up.

| File | Role |
|------|------|
| `music/title_theme.wav` | Title |
| `music/farm_chase.wav` | Levels 1–2 (also copied as `farm_hum.wav`) |
| `music/police_chase.wav` | Level 3 police response |

Replace any file in place; `AudioMgr` loads by path. When real recordings land,
log the license and author here.
""",
        encoding="utf-8",
    )
    (ROOT / "art/world/README.md").write_text(
        """# Farm world drop-in

Placeholder tiles and props. Production packs should follow `art/SPRITES.md`.

| File | Use |
|------|-----|
| `farm_ground.png` | Painted grass + dirt paths |
| `grass.png` / `dirt.png` | Repeat tiles |
| `farmhouse.png` `barn.png` `silo.png` | Buildings (feet collision) |
| `tractor_prop.png` | Parked tractor |
| `hay_bale.png` `fence.png` `post.png` | Plowable / feet collision |
| `corn_stalk_0..2.png` | Tall corn rows (walk-through, y-sorted) |
| `tree.png` `bush.png` `trough.png` `scarecrow.png` | Decor |
| `police_car.png` | Level 3 edge placeholder |

Open combat lanes stay clear of solid props. Enemies spawn at map edges and barn doors.
""",
        encoding="utf-8",
    )
    (ROOT / "art/SPRITES.md").write_text(
        """# Production sprite pack paths

Drop zipped packs so files land on these paths (filenames matter). Placeholder
art already lives here; replacing a PNG in place is enough.

## Characters

- `art/characters/pebble9/` — see that folder's README
- `art/characters/farmer/` — pitchfork farmer body + `hat.png` + `pitchfork.png`
  plus `blunderbuss.png` / `rifle.png` / `shotgun.png` for armed variants
- `art/characters/police/` — `hat.png` `sunglasses.png` `badge.png` `pistol.png`
- `art/characters/cow/` — `idle_0..3.png` `look.png`
- `art/characters/tractor/` — `body.png` `body_dent.png` `hubcap.png` `exhaust.png` `driver.png`

## World

- `art/world/farm_ground.png`, `farmhouse.png`, `barn.png`, `silo.png`
- `art/world/corn_stalk_0.png` … `_2.png`
- `art/world/hay_bale.png` `fence.png` `tree.png` `bush.png` `trough.png` `scarecrow.png` `police_car.png`

## Weapons / VFX

- `art/weapons/enemy/pellet.png` `tracer.png` `hay_proj.png`
- `art/vfx/charge_arrow.png` `kernel.png` `husk.png` `health_pip.png` `cow_poof.png`
""",
        encoding="utf-8",
    )


def main() -> None:
    random.seed(9)
    gen_buildings()
    gen_corn()
    gen_tractor_boss()
    gen_guns_and_cops()
    gen_cow()
    gen_farm_ground()
    gen_audio_pack()
    write_credits()
    print("content generated")


if __name__ == "__main__":
    main()
