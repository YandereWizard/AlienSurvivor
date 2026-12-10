#!/usr/bin/env python3
"""Farm chicken boss / chick / egg art plus hop + buff-channel SFX."""
from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
TEAL = (81, 191, 180, 255)
ICE = (140, 232, 255, 255)
NAVY = (26, 36, 51, 255)
CREAM = (244, 232, 209, 255)
COMB = (196, 58, 58, 255)
BEAK = (232, 146, 48, 255)
BODY = (248, 236, 214, 255)
WATTLE = (180, 48, 62, 255)
FEET = (214, 122, 42, 255)
CHICK = (252, 214, 72, 255)
EGG = (246, 236, 214, 255)


def canvas(w: int, h: int) -> Image.Image:
	return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def save(img: Image.Image, rel: str) -> None:
	path = ROOT / rel
	path.parent.mkdir(parents=True, exist_ok=True)
	img.save(path)
	print("wrote", path, img.size)


def disc(d: ImageDraw.ImageDraw, c: tuple[float, float], r: float, col) -> None:
	x, y = c
	d.ellipse((x - r, y - r, x + r, y + r), fill=col)


def hen(pose: str) -> Image.Image:
	im = canvas(256, 256)
	d = ImageDraw.Draw(im)
	cx, cy = 128, 148
	lift = 18 if pose == "hop" else (-6 if pose == "land" else 0)
	squash = 0.86 if pose == "land" else (1.12 if pose == "hop" else 1.0)
	angry = pose == "angry"
	cy -= lift

	# shadow
	sh = canvas(256, 256)
	sd = ImageDraw.Draw(sh)
	sy = 228 if pose != "hop" else 236
	sd.ellipse((70, sy - 10, 186, sy + 16), fill=(20, 24, 32, 90 if pose != "hop" else 50))
	sh = sh.filter(ImageFilter.GaussianBlur(4))
	im = Image.alpha_composite(im, sh)
	d = ImageDraw.Draw(im)

	# tail feathers
	tail_col = (232, 86, 64, 255) if angry else (210, 92, 70, 255)
	for i, (dx, dy, r) in enumerate(((-78, -8, 28), (-92, 10, 24), (-70, 22, 22))):
		col = tail_col if i == 0 else (188, 64, 54, 255)
		disc(d, (cx + dx, cy + dy * squash), r, col)
		disc(d, (cx + dx + 6, cy + dy * squash - 4), r * 0.55, (252, 180, 90, 180))

	# body
	bw, bh = 78, 62 * squash
	d.ellipse((cx - bw, cy - bh, cx + bw - 8, cy + bh + 8), fill=NAVY)
	d.ellipse((cx - bw + 4, cy - bh + 4, cx + bw - 12, cy + bh + 4), fill=BODY)
	d.ellipse((cx - 30, cy - 18, cx + 40, cy + 36), fill=CREAM)
	# wing
	wing_y = cy + (8 if pose == "hop" else 18)
	d.ellipse((cx - 8, wing_y - 28, cx + 70, wing_y + 22), fill=(232, 210, 176, 255))
	d.ellipse((cx + 8, wing_y - 16, cx + 62, wing_y + 16), fill=(210, 176, 128, 255))
	if pose == "hop":
		d.ellipse((cx + 10, wing_y - 40, cx + 78, wing_y + 4), fill=(232, 210, 176, 255))

	# neck + head
	hx, hy = cx + 52, cy - 52 * squash
	d.ellipse((hx - 22, hy + 8, hx + 10, cy + 8), fill=BODY)
	disc(d, (hx, hy), 36, NAVY)
	disc(d, (hx, hy), 32, BODY)
	# comb
	for px, py, r in ((hx - 6, hy - 34, 10), (hx + 8, hy - 40, 12), (hx + 20, hy - 30, 9)):
		disc(d, (px, py), r, COMB)
	# wattle
	disc(d, (hx + 18, hy + 14), 8, WATTLE)
	# beak
	d.polygon([(hx + 28, hy - 4), (hx + 54, hy + 6), (hx + 28, hy + 14)], fill=BEAK)
	d.polygon([(hx + 28, hy + 6), (hx + 46, hy + 12), (hx + 28, hy + 16)], fill=(196, 110, 32, 255))
	# eye
	ex, ey = hx + 6, hy - 4
	disc(d, (ex, ey), 8, (30, 28, 36, 255))
	disc(d, (ex + 2, ey - 2), 3, CREAM)
	if angry:
		d.polygon([(ex - 12, ey - 14), (ex + 10, ey - 6), (ex - 10, ey - 4)], fill=(40, 32, 40, 255))

	# feet
	fy = cy + 58 * squash
	if pose == "hop":
		fy = cy + 44
	for fx in (cx - 18, cx + 18):
		d.line([(fx, fy - 10), (fx, fy + 10)], fill=FEET, width=6)
		d.polygon([(fx - 14, fy + 12), (fx + 16, fy + 12), (fx, fy + 20)], fill=FEET)

	return im


def chick_frame(i: int) -> Image.Image:
	im = canvas(80, 80)
	d = ImageDraw.Draw(im)
	bob = (-4, 0, -3)[i]
	leg = (6, 0, -6)[i]
	cx, cy = 40, 46 + bob
	d.ellipse((18, 66, 62, 76), fill=(20, 24, 32, 70))
	disc(d, (cx, cy), 18, CHICK)
	disc(d, (cx + 2, cy - 2), 12, (255, 236, 140, 255))
	# wing
	d.ellipse((cx - 4, cy - 2, cx + 22, cy + 12), fill=(240, 180, 48, 255))
	# head
	disc(d, (cx + 10, cy - 12), 12, CHICK)
	d.polygon([(cx + 18, cy - 12), (cx + 32, cy - 8), (cx + 18, cy - 4)], fill=BEAK)
	disc(d, (cx + 8, cy - 14), 3, NAVY)
	# legs
	d.line([(cx - 6, cy + 14), (cx - 6 + leg, cy + 24)], fill=FEET, width=3)
	d.line([(cx + 6, cy + 14), (cx + 6 - leg, cy + 24)], fill=FEET, width=3)
	return im


def egg(stage: int = 0) -> Image.Image:
	im = canvas(64, 80)
	d = ImageDraw.Draw(im)
	d.ellipse((10, 58, 54, 74), fill=(20, 24, 32, 70))
	d.ellipse((8, 8, 56, 72), fill=NAVY)
	shell = EGG
	if stage >= 3:
		shell = (220, 236, 242, 255)
	d.ellipse((10, 10, 54, 70), fill=shell)
	d.ellipse((18, 16, 40, 36), fill=(255, 252, 240, 160))
	d.ellipse((22, 42, 28, 48), fill=(210, 186, 150, 180))
	d.ellipse((34, 50, 40, 56), fill=(210, 186, 150, 160))
	crack = (40, 52, 70, 220)
	glow = ICE
	if stage >= 1:
		d.line([(28, 18), (24, 32), (30, 44)], fill=crack, width=2)
	if stage >= 2:
		d.line([(36, 20), (40, 34), (34, 50)], fill=crack, width=2)
		d.line([(24, 32), (18, 38)], fill=crack, width=1)
	if stage >= 3:
		d.line([(30, 44), (22, 58)], fill=crack, width=2)
		d.line([(34, 50), (42, 60)], fill=crack, width=2)
		d.ellipse((20, 24, 44, 56), outline=glow, width=1)
	if stage >= 4:
		d.ellipse((14, 14, 50, 66), outline=TEAL, width=2)
		d.ellipse((24, 28, 32, 36), fill=(140, 232, 255, 180))
		d.line([(26, 16), (20, 28), (28, 40), (18, 54), (32, 64)], fill=NAVY, width=2)
	return im


def hop_shadow() -> Image.Image:
	im = canvas(160, 80)
	d = ImageDraw.Draw(im)
	d.ellipse((12, 18, 148, 62), fill=(18, 28, 40, 140))
	d.ellipse((20, 24, 140, 56), outline=TEAL, width=4)
	d.ellipse((28, 28, 132, 52), outline=ICE, width=2)
	return im.filter(ImageFilter.GaussianBlur(1))


def hop_arc() -> Image.Image:
	im = canvas(32, 128)
	d = ImageDraw.Draw(im)
	d.ellipse((6, 4, 26, 124), outline=ICE, width=3)
	d.ellipse((10, 10, 22, 118), outline=TEAL, width=2)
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


def cluck() -> None:
	rate = 22050
	n = int(rate * 0.22)
	out = []
	for i in range(n):
		t = i / rate
		env = math.sin(math.pi * t / 0.22)
		f = 420.0 + 180.0 * math.sin(t * 40)
		s = 0.42 * math.sin(2 * math.pi * f * t)
		s += 0.12 * math.sin(2 * math.pi * f * 2.1 * t)
		out.append(s * env)
	write_wav("audio/sfx/chicken_cluck.wav", out)


def hop_sfx() -> None:
	rate = 22050
	n = int(rate * 0.28)
	out = []
	for i in range(n):
		t = i / rate
		whoosh = 0.22 * math.sin(2 * math.pi * (180 + 400 * t) * t) * max(0.0, 1.0 - t / 0.16)
		thud = 0.0
		if t > 0.16:
			u = (t - 0.16) / 0.12
			thud = 0.45 * math.sin(2 * math.pi * 90 * t) * (1.0 - u) * math.exp(-u * 6)
		out.append(whoosh + thud)
	write_wav("audio/sfx/chicken_hop.wav", out)


def hatch() -> None:
	rate = 22050
	n = int(rate * 0.2)
	out = []
	for i in range(n):
		t = i / rate
		env = math.exp(-t * 14)
		s = 0.4 * (1 if (i * 17) % 5 < 2 else -1) * env
		s += 0.18 * math.sin(2 * math.pi * 1500 * t) * env
		out.append(s)
	write_wav("audio/sfx/egg_hatch.wav", out)


def buff_hum() -> None:
	rate = 22050
	n = int(rate * 0.18)
	out = []
	for i in range(n):
		t = i / rate
		env = math.sin(math.pi * t / 0.18)
		s = 0.16 * math.sin(2 * math.pi * 520 * t)
		s += 0.08 * math.sin(2 * math.pi * 1040 * t)
		out.append(s * env)
	write_wav("audio/sfx/buff_channel.wav", out)


def buff_pop() -> None:
	rate = 22050
	n = int(rate * 0.22)
	out = []
	for i in range(n):
		t = i / rate
		env = math.exp(-t * 10)
		s = 0.32 * math.sin(2 * math.pi * 880 * t)
		s += 0.18 * math.sin(2 * math.pi * 1320 * t)
		s += 0.1 * math.sin(2 * math.pi * 1760 * t) * math.exp(-t * 16)
		out.append(s * env)
	write_wav("audio/sfx/buff_complete.wav", out)


def main() -> None:
	save(hen("idle"), "art/characters/chicken/idle.png")
	save(hen("hop"), "art/characters/chicken/hop.png")
	save(hen("land"), "art/characters/chicken/land.png")
	save(hen("angry"), "art/characters/chicken/angry.png")
	for i in range(3):
		save(chick_frame(i), f"art/characters/chick/run_{i}.png")
	save(egg(0), "art/characters/chicken/egg.png")
	for i in range(1, 5):
		save(egg(i), f"art/characters/chicken/egg_crack_{i}.png")
	save(hop_shadow(), "art/vfx/hop_shadow.png")
	save(hop_arc(), "art/vfx/hop_arc.png")
	cluck()
	hop_sfx()
	hatch()
	buff_hum()
	buff_pop()


if __name__ == "__main__":
	main()
