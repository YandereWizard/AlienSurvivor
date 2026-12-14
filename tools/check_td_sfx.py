#!/usr/bin/env python3
"""Listen-check the synthesized TD wavs: no clipping, no end clicks, pops differ by tier."""

from __future__ import annotations

import sys
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
TD = ROOT / "audio" / "td"
RATE = 44100


def load(name: str) -> np.ndarray:
    with wave.open(str(TD / name), "rb") as handle:
        assert handle.getnchannels() == 1
        assert handle.getframerate() == RATE
        assert handle.getsampwidth() == 2
        frames = handle.readframes(handle.getnframes())
    return np.frombuffer(frames, dtype=np.int16).astype(np.float64) / 32768.0


def body_hz(samples: np.ndarray) -> float:
    chunk = samples[int(0.012 * RATE) : int(0.05 * RATE)]
    if len(chunk) < 32:
        return 0.0
    window = chunk * np.hanning(len(chunk))
    spec = np.abs(np.fft.rfft(window))
    freqs = np.fft.rfftfreq(len(chunk), 1.0 / RATE)
    mask = (freqs > 60.0) & (freqs < 1400.0)
    if not np.any(mask):
        return 0.0
    return float(freqs[mask][int(np.argmax(spec[mask]))])


def centroid(samples: np.ndarray) -> float:
    if len(samples) < 32:
        return 0.0
    window = samples * np.hanning(len(samples))
    spec = np.abs(np.fft.rfft(window))
    freqs = np.fft.rfftfreq(len(samples), 1.0 / RATE)
    total = float(np.sum(spec))
    if total < 1e-8:
        return 0.0
    return float(np.sum(freqs * spec) / total)


def check_file(name: str, errors: list[str]) -> np.ndarray:
    audio = load(name)
    peak = float(np.max(np.abs(audio)))
    if peak > 0.90:
        errors.append(f"{name} peaks at {peak:.3f} (clip risk)")
    if peak < 0.70:
        errors.append(f"{name} peaks at {peak:.3f} (too quiet)")
    if abs(float(audio[0])) > 1e-4 or abs(float(audio[-1])) > 1e-4:
        errors.append(f"{name} does not start and end at silence")
    # A one-sample jump out of silence is a click. High partials later in the
    # transient are allowed; those steps are the pop, not a broken edge.
    if abs(float(audio[1])) > 0.05 or abs(float(audio[2])) > 0.09:
        errors.append(f"{name} opens with a click ({audio[1]:.3f}, {audio[2]:.3f})")
    if abs(float(audio[-2])) > 0.05 or abs(float(audio[-3])) > 0.09:
        errors.append(f"{name} ends with a click ({audio[-2]:.3f}, {audio[-3]:.3f})")
    if abs(float(np.mean(audio))) > 0.02:
        errors.append(f"{name} has DC offset {np.mean(audio):.4f}")
    return audio


def main() -> None:
    errors: list[str] = []
    names = sorted(p.name for p in TD.glob("*.wav"))
    if len(names) < 16:
        errors.append(f"expected TD wavs in {TD}, found {len(names)}")
    pops = {}
    for name in names:
        audio = check_file(name, errors)
        if name.startswith("pop_"):
            pops[name] = audio
    for tier, longer in (("s", "m"), ("m", "b"), ("b", "t")):
        a = pops[f"pop_{tier}_0.wav"]
        b = pops[f"pop_{longer}_0.wav"]
        # Active length: samples above -40 dB-ish.
        def active(x: np.ndarray) -> int:
            return int(np.count_nonzero(np.abs(x) > 0.02))
        if active(b) <= active(a):
            errors.append(f"pop_{longer} should last longer than pop_{tier}")
        if body_hz(b) >= body_hz(a) - 15.0:
            errors.append(f"pop_{longer} body {body_hz(b):.0f} Hz is not lower than pop_{tier} {body_hz(a):.0f} Hz")
    small = pops["pop_s_0.wav"]
    click = small[int(0.002 * RATE) : int(0.008 * RATE)]
    if centroid(click) < 900.0:
        errors.append(f"pop click is not bright (centroid {centroid(click):.0f} Hz)")
    # Variants must not be the same recording.
    if np.allclose(pops["pop_s_0.wav"], pops["pop_s_1.wav"]):
        errors.append("pop variants are identical")
    # Five ducked pops should still fit under full scale.
    mix = np.zeros(int(0.2 * RATE))
    # Mirrors TdAudio.play_pop: -8 dB, then -4 dB per voice already in the window, extra -4 dB from the third.
    gains = []
    for i in range(5):
        duck = -4.0 * i
        if i >= 3:
            duck -= 4.0
        gains.append(10 ** ((-8.0 + duck) / 20.0))
    for i, gain in enumerate(gains):
        clip = pops[f"pop_m_{i % 4}.wav"]
        mix[: len(clip)] += clip * gain
    if float(np.max(np.abs(mix))) > 0.98:
        errors.append(f"ducked pop stack peaks at {np.max(np.abs(mix)):.3f}")
    if errors:
        print("TD_SFX FAIL")
        for err in errors:
            print(" -", err)
        sys.exit(1)
    print(f"TD_SFX PASS  {len(names)} files, ducked stack peak {np.max(np.abs(mix)):.3f}")


if __name__ == "__main__":
    main()
