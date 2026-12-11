#!/usr/bin/env python3
"""SFX + pod sprites for grenade / disc / zapper charge."""
from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
RATE = 22050


def write_wav(rel: str, samples: list[float]) -> None:
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples)
        w.writeframes(frames)
    print("wrote", path)


def tone(freq: float, dur: float, amp: float = 0.18, decay: bool = True) -> list[float]:
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        env = math.exp(-t * (8.0 if decay else 2.0))
        out.append(math.sin(2 * math.pi * freq * t) * amp * env)
    return out


def noise(dur: float, amp: float = 0.12) -> list[float]:
    n = int(RATE * dur)
    seed = 12345
    out = []
    for i in range(n):
        seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
        v = (seed / 0x7FFFFFFF) * 2.0 - 1.0
        env = math.exp(-i / max(1, n * 0.45))
        out.append(v * amp * env)
    return out


def mix(*parts: list[float]) -> list[float]:
    n = max(len(p) for p in parts)
    out = [0.0] * n
    for p in parts:
        for i, s in enumerate(p):
            out[i] += s
    peak = max(0.001, max(abs(s) for s in out))
    if peak > 0.95:
        out = [s * 0.95 / peak for s in out]
    return out


def pad(img_size: int, color: tuple[int, int, int, int], ring: tuple[int, int, int, int]) -> Image.Image:
    im = Image.new("RGBA", (img_size, img_size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    m = img_size // 2
    d.ellipse((4, 4, img_size - 5, img_size - 5), fill=color)
    d.ellipse((m - 8, 6, m + 8, 22), fill=ring)
    return im.filter(ImageFilter.GaussianBlur(0.4))


def disc_pod() -> Image.Image:
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((2, 2, 29, 29), fill=(244, 143, 177, 230))
    d.ellipse((10, 10, 21, 21), fill=(255, 220, 235, 220))
    d.arc((4, 4, 27, 27), 20, 220, fill=(255, 255, 255, 160), width=2)
    return im


def main() -> None:
    (ROOT / "art/fx").mkdir(parents=True, exist_ok=True)
    pad(32, (239, 118, 94, 230), (255, 220, 180, 255)).save(ROOT / "art/fx/grenade_pod.png")
    disc_pod().save(ROOT / "art/fx/disc_pod.png")
    print("wrote pods")

    write_wav("audio/sfx/zap_charge.wav", mix(tone(740, 0.18, 0.08), tone(1480, 0.18, 0.04, True)))
    write_wav("audio/sfx/grenade_thump.wav", mix(tone(90, 0.12, 0.22), noise(0.1, 0.08)))
    write_wav("audio/sfx/grenade_boom.wav", mix(tone(70, 0.28, 0.28), tone(180, 0.18, 0.12), noise(0.22, 0.16)))
    write_wav("audio/sfx/disc_throw.wav", mix(tone(420, 0.14, 0.1), tone(880, 0.1, 0.05)))
    write_wav("audio/sfx/disc_hit.wav", mix(tone(980, 0.08, 0.08), noise(0.06, 0.05)))


if __name__ == "__main__":
    main()
