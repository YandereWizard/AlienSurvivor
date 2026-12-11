#!/usr/bin/env python3
"""Offline synth for Juice Bubble pops: cute, short, not harsh.

Writes:
  audio/sfx/juice_pop.wav      — shared base pop (strawberry / blueberry / lime)
  audio/sfx/juice_fizz.wav     — citrus squirt layered on lemon (+ grapes)
  audio/sfx/juice_cluster.wav  — grape-bunch multi-pop + juicy splat (outer layer)
"""
from __future__ import annotations

import math
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
RATE = 44100


def write_wav(rel: str, samples: np.ndarray, rate: int = RATE) -> None:
    samples = np.clip(samples, -1.0, 1.0)
    pcm = (samples * 32767.0).astype(np.int16)
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    import wave

    with wave.open(str(path), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(pcm.tobytes())
    print("wrote", path, f"{len(samples) / rate * 1000:.0f}ms")


def env(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    e = np.zeros(n)
    na, nd, nr = int(n * a), int(n * d), int(n * r)
    ns = max(n - na - nd - nr, 1)
    if na:
        e[:na] = np.linspace(0.0, 1.0, na, endpoint=False)
    e[na : na + nd] = np.linspace(1.0, s, max(nd, 1), endpoint=False)
    e[na + nd : na + nd + ns] = s
    if nr:
        e[-nr:] = np.linspace(e[-nr] if nr else s, 0.0, nr)
    return e


def tone(freq: float, dur: float, kind: str = "sine") -> np.ndarray:
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    if kind == "sine":
        return np.sin(2 * np.pi * freq * t)
    if kind == "tri":
        return 2.0 * np.abs(2.0 * ((t * freq) % 1.0) - 1.0) - 1.0
    if kind == "square":
        return np.sign(np.sin(2 * np.pi * freq * t))
    return 2.0 * ((t * freq) % 1.0) - 1.0


def sweep(f0: float, f1: float, dur: float) -> np.ndarray:
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    # instantaneous phase of a linear chirp
    k = (f1 - f0) / max(dur, 1e-6)
    phase = 2 * np.pi * (f0 * t + 0.5 * k * t * t)
    return np.sin(phase)


def noise(n: int, rng: np.random.Generator) -> np.ndarray:
    return rng.uniform(-1.0, 1.0, n)


def lowpass(x: np.ndarray, alpha: float) -> np.ndarray:
    y = np.zeros_like(x)
    acc = 0.0
    a = max(0.0, min(1.0, alpha))
    for i, v in enumerate(x):
        acc = acc + a * (v - acc)
        y[i] = acc
    return y


def highpass(x: np.ndarray, alpha: float) -> np.ndarray:
    return x - lowpass(x, alpha)


def pad_to(a: np.ndarray, n: int) -> np.ndarray:
    if len(a) >= n:
        return a[:n]
    out = np.zeros(n)
    out[: len(a)] = a
    return out


def mix_at(base: np.ndarray, part: np.ndarray, at: int, gain: float) -> None:
    end = min(len(base), at + len(part))
    n = end - at
    if n <= 0:
        return
    base[at:end] += part[:n] * gain


def juice_pop(rng: np.random.Generator) -> np.ndarray:
    """Soft soap-pop: down-sweep sine + tiny body thump. ~180ms."""
    n = int(0.18 * RATE)
    out = np.zeros(n)
    pop = sweep(920.0, 280.0, 0.09) * env(int(0.09 * RATE), 0.02, 0.18, 0.35, 0.55)
    mix_at(out, pop, 0, 0.55)
    ping = tone(1480.0, 0.05, "sine") * env(int(0.05 * RATE), 0.04, 0.2, 0.2, 0.7)
    mix_at(out, ping, int(0.008 * RATE), 0.18)
    thump = tone(140.0, 0.07, "sine") * env(int(0.07 * RATE), 0.02, 0.25, 0.2, 0.6)
    mix_at(out, thump, 0, 0.22)
    air = highpass(noise(int(0.06 * RATE), rng), 0.18) * env(int(0.06 * RATE), 0.01, 0.2, 0.25, 0.7)
    mix_at(out, lowpass(air, 0.35), 0, 0.08)
    return out


def juice_fizz(rng: np.random.Generator) -> np.ndarray:
    """Citrus squirt / fizz. ~160ms, sits above the base pop."""
    n = int(0.16 * RATE)
    out = np.zeros(n)
    squirt = sweep(2400.0, 1100.0, 0.07) * env(int(0.07 * RATE), 0.03, 0.2, 0.3, 0.6)
    mix_at(out, squirt, 0, 0.28)
    hiss = highpass(noise(int(0.12 * RATE), rng), 0.45) * env(int(0.12 * RATE), 0.02, 0.15, 0.4, 0.55)
    mix_at(out, hiss, int(0.01 * RATE), 0.12)
    # tiny sparkle ticks
    for k, f in enumerate((3100.0, 2650.0, 3400.0)):
        tick = tone(f, 0.03, "sine") * env(int(0.03 * RATE), 0.05, 0.3, 0.15, 0.6)
        mix_at(out, tick, int((0.02 + k * 0.018) * RATE), 0.10)
    return out


def juice_cluster(rng: np.random.Generator) -> np.ndarray:
    """Grape bunch: juicy splat bed + a rapid cluster of tiny pops. ~240ms."""
    n = int(0.24 * RATE)
    out = np.zeros(n)
    body = sweep(200.0, 78.0, 0.10) * env(int(0.10 * RATE), 0.04, 0.22, 0.4, 0.5)
    mix_at(out, body, 0, 0.34)
    wet = lowpass(noise(int(0.14 * RATE), rng), 0.24) * env(int(0.14 * RATE), 0.03, 0.2, 0.35, 0.55)
    mix_at(out, wet, int(0.008 * RATE), 0.16)
    pops = (
        (1180.0, 540.0, 0.000, 0.24),
        (1340.0, 620.0, 0.016, 0.22),
        (1020.0, 460.0, 0.030, 0.20),
        (1420.0, 700.0, 0.046, 0.18),
        (1100.0, 500.0, 0.060, 0.17),
        (1260.0, 580.0, 0.078, 0.16),
        (940.0, 420.0, 0.096, 0.15),
        (1300.0, 560.0, 0.114, 0.12),
    )
    for f0, f1, t0, gain in pops:
        dur = 0.042
        pop = sweep(f0, f1, dur) * env(int(dur * RATE), 0.04, 0.22, 0.22, 0.58)
        mix_at(out, pop, int(t0 * RATE), gain)
    return out


def main() -> None:
    rng = np.random.default_rng(9)
    write_wav("audio/sfx/juice_pop.wav", juice_pop(rng))
    write_wav("audio/sfx/juice_fizz.wav", juice_fizz(rng))
    write_wav("audio/sfx/juice_cluster.wav", juice_cluster(rng))


if __name__ == "__main__":
    main()
