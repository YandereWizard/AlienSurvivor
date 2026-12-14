#!/usr/bin/env python3
"""Listen-check the synthesized TD wavs and write a loudness table plus a preview montage.

Peaks sit around -3 dBFS, pops stay under 200 ms, fruit tiers fall in pitch,
and a flamethrower loop joins without a click. The montage is all pops, then
all turret shots, written for listening:

    /opt/cursor/artifacts/td_sfx_preview.wav
"""

from __future__ import annotations

import sys
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
TD = ROOT / "audio" / "td"
RATE = 44100
ARTIFACTS = Path("/opt/cursor/artifacts")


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


def low_energy(samples: np.ndarray, hz: float = 300.0) -> float:
    spec = np.abs(np.fft.rfft(samples * np.hanning(len(samples)))) ** 2
    freqs = np.fft.rfftfreq(len(samples), 1.0 / RATE)
    total = float(np.sum(spec)) + 1e-12
    return float(np.sum(spec[freqs < hz]) / total)


def highpass(samples: np.ndarray, cutoff: float) -> np.ndarray:
    dt = 1.0 / RATE
    rc = 1.0 / (2.0 * np.pi * cutoff)
    alpha = rc / (rc + dt)
    out = np.empty_like(samples)
    prev_y = 0.0
    prev_x = 0.0
    for i, x in enumerate(samples):
        prev_y = alpha * (prev_y + float(x) - prev_x)
        prev_x = float(x)
        out[i] = prev_y
    return out


def lufs_estimate(samples: np.ndarray) -> float:
    """Ungated mono K-weighting approximation (highpass plus a high shelf)."""
    y = highpass(samples, 80.0)
    bright = highpass(y, 1500.0)
    y = y + bright * 0.45
    mean_sq = float(np.mean(y * y)) + 1e-12
    return -0.691 + 10.0 * np.log10(mean_sq)


def db(value: float) -> float:
    return 20.0 * np.log10(max(value, 1e-12))


def check_file(name: str, audio: np.ndarray, errors: list[str]) -> None:
    peak = float(np.max(np.abs(audio)))
    if peak > 0.90:
        errors.append(f"{name} peaks at {peak:.3f} (clip risk)")
    if peak < 0.70:
        errors.append(f"{name} peaks at {peak:.3f} (too quiet)")
    peak_db = db(peak)
    if abs(peak_db - (-3.0)) > 0.45:
        errors.append(f"{name} peak {peak_db:.2f} dBFS is not around -3")
    if abs(float(np.mean(audio))) > 0.02:
        errors.append(f"{name} has DC offset {np.mean(audio):.4f}")
    if "loop" in name:
        joint = abs(float(audio[0] - audio[-1]))
        med = float(np.median(np.abs(np.diff(audio)))) + 1e-9
        if joint > max(0.08, med * 4.0):
            errors.append(f"{name} loop joint jumps {joint:.3f} (median step {med:.3f})")
        return
    if abs(float(audio[0])) > 1e-4 or abs(float(audio[-1])) > 1e-4:
        errors.append(f"{name} does not start and end at silence")
    if abs(float(audio[1])) > 0.05 or abs(float(audio[2])) > 0.09:
        errors.append(f"{name} opens with a click ({audio[1]:.3f}, {audio[2]:.3f})")
    if abs(float(audio[-2])) > 0.05 or abs(float(audio[-3])) > 0.09:
        errors.append(f"{name} ends with a click ({audio[-2]:.3f}, {audio[-3]:.3f})")
    if name.startswith("pop_") and len(audio) / RATE >= 0.200:
        errors.append(f"{name} lasts {len(audio) / RATE:.3f}s (pops must be under 200 ms)")


def edges_ok(name: str, audio: np.ndarray) -> str:
    if "loop" in name:
        joint = abs(float(audio[0] - audio[-1]))
        med = float(np.median(np.abs(np.diff(audio)))) + 1e-9
        return "seamless" if joint <= max(0.08, med * 4.0) else "click"
    start = abs(float(audio[0])) <= 1e-4 and abs(float(audio[1])) <= 0.05 and abs(float(audio[2])) <= 0.09
    end = abs(float(audio[-1])) <= 1e-4 and abs(float(audio[-2])) <= 0.05 and abs(float(audio[-3])) <= 0.09
    return "faded" if start and end else "click"


def write_wav(path: Path, samples: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(np.rint(samples * 32767.0), -32767, 32767).astype(np.int16)
    with wave.open(str(path), "w") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(pcm.tobytes())


def family(name: str) -> str:
    stem = name[:-4]
    if stem.endswith("_loop"):
        return stem
    parts = stem.rsplit("_", 1)
    if len(parts) == 2 and parts[1].isdigit():
        return parts[0]
    return stem


def montage(names: list[str]) -> np.ndarray:
    gap = np.zeros(int(0.055 * RATE))
    chunks: list[np.ndarray] = [np.zeros(int(0.04 * RATE))]
    prev = ""
    for name in names:
        fam = family(name)
        if prev and fam != prev:
            chunks.append(np.zeros(int(0.16 * RATE)))
        else:
            chunks.append(gap)
        audio = load(name)
        if "loop" in name:
            audio = audio[: int(0.32 * RATE)]
            fade = int(0.012 * RATE)
            audio[-fade:] *= np.linspace(1.0, 0.0, fade)
        chunks.append(audio)
        prev = fam
    return np.concatenate(chunks)


def pop_sort_key(name: str) -> tuple:
    order = [
        "pop_strawberry",
        "pop_blueberry_split",
        "pop_blueberry",
        "pop_lime_split",
        "pop_lime",
        "pop_lemon_split",
        "pop_lemon",
        "pop_grape_split",
        "pop_grape",
        "pop_s",
        "pop_m",
        "pop_b",
        "pop_t",
        "pop_elite_hit",
        "pop_elite_split",
        "pop_elite",
        "pop_boss_hit",
        "pop_boss",
    ]
    fam = family(name)
    rank = order.index(fam) if fam in order else 50
    variant = 0
    tail = name[:-4].rsplit("_", 1)[-1]
    if tail.isdigit():
        variant = int(tail)
    return (rank, variant, name)


def turret_sort_key(name: str) -> tuple:
    order = [
        "tower_gun",
        "tower_gun_up",
        "tower_cannon",
        "tower_cannon_up",
        "tower_frost",
        "tower_frost_up",
        "tower_tesla",
        "tower_tesla_up",
        "weapon_zap",
        "weapon_zap_up",
        "tower_lance",
        "tower_lance_up",
        "tower_nova",
        "tower_nova_up",
        "weapon_beam",
        "weapon_beam_up",
        "weapon_probe",
        "weapon_probe_up",
        "tower_flame",
        "tower_flame_loop",
        "tower_flame_stop",
        "tower_flame_up",
        "tower_flame_up_loop",
        "tower_flame_up_stop",
    ]
    fam = family(name)
    rank = order.index(fam) if fam in order else 80
    variant = 0
    tail = name[:-4].rsplit("_", 1)[-1]
    if tail.isdigit():
        variant = int(tail)
    return (rank, variant, name)


def write_report(rows: list[tuple[str, np.ndarray]]) -> None:
    lines = [
        "# TD SFX analysis",
        "",
        "Peak target is -3 dBFS. LUFS is an ungated mono estimate (highpass at 80 Hz, a high shelf, then -0.691 + 10 log10 mean square). RMS is full-file.",
        "",
        "| file | ms | peak dBFS | RMS dBFS | LUFS est. | DC | edges |",
        "|---|---:|---:|---:|---:|---:|---|",
    ]
    for name, audio in rows:
        peak = float(np.max(np.abs(audio)))
        rms = float(np.sqrt(np.mean(audio * audio)))
        lines.append(
            "| %s | %d | %.2f | %.1f | %.1f | %.5f | %s |"
            % (name, int(round(len(audio) / RATE * 1000.0)), db(peak), db(rms), lufs_estimate(audio), float(np.mean(audio)), edges_ok(name, audio))
        )
    text = "\n".join(lines) + "\n"
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    (ARTIFACTS / "td_sfx_analysis.md").write_text(text)
    report = ROOT / "tools" / "td_sfx_analysis.md"
    report.write_text(text)
    print(text)


def main() -> None:
    errors: list[str] = []
    names = sorted(p.name for p in TD.glob("*.wav"))
    if len(names) < 16:
        errors.append(f"expected TD wavs in {TD}, found {len(names)}")
    loaded: dict[str, np.ndarray] = {}
    pops: dict[str, np.ndarray] = {}
    for name in names:
        audio = load(name)
        loaded[name] = audio
        check_file(name, audio, errors)
        if name.startswith("pop_"):
            pops[name] = audio
    for tier, longer in (("s", "m"), ("m", "b"), ("b", "t")):
        a = pops[f"pop_{tier}_0.wav"]
        b = pops[f"pop_{longer}_0.wav"]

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
    if np.allclose(pops["pop_s_0.wav"], pops["pop_s_1.wav"]):
        errors.append("pop variants are identical")
    fruits = ["strawberry", "blueberry", "lime", "lemon", "grape"]
    fruit_hz = [body_hz(pops[f"pop_{name}_0.wav"]) for name in fruits]
    for i in range(len(fruits) - 1):
        if fruit_hz[i] <= fruit_hz[i + 1] + 15.0:
            errors.append(
                f"{fruits[i + 1]} body {fruit_hz[i + 1]:.0f} Hz is not lower than {fruits[i]} {fruit_hz[i]:.0f} Hz"
            )
    for name in fruits[1:]:
        split = pops[f"pop_{name}_split_0.wav"]
        final = pops[f"pop_{name}_0.wav"]
        if len(split) >= len(final):
            errors.append(f"{name} split should be shorter than its final pop")
        if body_hz(split) + 8.0 < body_hz(final):
            errors.append(f"{name} split body {body_hz(split):.0f} Hz is not brighter than the final {body_hz(final):.0f} Hz")
    boss = pops["pop_boss_0.wav"]
    grape = pops["pop_grape_0.wav"]
    elite = pops["pop_elite_0.wav"]
    if body_hz(boss) >= body_hz(grape) - 20.0:
        errors.append(f"boss body {body_hz(boss):.0f} Hz is not heavier than grape {body_hz(grape):.0f} Hz")
    if low_energy(boss) <= low_energy(grape):
        errors.append("boss death should carry more low energy than a grape")
    if low_energy(elite) <= low_energy(grape):
        errors.append("elite death should carry more low energy than a grape")
    gun = loaded["tower_gun.wav"]
    cannon = loaded["tower_cannon.wav"]
    frost = loaded["tower_frost.wav"]
    tesla = loaded["tower_tesla.wav"]
    loop = loaded["tower_flame_loop.wav"]
    if len(gun) / RATE >= 0.08:
        errors.append("machine gun tick should stay under 80 ms")
    if len(cannon) / RATE <= 0.14:
        errors.append("cannon should keep a low tail past 140 ms")
    if centroid(cannon) >= centroid(gun):
        errors.append("cannon should sit lower than the machine gun")
    if centroid(frost) <= centroid(cannon) + 500.0:
        errors.append("frost should be brighter than the cannon")
    if centroid(tesla) <= centroid(cannon):
        errors.append("tesla should be brighter than the cannon")
    if len(loop) / RATE < 0.35:
        errors.append("flame loop is too short to read as a whoosh")
    if np.allclose(loaded["tower_gun.wav"], loaded["tower_gun_1.wav"]):
        errors.append("gun variants are identical")
    if np.allclose(loaded["tower_gun.wav"], loaded["tower_gun_up.wav"]):
        errors.append("gun upgrade layer matches the base shot")
    mix = np.zeros(int(0.2 * RATE))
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
    rows = [(name, loaded[name]) for name in names]
    write_report(rows)
    pop_names = sorted((n for n in names if n.startswith("pop_")), key=pop_sort_key)
    turret_names = sorted(
        (n for n in names if n.startswith("tower_") or n.startswith("weapon_")),
        key=turret_sort_key,
    )
    preview = np.concatenate([montage(pop_names), np.zeros(int(0.55 * RATE)), montage(turret_names)])
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    preview_path = ARTIFACTS / "td_sfx_preview.wav"
    write_wav(preview_path, preview)
    if errors:
        print("TD_SFX FAIL")
        for err in errors:
            print(" -", err)
        sys.exit(1)
    print(
        f"TD_SFX PASS  {len(names)} files, ducked stack peak {np.max(np.abs(mix)):.3f}, preview {preview_path} ({len(preview) / RATE:.1f}s)"
    )


if __name__ == "__main__":
    main()
