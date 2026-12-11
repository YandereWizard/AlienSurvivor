#!/usr/bin/env python3
"""Tiny palette-locked scatter / HUD / ambient pixels. Farm + silver-blue alien."""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
NAVY = (37, 53, 76, 255)
CREAM = (244, 232, 209, 255)
TEAL = (81, 191, 180, 255)
MUSTARD = (243, 199, 94, 255)
CORAL = (239, 118, 94, 255)
GREEN = (92, 168, 84, 255)
GREEN_D = (52, 110, 58, 255)
PINK = (232, 150, 170, 255)
DIRT = (142, 108, 70, 255)
DIRT_D = (98, 74, 48, 255)
CYAN = (175, 220, 232, 255)
SILVER = (175, 206, 219, 255)


def canvas(w: int, h: int) -> Image.Image:
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def save(img: Image.Image, rel: str) -> None:
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print("wrote", path)


def tuft() -> Image.Image:
    im = canvas(16, 12)
    d = ImageDraw.Draw(im)
    d.polygon([(8, 11), (3, 4), (5, 11)], fill=GREEN_D)
    d.polygon([(8, 11), (8, 1), (10, 11)], fill=GREEN)
    d.polygon([(8, 11), (13, 3), (11, 11)], fill=GREEN)
    d.point((8, 11), NAVY)
    return im


def flower() -> Image.Image:
    im = canvas(12, 12)
    d = ImageDraw.Draw(im)
    d.line((6, 11, 6, 6), fill=GREEN_D)
    for p in [(6, 4), (4, 5), (8, 5), (5, 3), (7, 3)]:
        d.point(p, PINK)
    d.point((6, 5), MUSTARD)
    return im


def pebble() -> Image.Image:
    im = canvas(10, 6)
    d = ImageDraw.Draw(im)
    d.ellipse((1, 1, 9, 5), fill=DIRT, outline=DIRT_D)
    d.point((4, 2), CREAM)
    return im


def dirt_patch() -> Image.Image:
    im = canvas(24, 16)
    d = ImageDraw.Draw(im)
    d.ellipse((1, 2, 22, 14), fill=DIRT)
    d.ellipse((4, 4, 14, 11), fill=DIRT_D)
    return im


def pollen() -> Image.Image:
    im = canvas(6, 6)
    d = ImageDraw.Draw(im)
    d.ellipse((1, 1, 4, 4), fill=MUSTARD)
    d.point((2, 2), CREAM)
    return im


def firefly() -> Image.Image:
    im = canvas(8, 8)
    d = ImageDraw.Draw(im)
    d.ellipse((1, 1, 6, 6), fill=(180, 255, 140, 90))
    d.ellipse((2, 2, 5, 5), fill=(220, 255, 160, 220))
    d.point((3, 3), CREAM)
    return im


def leaf() -> Image.Image:
    im = canvas(10, 8)
    d = ImageDraw.Draw(im)
    d.polygon([(1, 4), (5, 1), (9, 4), (5, 7)], fill=CORAL)
    d.line((2, 4, 8, 4), fill=DIRT_D)
    return im


def spawn_ring() -> Image.Image:
    im = canvas(32, 16)
    d = ImageDraw.Draw(im)
    d.ellipse((1, 3, 30, 13), outline=SILVER, width=2)
    d.ellipse((4, 5, 27, 11), outline=CYAN, width=1)
    return im


def chest_glow() -> Image.Image:
    im = canvas(24, 24)
    d = ImageDraw.Draw(im)
    d.ellipse((2, 2, 21, 21), fill=(81, 191, 180, 50))
    d.ellipse((6, 6, 17, 17), fill=(175, 220, 232, 140))
    d.ellipse((9, 9, 14, 14), fill=(244, 232, 209, 200))
    return im


def buff_ring() -> Image.Image:
    im = canvas(32, 32)
    d = ImageDraw.Draw(im)
    d.ellipse((1, 1, 30, 30), outline=TEAL, width=3)
    d.ellipse((4, 4, 27, 27), outline=NAVY, width=1)
    return im


def main() -> None:
    save(tuft(), "art/world/scatter/tuft.png")
    save(flower(), "art/world/scatter/flower.png")
    save(pebble(), "art/world/scatter/pebble.png")
    save(dirt_patch(), "art/world/scatter/dirt_patch.png")
    save(pollen(), "art/vfx/pollen.png")
    save(firefly(), "art/vfx/firefly.png")
    save(leaf(), "art/vfx/leaf.png")
    save(spawn_ring(), "art/vfx/spawn_ring.png")
    save(chest_glow(), "art/vfx/chest_glow.png")
    save(buff_ring(), "art/ui/buff_ring.png")


if __name__ == "__main__":
    main()
