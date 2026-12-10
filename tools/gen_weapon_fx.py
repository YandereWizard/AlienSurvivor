#!/usr/bin/env python3
"""Crisp pixel VFX for Disintegrator / Probe / Cryo. Palette-locked, navy outline."""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
NAVY = (37, 53, 76, 255)
CREAM = (244, 232, 209, 255)
WHITE = (255, 255, 255, 255)
GREEN = (92, 224, 168, 255)
GREEN_D = (52, 168, 124, 255)
TEAL = (81, 191, 180, 255)
PURPLE = (136, 121, 196, 255)
PURPLE_L = (196, 176, 255, 255)
CYAN = (140, 230, 255, 255)
CYAN_D = (81, 191, 180, 255)
ICE = (200, 244, 255, 255)


def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def outline(img: Image.Image, color=NAVY, width: int = 1) -> Image.Image:
    alpha = img.split()[-1]
    dilated = alpha
    for _ in range(width):
        dilated = dilated.filter(ImageFilter.MaxFilter(3))
    ring = ImageChops.subtract(dilated, alpha)
    ring_img = Image.new("RGBA", img.size, color)
    ring_img.putalpha(ring)
    out = canvas(*img.size)
    out.alpha_composite(ring_img)
    out.alpha_composite(img)
    return out


def save(img: Image.Image, rel: str) -> None:
    p = ROOT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    img.save(p, "PNG")
    print("wrote", rel)


def capsule(d: ImageDraw.ImageDraw, cx, cy, rx, ry, fill):
    d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=fill)


def bolt_disintegrator() -> None:
    img = canvas(28, 14)
    d = ImageDraw.Draw(img)
    d.ellipse((2, 2, 25, 11), fill=GREEN_D)
    d.ellipse((4, 3, 23, 10), fill=GREEN)
    d.ellipse((14, 4, 24, 9), fill=CREAM)
    d.point((20, 5), fill=WHITE)
    save(outline(img), "art/weapons/disintegrator/bolt_core.png")
    glow = canvas(36, 20)
    gd = ImageDraw.Draw(glow)
    gd.ellipse((2, 2, 33, 17), fill=(92, 224, 168, 70))
    gd.ellipse((8, 5, 27, 14), fill=(180, 255, 220, 90))
    save(glow, "art/weapons/disintegrator/bolt_glow.png")


def bolt_probe() -> None:
    img = canvas(22, 10)
    d = ImageDraw.Draw(img)
    d.rectangle((2, 3, 16, 6), fill=PURPLE)
    d.polygon([(16, 2), (21, 4), (16, 7)], fill=PURPLE_L)
    d.rectangle((3, 4, 8, 5), fill=CREAM)
    save(outline(img), "art/weapons/probe/bolt_core.png")
    glow = canvas(28, 14)
    gd = ImageDraw.Draw(glow)
    gd.ellipse((1, 2, 26, 11), fill=(196, 176, 255, 80))
    save(glow, "art/weapons/probe/bolt_glow.png")


def bolt_cryo() -> None:
    img = canvas(24, 14)
    d = ImageDraw.Draw(img)
    d.polygon([(3, 7), (10, 2), (21, 6), (18, 11), (8, 12)], fill=CYAN_D)
    d.polygon([(6, 7), (11, 4), (19, 7), (16, 10), (9, 10)], fill=CYAN)
    d.polygon([(12, 5), (18, 7), (14, 9)], fill=ICE)
    save(outline(img), "art/weapons/cryo/bolt_core.png")
    glow = canvas(32, 20)
    gd = ImageDraw.Draw(glow)
    gd.ellipse((2, 3, 29, 16), fill=(140, 230, 255, 70))
    save(glow, "art/weapons/cryo/bolt_glow.png")


def muzzle_frames(folder: str, colors: list[tuple], star: bool) -> None:
    for i, col in enumerate(colors):
        img = canvas(32, 32)
        d = ImageDraw.Draw(img)
        r = 4 + i * 3
        d.ellipse((16 - r, 16 - r, 16 + r, 16 + r), fill=(*col[:3], 40 + i * 30))
        d.ellipse((16 - r + 3, 16 - r + 3, 16 + r - 3, 16 + r - 3), fill=col)
        d.ellipse((13, 13, 19, 19), fill=WHITE)
        if star:
            for a in range(0, 360, 45):
                import math
                rad = math.radians(a)
                x2 = 16 + int(math.cos(rad) * (8 + i * 3))
                y2 = 16 + int(math.sin(rad) * (8 + i * 3))
                d.line((16, 16, x2, y2), fill=col, width=2)
        save(img, f"{folder}/muzzle_{i}.png")


def impact_disintegrate() -> None:
    # green dissolve: solid blob → star → pixel dust
    frames = []
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    d.ellipse((8, 8, 23, 23), fill=GREEN)
    d.ellipse((12, 12, 19, 19), fill=CREAM)
    frames.append(outline(img))
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    for a in range(0, 360, 45):
        import math
        rad = math.radians(a)
        x = 16 + int(math.cos(rad) * 10)
        y = 16 + int(math.sin(rad) * 10)
        d.line((16, 16, x, y), fill=GREEN, width=2)
        d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=GREEN_D)
    d.ellipse((13, 13, 18, 18), fill=WHITE)
    frames.append(img)
    img = canvas(32, 32)
    d = ImageDraw.Draw(img)
    for p in [(8, 10), (22, 9), (7, 20), (24, 21), (16, 6), (12, 24), (20, 25), (26, 14)]:
        d.rectangle((p[0], p[1], p[0] + 2, p[1] + 2), fill=GREEN_D)
    frames.append(img)
    for i, f in enumerate(frames):
        save(f, f"art/weapons/disintegrator/impact_{i}.png")


def impact_probe() -> None:
    import math
    for i, r in enumerate((5, 9, 13)):
        img = canvas(32, 32)
        d = ImageDraw.Draw(img)
        a = 220 - i * 70
        col = (*PURPLE_L[:3], a)
        d.ellipse((16 - r, 16 - r, 16 + r, 16 + r), outline=col, width=2)
        d.ellipse((16 - r + 1, 16 - r + 1, 16 + r - 1, 16 + r - 1), outline=PURPLE, width=1)
        if i == 0:
            d.ellipse((14, 14, 17, 17), fill=WHITE)
        save(img, f"art/weapons/probe/impact_{i}.png")


def impact_cryo() -> None:
    import math
    shards = [(0, -1), (0.85, -0.5), (0.85, 0.5), (0, 1), (-0.85, 0.5), (-0.85, -0.5)]
    for i in range(3):
        img = canvas(32, 32)
        d = ImageDraw.Draw(img)
        dist = 4 + i * 5
        for sx, sy in shards:
            x = 16 + int(sx * dist)
            y = 16 + int(sy * dist)
            d.polygon([(x, y - 4), (x + 3, y), (x, y + 3), (x - 3, y)], fill=CYAN if i < 2 else ICE)
        if i == 0:
            d.ellipse((13, 13, 18, 18), fill=WHITE)
        save(outline(img) if i < 2 else img, f"art/weapons/cryo/impact_{i}.png")


def mist() -> None:
    img = canvas(12, 12)
    d = ImageDraw.Draw(img)
    d.ellipse((1, 3, 10, 10), fill=(200, 244, 255, 90))
    d.ellipse((3, 2, 8, 7), fill=(255, 255, 255, 70))
    save(img, "art/weapons/cryo/mist.png")


def main() -> None:
    bolt_disintegrator()
    bolt_probe()
    bolt_cryo()
    muzzle_frames("art/weapons/disintegrator", [GREEN_D, GREEN, CREAM], True)
    muzzle_frames("art/weapons/probe", [PURPLE, PURPLE_L, CREAM], False)
    muzzle_frames("art/weapons/cryo", [CYAN_D, CYAN, ICE], True)
    impact_disintegrate()
    impact_probe()
    impact_cryo()
    mist()


if __name__ == "__main__":
    main()
