#!/usr/bin/env python3
"""Mini Pebbles — miniature Pebble-9 companions with class-accent trim.

Composites Pebble's own 192×192 body / face / helmet layers, recolors the
chest gem and collar to Support mint / Firepower orange-red / Psychic violet,
and stamps a tiny class prop. Overwrites art/characters/companion/*.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
PEB = ROOT / "art/characters/pebble9"
OUT = ROOT / "art/characters/companion"
ART = Path("/opt/cursor/artifacts")

W, H = 192, 192
NAVY = (37, 53, 76, 255)

# Class accents: mint, orange-red, violet.
ACCENT = {
    "support": (126, 217, 176, 255),
    "firepower": (239, 107, 74, 255),
    "psychic": (155, 126, 212, 255),
}
ACCENT_DARK = {
    "support": (62, 148, 118, 255),
    "firepower": (176, 62, 42, 255),
    "psychic": (92, 64, 148, 255),
}
ACCENT_LIGHT = {
    "support": (186, 240, 214, 255),
    "firepower": (255, 176, 132, 255),
    "psychic": (210, 186, 246, 255),
}

# Pebble walk head offsets (2×-pixel, same as pebble9.gd WALK_HEAD).
WALK_HEAD = [
    (1, -1), (1, -2), (1, -1),
    (-1, -1), (-1, -2), (-1, -1),
]


def load(path: Path) -> Image.Image:
    return Image.open(path).convert("RGBA")


def lerp_col(a: tuple, b: tuple, t: float) -> tuple[int, int, int, int]:
    return (
        int(a[0] + (b[0] - a[0]) * t),
        int(a[1] + (b[1] - a[1]) * t),
        int(a[2] + (b[2] - a[2]) * t),
        int(a[3] + (b[3] - a[3]) * t),
    )


def is_gem(r: int, g: int, b: int) -> bool:
    return r > 150 and r > g + 15 and g > 70 and b < 190


def is_collar(r: int, g: int, b: int, y: int) -> bool:
    # Light cyan neck ring only — not the navy suit or boots.
    return y < 130 and b > 150 and g > 100 and r < 90 and b > r + 50


def recolor_body(body: Image.Image, div: str) -> Image.Image:
    acc = ACCENT[div]
    dark = ACCENT_DARK[div]
    light = ACCENT_LIGHT[div]
    src = body.load()
    out = body.copy()
    dst = out.load()
    w, h = body.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if a < 40:
                continue
            if is_gem(r, g, b):
                # Keep gem shading; swap hue to accent.
                lum = (r + g + b) / (3 * 255.0)
                col = lerp_col(dark, light, min(1.0, max(0.0, (lum - 0.35) / 0.5)))
                dst[x, y] = (col[0], col[1], col[2], a)
            elif is_collar(r, g, b, y):
                lum = (r + g + b) / (3 * 255.0)
                col = lerp_col(dark, acc, min(1.0, max(0.0, (lum - 0.4) / 0.4)))
                dst[x, y] = (col[0], col[1], col[2], a)
    return out


def paste(base: Image.Image, layer: Image.Image, ox: int = 0, oy: int = 0) -> None:
    if ox == 0 and oy == 0:
        base.alpha_composite(layer)
        return
    tmp = Image.new("RGBA", base.size, (0, 0, 0, 0))
    tmp.alpha_composite(layer, (ox, oy))
    base.alpha_composite(tmp)


def tint_glass(glass: Image.Image, div: str, flash: float = 0.0) -> Image.Image:
    """Subtle accent in the glass rim + optional attack flash."""
    acc = ACCENT[div]
    src = glass.load()
    out = glass.copy()
    dst = out.load()
    w, h = glass.size
    cx, cy, rx, ry = 95.5, 57.5, 57.5, 57.5
    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if a < 8:
                continue
            u = (x + 0.5 - cx) / rx
            v = (y + 0.5 - cy) / ry
            d = math.sqrt(u * u + v * v)
            rim = 1.0 - min(1.0, abs(d - 0.92) / 0.14) if d > 0.78 else 0.0
            glow = max(rim * 0.55, flash * 0.5 * max(0.0, 1.0 - d))
            if glow <= 0.01:
                continue
            dst[x, y] = (
                int(r * (1 - glow) + acc[0] * glow),
                int(g * (1 - glow) + acc[1] * glow),
                int(b * (1 - glow) + acc[2] * glow),
                min(255, a + int(40 * flash)),
            )
    return out


def blink_face(face: Image.Image) -> Image.Image:
    """Closed almond lids over Pebble's eyes, same navy outline language."""
    out = face.copy()
    px = out.load()
    skin = (168, 206, 230, 255)
    lash = NAVY
    # Eye row on face_cute is ~y 71–90, two clusters near x=80 and x=116.
    for y in range(74, 88):
        for x in range(70, 126):
            r, g, b, a = px[x, y]
            if a < 80:
                continue
            # Cover the dark iris, keep outline pixels at the edges.
            if r < 90 and g < 100 and b < 120:
                if y in (76, 77, 84, 85):
                    px[x, y] = lash
                else:
                    px[x, y] = skin
    return out


def draw_cross_antenna(im: Image.Image, acc: tuple, dark: tuple) -> None:
    d = ImageDraw.Draw(im)
    # Tiny medical antenna off the helmet, top-right — not covering the face.
    x, y = 128, 18
    d.line((x, y + 18, x, y), fill=dark, width=3)
    d.line((x, y + 18, x, y), fill=acc, width=2)
    d.line((x - 5, y + 4, x + 5, y + 4), fill=dark, width=3)
    d.line((x - 5, y + 4, x + 5, y + 4), fill=acc, width=2)
    d.line((x, y - 1, x, y + 9), fill=acc, width=2)
    d.ellipse((x - 3, y - 4, x + 3, y + 2), fill=acc, outline=NAVY)


def draw_shoulder_cannon(im: Image.Image, acc: tuple, dark: tuple) -> None:
    d = ImageDraw.Draw(im)
    # Stubby cannon on the right shoulder, beside the helmet.
    x0, y0, x1, y1 = 128, 118, 154, 136
    d.rounded_rectangle((x0, y0, x1, y1), radius=5, fill=dark, outline=NAVY)
    d.rounded_rectangle((x0 + 2, y0 + 2, x1 - 8, y1 - 2), radius=3, fill=acc)
    d.rectangle((x1 - 9, y0 + 4, x1 - 1, y1 - 4), fill=(48, 58, 72, 255), outline=NAVY)
    d.ellipse((x1 - 6, y0 + 5, x1 + 2, y1 - 5), fill=NAVY)
    d.ellipse((x1 - 5, y0 + 7, x1 + 1, y1 - 7), fill=acc)


def draw_halo(im: Image.Image, acc: tuple) -> Image.Image:
    halo = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(halo)
    box = (48, 6, 144, 78)
    d.ellipse(box, outline=acc, width=5)
    # Soften: draw a second, lighter ring.
    light = ACCENT_LIGHT["psychic"]
    d.ellipse((50, 8, 142, 76), outline=light, width=2)
    halo = halo.filter(ImageFilter.GaussianBlur(radius=1.2))
    under = Image.new("RGBA", im.size, (0, 0, 0, 0))
    under.alpha_composite(halo)
    under.alpha_composite(im)
    return under


def prop(im: Image.Image, div: str) -> Image.Image:
    acc = ACCENT[div]
    dark = ACCENT_DARK[div]
    if div == "support":
        draw_cross_antenna(im, acc, dark)
        return im
    if div == "firepower":
        draw_shoulder_cannon(im, acc, dark)
        return im
    return draw_halo(im, acc)


def composite(div: str, body: Image.Image, face: Image.Image, glass: Image.Image,
              head_off: tuple[int, int] = (0, 0), flash: float = 0.0,
              recoil: int = 0) -> Image.Image:
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    body_t = recolor_body(body, div)
    if recoil:
        tmp = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        tmp.alpha_composite(body_t, (-recoil, 0))
        body_t = tmp
    paste(im, body_t)
    hx, hy = head_off
    paste(im, face, hx, hy)
    paste(im, tint_glass(glass, div, flash), hx, hy)
    im = prop(im, div)
    return im


def scale_about_feet(im: Image.Image, sx: float, sy: float) -> Image.Image:
    """Spawn squash/stretch, feet pinned at (96, 190)."""
    feet = (96, 190)
    scaled = im.resize((max(1, int(W * sx)), max(1, int(H * sy))), Image.NEAREST)
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # Keep feet: paste so the scaled feet land on the same canvas feet.
    ox = int(feet[0] - feet[0] * sx)
    oy = int(feet[1] - feet[1] * sy)
    out.alpha_composite(scaled, (ox, oy))
    return out


def glow_overlay() -> Image.Image:
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    cx, cy, rx, ry = 95.5, 57.5, 52.0, 52.0
    for y in range(H):
        for x in range(W):
            u = (x + 0.5 - cx) / rx
            v = (y + 0.5 - cy) / ry
            d = u * u + v * v
            if d > 1.15:
                continue
            edge = abs(math.sqrt(d) - 0.92)
            a = int(200 * max(0.0, 1.0 - edge / 0.22))
            if a > 0:
                px[x, y] = (255, 255, 255, a)
    return im


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    ART.mkdir(parents=True, exist_ok=True)
    face = load(PEB / "face_cute.png")
    glass = load(PEB / "helmet_glass.png")
    blink = blink_face(face)
    idle_bodies = [load(PEB / f"body_idle_{i}.png") for i in range(4)]
    walk_bodies = [load(PEB / f"body_walk_{i}.png") for i in range(6)]
    glow_overlay().save(OUT / "helmet_glow.png")
    blink.save(OUT / "face_blink.png")

    portraits: dict[str, Image.Image] = {}
    for div in ("support", "firepower", "psychic"):
        folder = OUT / div
        folder.mkdir(parents=True, exist_ok=True)
        idle_frames = []
        for i, body in enumerate(idle_bodies):
            im = composite(div, body, face, glass)
            im.save(folder / f"idle_{i}.png")
            idle_frames.append(im)
        portraits[div] = idle_frames[0]
        idle_frames[0].save(OUT / f"{div}.png")
        composite(div, idle_bodies[2], blink, glass).save(folder / "blink_0.png")
        for i, body in enumerate(walk_bodies):
            im = composite(div, body, face, glass, head_off=WALK_HEAD[i])
            im.save(folder / f"walk_{i}.png")
        # Use: recoil + helmet flash.
        for i, rec in enumerate((2, 5, 2)):
            use_face = face
            im = composite(div, idle_bodies[min(i, 3)], use_face, glass,
                           flash=0.35 + 0.25 * (i == 1), recoil=rec)
            im.save(folder / f"use_{i}.png")
            if div == "psychic" and i == 1:
                im.save(OUT / "psychic_glow.png")
        # Spawn: squash / stretch about the feet.
        for i, (sx, sy) in enumerate(((0.72, 1.22), (1.12, 0.86), (1.0, 1.0))):
            base = composite(div, idle_bodies[0], face, glass)
            scale_about_feet(base, sx, sy).save(folder / f"spawn_{i}.png")
        print("wrote", folder.relative_to(ROOT))

    # Contact sheet for artifacts.
    sheet = Image.new("RGBA", (192 * 3 + 24, 192 + 16), (22, 32, 46, 255))
    for i, div in enumerate(("support", "firepower", "psychic")):
        sheet.alpha_composite(portraits[div], (8 + i * 192, 8))
    sheet.save(ART / "mini_pebbles_portraits.png")
    print("mini pebbles done")


if __name__ == "__main__":
    main()
