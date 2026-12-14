#!/usr/bin/env python3
"""Listen-check TD wavs. Turrets stay the original one-shots. Pops are one cartoon family."""

from __future__ import annotations

import sys
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
TD = ROOT / "audio" / "td"
RATE = 44100
# Mirrors TdAudio.play_pop.
POP_DB = -14.0
POP_DUCK = -1.5
POP_CAP = 10


def load(name: str) -> np.ndarray:
    with wave.open(str(TD / name), "rb") as handle:
        assert handle.getnchannels() == 1, name
        assert handle.getframerate() == RATE, name
        assert handle.getsampwidth() == 2, name
        frames = handle.readframes(handle.getnframes())
    return np.frombuffer(frames, dtype=np.int16).astype(np.float64) / 32768.0


def check_file(name: str, audio: np.ndarray, errors: list[str]) -> None:
    peak = float(np.max(np.abs(audio)))
    if peak > 0.90:
        errors.append(f"{name} peaks at {peak:.3f} (clip risk)")
    if peak < 0.70:
        errors.append(f"{name} peaks at {peak:.3f} (too quiet)")
    if abs(float(audio[0])) > 1e-4 or abs(float(audio[-1])) > 1e-4:
        errors.append(f"{name} does not start and end at silence")
    if abs(float(audio[1])) > 0.05 or abs(float(audio[2])) > 0.09:
        errors.append(f"{name} opens with a click ({audio[1]:.3f}, {audio[2]:.3f})")
    if abs(float(audio[-2])) > 0.05 or abs(float(audio[-3])) > 0.09:
        errors.append(f"{name} ends with a click ({audio[-2]:.3f}, {audio[-3]:.3f})")
    if abs(float(np.mean(audio))) > 0.02:
        errors.append(f"{name} has DC offset {np.mean(audio):.4f}")


def active_ms(audio: np.ndarray) -> float:
    on = np.where(np.abs(audio) > 0.02)[0]
    if len(on) == 0:
        return 0.0
    return (int(on[-1]) - int(on[0])) / RATE * 1000.0


def main() -> None:
    errors: list[str] = []
    names = sorted(p.name for p in TD.glob("*.wav"))
    if len(names) < 16:
        errors.append(f"expected TD wavs in {TD}, found {len(names)}")
    loaded: dict[str, np.ndarray] = {}
    for name in names:
        audio = load(name)
        check_file(name, audio, errors)
        loaded[name] = audio
    pops: dict[str, np.ndarray] = {}
    for style in ("a", "b", "c"):
        for variant in range(4):
            name = f"pop_{style}_{variant}.wav"
            if name not in loaded:
                errors.append(f"missing {name}")
                continue
            audio = loaded[name]
            pops[name] = audio
            ms = len(audio) / RATE * 1000.0
            if ms < 35.0 or ms > 100.0:
                errors.append(f"{name} is {ms:.0f} ms (want 35-100)")
            if active_ms(audio) < 25.0:
                errors.append(f"{name} has almost no body")
        a = pops.get(f"pop_{style}_0.wav")
        b = pops.get(f"pop_{style}_1.wav")
        if a is not None and b is not None and a.shape == b.shape and np.allclose(a, b):
            errors.append(f"pop_{style} variants are identical")
    for banned in ("pop_s_0.wav", "pop_strawberry_0.wav", "tower_gun_1.wav", "tower_gun_up.wav", "tower_flame_loop.wav"):
        if banned in loaded:
            errors.append(f"{banned} should not be in this pass")
    if "pop_a_0.wav" in pops:
        mix = np.zeros(int(0.2 * RATE))
        for i in range(POP_CAP):
            clip = pops[f"pop_a_{i % 4}.wav"]
            gain = 10 ** ((POP_DB + POP_DUCK * i) / 20.0)
            mix[: len(clip)] += clip * gain
        peak = float(np.max(np.abs(mix)))
        if peak > 0.98:
            errors.append(f"ducked pop stack peaks at {peak:.3f}")
    else:
        peak = 0.0
    lines = [
        "# Cartoon bubble pops",
        "",
        "Peak target is -3 dBFS. Playback sits at -14 dB, then -1.5 dB per voice already in the 80 ms window, so a burst stays under the turret one-shots.",
        "",
        "| file | ms | peak dBFS | RMS dBFS | DC | edges |",
        "|---|---:|---:|---:|---:|---|",
    ]
    for name in sorted(pops):
        audio = pops[name]
        peak_db = 20.0 * np.log10(max(float(np.max(np.abs(audio))), 1e-9))
        rms_db = 20.0 * np.log10(max(float(np.sqrt(np.mean(audio * audio))), 1e-9))
        lines.append(
            f"| {name} | {len(audio) / RATE * 1000.0:.0f} | {peak_db:.2f} | {rms_db:.1f} | {float(np.mean(audio)):.5f} | faded |"
        )
    table = "\n".join(lines) + "\n"
    (ROOT / "tools" / "td_sfx_analysis.md").write_text(table)
    artifact = Path("/opt/cursor/artifacts/td_sfx_analysis.md")
    artifact.parent.mkdir(parents=True, exist_ok=True)
    artifact.write_text(table)
    if errors:
        print("TD_SFX FAIL")
        for err in errors:
            print(" -", err)
        sys.exit(1)
    print(f"TD_SFX PASS  {len(names)} files, ducked stack peak {peak:.3f}")
    print(table)


if __name__ == "__main__":
    main()
