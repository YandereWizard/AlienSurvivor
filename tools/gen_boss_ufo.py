#!/usr/bin/env python3
"""Procedural Ol' Betsy telegraph + UFO pad art, plus a rising telegraph cue."""
from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
TEAL = (81, 191, 180, 255)
ICE = (140, 232, 255, 255)
SILVER = (175, 206, 219, 255)
NAVY = (26, 36, 51, 255)
CREAM = (244, 232, 209, 255)


def canvas(w: int, h: int) -> Image.Image:
	return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def save(img: Image.Image, rel: str) -> None:
	path = ROOT / rel
	path.parent.mkdir(parents=True, exist_ok=True)
	img.save(path)
	print("wrote", path, img.size)


def disc(draw: ImageDraw.ImageDraw, c: tuple[float, float], r: float, col: tuple[int, int, int, int]) -> None:
	x, y = c
	draw.ellipse((x - r, y - r, x + r, y + r), fill=col)


def hexagon(cx: float, cy: float, r: float) -> list[tuple[float, float]]:
	pts = []
	for i in range(6):
		a = math.radians(-90 + i * 60)
		pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
	return pts


def warn_hex() -> Image.Image:
	im = canvas(256, 256)
	d = ImageDraw.Draw(im)
	cx, cy = 128, 128
	glow = canvas(256, 256)
	gd = ImageDraw.Draw(glow)
	gd.polygon(hexagon(cx, cy, 108), fill=(81, 191, 180, 70))
	glow = glow.filter(ImageFilter.GaussianBlur(12))
	im = Image.alpha_composite(im, glow)
	d = ImageDraw.Draw(im)
	d.polygon(hexagon(cx, cy, 98), fill=(18, 32, 48, 210), outline=SILVER)
	d.polygon(hexagon(cx, cy, 88), outline=ICE, width=5)
	d.polygon(hexagon(cx, cy, 78), outline=TEAL, width=3)
	# glass shine
	d.polygon([(cx - 40, cy - 62), (cx - 8, cy - 70), (cx - 28, cy - 20)], fill=(200, 240, 255, 70))
	# exclamation
	d.rounded_rectangle((cx - 10, cy - 52, cx + 10, cy + 18), 6, fill=ICE)
	d.rounded_rectangle((cx - 8, cy - 48, cx + 8, cy + 12), 5, fill=TEAL)
	disc(d, (cx, cy + 42), 12, ICE)
	disc(d, (cx, cy + 42), 8, TEAL)
	return im


def lane() -> Image.Image:
	im = canvas(64, 512)
	d = ImageDraw.Draw(im)
	for y in range(512):
		u = y / 511.0
		a = int(40 + 90 * (1.0 - abs(u - 0.5) * 1.4))
		a = max(0, min(160, a))
		col = (70, 210, 230, a)
		d.line([(8, y), (55, y)], fill=col)
	# scanlines
	for y in range(0, 512, 10):
		d.line([(12, y), (51, y)], fill=(180, 240, 255, 50))
	d.rectangle((6, 0, 57, 511), outline=ICE)
	d.rectangle((10, 4, 53, 507), outline=TEAL)
	return im.rotate(90, expand=True)  # 512x64, points +X


def chevron() -> Image.Image:
	im = canvas(96, 64)
	d = ImageDraw.Draw(im)
	d.polygon([(8, 8), (72, 32), (8, 56), (20, 32)], fill=(81, 191, 180, 200), outline=ICE)
	d.polygon([(28, 16), (78, 32), (28, 48), (36, 32)], fill=(140, 232, 255, 180))
	return im


def saucer() -> Image.Image:
	im = canvas(256, 160)
	d = ImageDraw.Draw(im)
	glow = canvas(256, 160)
	gd = ImageDraw.Draw(glow)
	gd.ellipse((18, 70, 238, 150), fill=(81, 191, 180, 80))
	glow = glow.filter(ImageFilter.GaussianBlur(10))
	im = Image.alpha_composite(im, glow)
	d = ImageDraw.Draw(im)
	# rim
	d.ellipse((16, 78, 240, 148), fill=NAVY)
	d.ellipse((20, 82, 236, 142), fill=SILVER)
	d.ellipse((28, 90, 228, 134), fill=(90, 118, 140, 255))
	# cabin
	d.ellipse((78, 36, 178, 108), fill=(40, 70, 90, 255))
	d.ellipse((86, 42, 170, 96), fill=(120, 210, 230, 220))
	d.ellipse((96, 48, 150, 78), fill=(220, 250, 255, 160))
	# lights
	for x in (52, 92, 128, 164, 204):
		disc(d, (x, 118), 7, ICE)
		disc(d, (x, 118), 4, TEAL)
	return im


def ufo_glow() -> Image.Image:
	im = canvas(192, 192)
	d = ImageDraw.Draw(im)
	d.ellipse((16, 16, 176, 176), fill=(81, 191, 180, 90))
	im = im.filter(ImageFilter.GaussianBlur(16))
	return im


def beacon() -> Image.Image:
	im = canvas(48, 96)
	d = ImageDraw.Draw(im)
	d.polygon([(24, 4), (32, 70), (16, 70)], fill=(140, 232, 255, 180))
	d.ellipse((14, 62, 34, 90), fill=(81, 191, 180, 200))
	return im


def ring() -> Image.Image:
	im = canvas(128, 128)
	d = ImageDraw.Draw(im)
	d.ellipse((8, 8, 120, 120), outline=TEAL, width=10)
	d.ellipse((18, 18, 110, 110), outline=ICE, width=3)
	return im


def write_wav(rel: str, samples: list[float], rate: int = 22050) -> None:
	path = ROOT / rel
	path.parent.mkdir(parents=True, exist_ok=True)
	with wave.open(str(path), "w") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(rate)
		frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples)
		w.writeframes(frames)
	print("wrote", path, "n=", len(samples))


def telegraph_sfx() -> None:
	rate = 22050
	dur = 1.0
	n = int(rate * dur)
	out = []
	for i in range(n):
		t = i / rate
		u = t / dur
		freq = 240.0 + 620.0 * (u * u)
		env = (0.15 + 0.85 * u) * (1.0 if t < 0.92 else (1.0 - t) / 0.08)
		s = 0.38 * math.sin(2 * math.pi * freq * t)
		s += 0.12 * math.sin(2 * math.pi * freq * 2.0 * t)
		# glass ping at start
		if t < 0.18:
			s += 0.22 * math.sin(2 * math.pi * 1240 * t) * (1.0 - t / 0.18)
		out.append(s * env)
	write_wav("audio/sfx/boss_telegraph.wav", out)


def ufo_hum() -> None:
	rate = 22050
	n = int(rate * 0.45)
	out = []
	for i in range(n):
		t = i / rate
		env = math.sin(math.pi * t / 0.45)
		s = 0.28 * math.sin(2 * math.pi * 180 * t)
		s += 0.18 * math.sin(2 * math.pi * 540 * t)
		s += 0.08 * math.sin(2 * math.pi * 90 * t)
		out.append(s * env)
	write_wav("audio/sfx/ufo_hum.wav", out)


def main() -> None:
	save(warn_hex(), "art/vfx/boss_warn_hex.png")
	save(lane(), "art/vfx/boss_lane.png")
	save(chevron(), "art/vfx/boss_chevron.png")
	save(saucer(), "art/vfx/ufo_saucer.png")
	save(ufo_glow(), "art/vfx/ufo_glow.png")
	save(beacon(), "art/vfx/ufo_beacon.png")
	save(ring(), "art/vfx/ufo_ring.png")
	telegraph_sfx()
	ufo_hum()


if __name__ == "__main__":
	main()
