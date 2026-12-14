#!/usr/bin/env python3
"""Joanna's companion aliens — Pebble-quality multi-frame sprites.

Gumdrop/teardrop head with a slight point + bead, three almond eyes
(middle raised), mint skin with freckles, noodle arms, three-finger
mittens. Support / Firepower / Psychic outfits. Idle, walk, use, spawn.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "art/characters/companion"
ART = Path("/opt/cursor/artifacts")
LEGACY = OUT / "legacy"

NAVY = (37, 53, 76, 255)
NAVY_S = (28, 40, 58, 255)
MINT = (168, 214, 186, 255)
MINT_H = (214, 236, 214, 255)
MINT_M = (186, 222, 196, 255)
MINT_D = (118, 168, 142, 255)
MINT_SD = (86, 132, 112, 255)
CREAM = (244, 232, 209, 255)
TEAL = (64, 168, 158, 255)
TEAL_H = (110, 204, 192, 255)
TEAL_D = (36, 110, 108, 255)
ORANGE = (232, 132, 72, 255)
ORANGE_H = (248, 176, 118, 255)
ORANGE_D = (176, 78, 42, 255)
VIOLET = (132, 102, 186, 255)
VIOLET_H = (198, 176, 232, 255)
VIOLET_D = (86, 62, 132, 255)
EYE = (22, 28, 40, 255)
GLOSS = (255, 255, 255, 230)
BEAD = (186, 255, 232, 255)
BEAD_D = (110, 196, 176, 255)
FRECKLE = (156, 112, 102, 160)
SMILE = (78, 52, 62, 220)
GLOW = (186, 150, 255, 200)
W, H = 128, 160
CX, FEET = 64, 154


def blank() -> Image.Image:
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def put(im: Image.Image, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if 0 <= x < im.size[0] and 0 <= y < im.size[1] and col[3] > 0:
        cur = im.getpixel((x, y))
        if col[3] >= 250 or cur[3] == 0:
            im.putpixel((x, y), col)
        else:
            a = col[3] / 255.0
            im.putpixel((x, y), (
                int(cur[0] * (1 - a) + col[0] * a),
                int(cur[1] * (1 - a) + col[1] * a),
                int(cur[2] * (1 - a) + col[2] * a),
                min(255, cur[3] + col[3]),
            ))


def shade(col: tuple, u: float, v: float, hi: float = 46.0) -> tuple:
    lit = max(0.0, 1.0 - ((u + 0.38) ** 2 + (v + 0.52) ** 2) * 0.72)
    shade_amt = max(0.0, (u * 0.35 + v * 0.55) * 0.38)
    r = min(255, max(0, int(col[0] + lit * hi - shade_amt * 48)))
    g = min(255, max(0, int(col[1] + lit * (hi - 6) - shade_amt * 40)))
    b = min(255, max(0, int(col[2] + lit * (hi - 14) - shade_amt * 32)))
    return (r, g, b, col[3])


def egg(im: Image.Image, cx: float, cy: float, rx: float, ry_up: float, ry_dn: float, col: tuple) -> None:
    x0 = max(0, int(cx - rx - 2))
    x1 = min(im.size[0] - 1, int(cx + rx + 2))
    y0 = max(0, int(cy - ry_up - 2))
    y1 = min(im.size[1] - 1, int(cy + ry_dn + 2))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            u = (x + 0.5 - cx) / max(rx, 0.01)
            ry = ry_up if (y + 0.5) < cy else ry_dn
            v = (y + 0.5 - cy) / max(ry, 0.01)
            d = u * u + v * v
            if d <= 1.0:
                edge = 1.0 - math.sqrt(d)
                a = col[3]
                if edge < 0.14:
                    a = int(a * edge / 0.14)
                put(im, x, y, shade((col[0], col[1], col[2], a), u, v))


def disc(im: Image.Image, cx: float, cy: float, rx: float, ry: float, col: tuple, hi: float = 40.0) -> None:
    x0 = max(0, int(cx - rx - 2))
    x1 = min(im.size[0] - 1, int(cx + rx + 2))
    y0 = max(0, int(cy - ry - 2))
    y1 = min(im.size[1] - 1, int(cy + ry + 2))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            u = (x + 0.5 - cx) / max(rx, 0.01)
            v = (y + 0.5 - cy) / max(ry, 0.01)
            d = u * u + v * v
            if d <= 1.0:
                edge = 1.0 - math.sqrt(d)
                a = col[3]
                if edge < 0.16:
                    a = int(a * edge / 0.16)
                put(im, x, y, shade((col[0], col[1], col[2], a), u, v, hi))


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
            u = (x - xa) / max(xb - xa, 1) * 2 - 1
            v = (y - ya) / max(yb - ya, 1) * 2 - 1
            put(im, x, y, shade(col, u, v, 28))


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
                        break
                if near:
                    break
            if near:
                op[x, y] = NAVY
    # inner cream rim on the lit (top-left) silhouette
    px2 = out.load()
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            if px2[x, y][3] < 200:
                continue
            if px2[x, y][:3] == NAVY[:3]:
                continue
            empty_tl = px2[x - 1, y - 1][3] < 40 or px2[x - 1, y][3] < 40 or px2[x, y - 1][3] < 40
            if empty_tl and px2[x, y][1] > 90:
                r, g, b, a = px2[x, y]
                px2[x, y] = (min(255, r + 28), min(255, g + 22), min(255, b + 16), a)
    return out


def almond(im: Image.Image, cx: float, cy: float, rx: float, ry: float, glow: bool = False, blink: bool = False) -> None:
    if blink:
        rect(im, int(cx - rx), int(cy), int(cx + rx), int(cy + 1), EYE, 1)
        return
    disc(im, cx, cy, rx, ry, EYE, 8)
    disc(im, cx - rx * 0.28, cy - ry * 0.32, rx * 0.32, ry * 0.30, GLOSS, 0)
    disc(im, cx + rx * 0.18, cy + ry * 0.16, rx * 0.14, ry * 0.12, GLOSS, 0)
    if glow:
        disc(im, cx, cy, rx * 1.15, ry * 1.15, GLOW, 0)
        disc(im, cx - rx * 0.1, cy - ry * 0.1, rx * 0.35, ry * 0.3, (255, 230, 255, 180), 0)


def hand(im: Image.Image, hx: float, hy: float, flip: int = 1) -> None:
    disc(im, hx, hy, 5.2, 4.2, MINT)
    for i, off in enumerate((-3.2, 0.0, 3.2)):
        disc(im, hx + off * flip, hy + 4.2, 1.7, 2.6, MINT)


def draw_alien(div: str, pose: dict, glow_eyes: bool = False) -> Image.Image:
    im = blank()
    bob = float(pose.get("bob", 0))
    lean = float(pose.get("lean", 0))
    l_leg = float(pose.get("l_leg", 0))
    r_leg = float(pose.get("r_leg", 0))
    l_arm = float(pose.get("l_arm", 0))
    r_arm = float(pose.get("r_arm", 0))
    l_hand_y = float(pose.get("l_hand_y", 0))
    r_hand_y = float(pose.get("r_hand_y", 0))
    forehead = bool(pose.get("forehead", False))
    radio_up = bool(pose.get("radio_up", False))
    blink = bool(pose.get("blink", False))
    squash_y = float(pose.get("squash_y", 1.0))
    stretch_x = float(pose.get("stretch_x", 1.0))
    lift = float(pose.get("lift", 0))

    cx = CX + lean
    feet = FEET + lift
    torso_y = 112 + bob
    head_cy = 64 + bob
    if squash_y != 1.0 or stretch_x != 1.0:
        # spawn pop: shift origins
        torso_y = 112 * squash_y + (1.0 - squash_y) * feet + bob
        head_cy = 64 * squash_y + (1.0 - squash_y) * feet * 0.35 + bob

    sx = stretch_x

    # stubby legs + feet
    disc(im, cx - 10 * sx, feet - 16 + l_leg, 6.2 * sx, 11.0, MINT)
    disc(im, cx + 10 * sx, feet - 16 + r_leg, 6.2 * sx, 11.0, MINT)
    disc(im, cx - 10 * sx, feet - 5 + l_leg, 7.0 * sx, 3.4, MINT_D)
    disc(im, cx + 10 * sx, feet - 5 + r_leg, 7.0 * sx, 3.4, MINT_D)

    # small torso
    egg(im, cx, torso_y, 16.0 * sx, 16.0, 18.0, MINT)

    # noodle arms
    la_x = cx - 22 * sx + l_arm * 0.15
    ra_x = cx + 22 * sx + r_arm * 0.15
    la_y = torso_y - 4 + l_arm * 0.35
    ra_y = torso_y - 4 + r_arm * 0.35
    if forehead:
        ra_x = cx + 10 * sx
        ra_y = head_cy - 6
    if radio_up:
        la_x = cx - 18 * sx
        la_y = head_cy + 8
    disc(im, la_x, la_y, 5.0 * sx, 12.0, MINT)
    disc(im, ra_x, ra_y, 5.0 * sx, 12.0, MINT)
    hand(im, la_x - 1, la_y + 12 + l_hand_y, -1)
    if forehead:
        hand(im, ra_x + 4, head_cy - 2, 1)
    else:
        hand(im, ra_x + 1, ra_y + 12 + r_hand_y, 1)

    # gumdrop / teardrop head: round lower, only a slight point
    egg(im, cx, head_cy, 28.0 * sx, 34.0, 30.0, MINT)
    # slight point (not a cone)
    disc(im, cx, head_cy - 32, 7.5 * sx, 8.5, MINT)
    # bead on top
    disc(im, cx, head_cy - 41, 4.6 * sx, 4.6, BEAD, 50)
    disc(im, cx - 1.4, head_cy - 42.4, 1.6, 1.6, GLOSS, 0)
    disc(im, cx + 1.2, head_cy - 39.5, 1.4, 1.2, BEAD_D, 0)
    # pearly sheen
    disc(im, cx - 10, head_cy - 8, 8.0, 11.0, (MINT_H[0], MINT_H[1], MINT_H[2], 90), 0)
    # cheeks
    disc(im, cx - 16, head_cy + 10, 5.5, 4.0, (220, 168, 158, 70), 0)
    disc(im, cx + 16, head_cy + 10, 5.5, 4.0, (220, 168, 158, 70), 0)
    for fx, fy in ((-18, 8), (-14, 12), (14, 12), (18, 8), (-16, 14), (16, 14), (-8, 16)):
        put(im, int(cx + fx), int(head_cy + fy), FRECKLE)
    # three almond eyes, middle raised
    almond(im, cx - 14, head_cy + 2, 7.2, 5.2, glow_eyes, blink)
    almond(im, cx + 14, head_cy + 2, 7.2, 5.2, glow_eyes, blink)
    almond(im, cx, head_cy - 10, 6.6, 4.8, glow_eyes, blink)
    # smile
    rect(im, int(cx - 6), int(head_cy + 14), int(cx + 6), int(head_cy + 16), SMILE, 2)
    put(im, int(cx - 7), int(head_cy + 13), SMILE)
    put(im, int(cx + 7), int(head_cy + 13), SMILE)

    if div == "support":
        # teal utility vest
        rect(im, int(cx - 14), int(torso_y - 10), int(cx + 14), int(torso_y + 16), TEAL, 5)
        rect(im, int(cx - 11), int(torso_y - 7), int(cx + 11), int(torso_y + 2), TEAL_D, 3)
        put(im, int(cx - 6), int(torso_y - 4), CREAM)
        put(im, int(cx + 6), int(torso_y - 4), CREAM)
        rect(im, int(cx - 3), int(torso_y + 6), int(cx + 3), int(torso_y + 14), (40, 70, 80, 255), 2)
        # headset band + boom mic
        rect(im, int(cx - 24), int(head_cy - 16), int(cx + 24), int(head_cy - 13), TEAL_D, 2)
        disc(im, cx - 24, head_cy - 10, 4.2, 4.2, TEAL)
        disc(im, cx + 24, head_cy - 10, 3.6, 3.6, TEAL_D)
        rect(im, int(cx - 30), int(head_cy - 10), int(cx - 22), int(head_cy - 7), TEAL, 1)
        disc(im, cx - 31, head_cy - 4, 2.8, 2.8, CREAM)
    elif div == "firepower":
        # orange padded vest with quilting
        rect(im, int(cx - 16), int(torso_y - 12), int(cx + 16), int(torso_y + 18), ORANGE, 6)
        rect(im, int(cx - 13), int(torso_y - 8), int(cx + 13), int(torso_y + 2), ORANGE_D, 3)
        rect(im, int(cx - 14), int(torso_y + 4), int(cx - 6), int(torso_y + 16), ORANGE_D, 2)
        rect(im, int(cx + 6), int(torso_y + 4), int(cx + 14), int(torso_y + 16), ORANGE_D, 2)
        disc(im, cx, torso_y - 2, 3.0, 3.0, CREAM, 10)
        disc(im, cx - 8, torso_y + 8, 2.0, 2.0, ORANGE_H, 0)
        disc(im, cx + 8, torso_y + 8, 2.0, 2.0, ORANGE_H, 0)
    else:
        # violet suit + thin plain headband
        rect(im, int(cx - 15), int(torso_y - 12), int(cx + 15), int(torso_y + 20), VIOLET, 5)
        rect(im, int(cx - 12), int(torso_y - 8), int(cx + 12), int(torso_y + 4), VIOLET_D, 3)
        rect(im, int(cx - 4), int(torso_y + 6), int(cx + 4), int(torso_y + 16), VIOLET_H, 2)
        rect(im, int(cx - 22), int(head_cy - 18), int(cx + 22), int(head_cy - 14), VIOLET, 2)
        rect(im, int(cx - 20), int(head_cy - 17), int(cx + 20), int(head_cy - 15), VIOLET_H, 0)

    if glow_eyes:
        disc(im, cx, head_cy, 22.0, 20.0, (160, 120, 255, 28), 0)

    return outline(im)


IDLE = [
    {"bob": 0.0},
    {"bob": 1.0},
    {"bob": 2.0, "blink": True},
    {"bob": 1.0},
]
WALK = [
    {"bob": 0.0, "l_leg": 0, "r_leg": 5, "l_arm": 7, "r_arm": -7, "lean": 2},
    {"bob": -2.0, "l_leg": -6, "r_leg": 3, "l_arm": 10, "r_arm": -10, "lean": 3},
    {"bob": 0.0, "l_leg": 0, "r_leg": 0, "l_arm": 4, "r_arm": -4, "lean": 2},
    {"bob": 0.0, "l_leg": 5, "r_leg": 0, "l_arm": -7, "r_arm": 7, "lean": 2},
    {"bob": -2.0, "l_leg": 3, "r_leg": -6, "l_arm": -10, "r_arm": 10, "lean": 3},
    {"bob": 0.0, "l_leg": 0, "r_leg": 0, "l_arm": -4, "r_arm": 4, "lean": 2},
]
USE = {
    "support": [
        {"bob": 0, "radio_up": True, "l_arm": -4},
        {"bob": 1, "radio_up": True, "l_arm": -6, "l_hand_y": -2},
        {"bob": 0, "radio_up": True, "l_arm": -3},
    ],
    "firepower": [
        {"bob": 0, "lean": -3, "r_arm": 6, "r_hand_y": -2},
        {"bob": 1, "lean": -5, "r_arm": 10, "r_hand_y": -4},
        {"bob": 0, "lean": -2, "r_arm": 4},
    ],
    "psychic": [
        {"bob": 0, "forehead": True},
        {"bob": 1, "forehead": True},
        {"bob": 0, "forehead": True, "blink": False},
    ],
}
SPAWN = [
    {"stretch_x": 0.55, "squash_y": 1.45, "lift": -18, "bob": 0},
    {"stretch_x": 1.18, "squash_y": 0.72, "lift": 4, "bob": 1},
    {"stretch_x": 1.0, "squash_y": 1.0, "lift": 0, "bob": 0},
]


def radio() -> Image.Image:
    im = Image.new("RGBA", (48, 36), (0, 0, 0, 0))
    rect(im, 8, 12, 40, 32, (128, 148, 158, 255), 4)
    rect(im, 12, 15, 36, 21, (70, 90, 100, 255), 2)
    disc(im, 18, 26, 3, 3, ORANGE)
    disc(im, 28, 26, 3, 3, TEAL)
    rect(im, 22, 2, 26, 14, (90, 110, 120, 255), 1)
    disc(im, 24, 3, 3, 3, CREAM)
    return outline(im)


def sheet_row(frames: list[Image.Image], pad: int = 4) -> Image.Image:
    w = sum(im.size[0] for im in frames) + pad * (len(frames) + 1)
    h = max(im.size[1] for im in frames) + pad * 2
    row = Image.new("RGBA", (w, h), (18, 24, 32, 255))
    x = pad
    for im in frames:
        row.paste(im, (x, pad), im)
        x += im.size[0] + pad
    return row


def old_vs_new(new_map: dict[str, Image.Image]) -> Image.Image:
    labels = ["support", "firepower", "psychic"]
    cell_w, cell_h = 160, 200
    canvas = Image.new("RGBA", (cell_w * 3, cell_h * 2 + 36), (16, 22, 30, 255))
    draw = ImageDraw.Draw(canvas)
    try:
        draw.text((12, 8), "OLD", fill=(220, 200, 170, 255))
        draw.text((12, cell_h + 20), "NEW", fill=(220, 200, 170, 255))
    except Exception:
        pass
    for i, name in enumerate(labels):
        old_p = LEGACY / f"{name}.png"
        if old_p.exists():
            old = Image.open(old_p).convert("RGBA")
            ox = i * cell_w + (cell_w - old.size[0]) // 2
            oy = 28 + (cell_h - old.size[1]) // 2
            canvas.paste(old, (ox, oy), old)
        neu = new_map[name]
        nx = i * cell_w + (cell_w - neu.size[0]) // 2
        ny = cell_h + 28 + (cell_h - neu.size[1]) // 2
        canvas.paste(neu, (nx, ny), neu)
        try:
            draw.text((i * cell_w + 48, cell_h * 2 + 16), name, fill=(180, 200, 190, 255))
        except Exception:
            pass
    return canvas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    ART.mkdir(parents=True, exist_ok=True)
    new_idle: dict[str, Image.Image] = {}
    walk_strips: list[Image.Image] = []
    for div in ("support", "firepower", "psychic"):
        folder = OUT / div
        folder.mkdir(parents=True, exist_ok=True)
        frames_idle = []
        for i, pose in enumerate(IDLE):
            glow = False
            im = draw_alien(div, pose, glow)
            im.save(folder / f"idle_{i}.png")
            frames_idle.append(im)
        new_idle[div] = frames_idle[0]
        frames_idle[0].save(OUT / f"{div}.png")
        frames_walk = []
        for i, pose in enumerate(WALK):
            im = draw_alien(div, pose, False)
            im.save(folder / f"walk_{i}.png")
            frames_walk.append(im)
        walk_strips.append(sheet_row(frames_walk))
        for i, pose in enumerate(USE[div]):
            glow = div == "psychic"
            im = draw_alien(div, pose, glow)
            im.save(folder / f"use_{i}.png")
            if div == "psychic" and i == 1:
                im.save(OUT / "psychic_glow.png")
        for i, pose in enumerate(SPAWN):
            im = draw_alien(div, pose, False)
            im.save(folder / f"spawn_{i}.png")
        print("wrote", folder.relative_to(ROOT))
    radio().save(OUT / "radio.png")
    cmp = old_vs_new(new_idle)
    cmp.save(ART / "companions_old_vs_new.png")
    cmp.save(OUT / "old_vs_new.png")
    # walk strip of all three
    total_h = sum(s.size[1] for s in walk_strips)
    strip = Image.new("RGBA", (max(s.size[0] for s in walk_strips), total_h), (16, 22, 30, 255))
    y = 0
    for s in walk_strips:
        strip.paste(s, (0, y))
        y += s.size[1]
    strip.save(ART / "companions_walk_strip.png")
    strip.save(OUT / "walk_strip.png")
    print("wrote comparison + walk strip")


if __name__ == "__main__":
    # Companions are Mini Pebbles now; the teardrop aliens above are legacy.
    import importlib.util
    spec = importlib.util.spec_from_file_location(
        "gen_mini_pebbles", Path(__file__).with_name("gen_mini_pebbles.py")
    )
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    mod.main()
    radio().save(OUT / "radio.png")
