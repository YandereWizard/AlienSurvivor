#!/usr/bin/env python3
"""Cut three cartoon bubble-pop styles from CC0 recordings.

Sources are EZduzziteh's CC0 pops on OpenGameArt (see audio/td/CREDITS.md).
This script only writes pop_a/b/c variants. It does not touch turret wavs.

    python3 tools/gen_td_sfx.py

Style A is the bright plip the game plays. Switch styles in TdAudio.POP_STYLE.
"""

from __future__ import annotations

import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "tools" / "cc0_pops"
OUT = ROOT / "audio" / "td"
RATE = 44100
PEAK = 10 ** (-3.0 / 20.0)
# Must match TdAudio. Playback gain, not the file peak.
POP_DB = -14.0
POP_DUCK = -1.5
POP_CAP = 10
PITCH_JITTER = 0.06
TIER_PITCH = (1.04, 1.00, 0.96, 0.92)
VARIANTS = (0.97, 1.00, 1.045, 1.09)

# A bright rising plip, B round lower bloop, C the same family with a sharper click.
STYLES = {
    "a": SRC / "ezduzziteh_pop2_plip.wav",
    "b": SRC / "ezduzziteh_pop4_bloop.wav",
    "c": SRC / "ezduzziteh_pop1_snap.wav",
}


def read_mono(path: Path) -> np.ndarray:
    with wave.open(str(path), "rb") as handle:
        channels = handle.getnchannels()
        rate = handle.getframerate()
        width = handle.getsampwidth()
        frames = handle.readframes(handle.getnframes())
    if width != 2 or rate != RATE:
        raise SystemExit(f"{path} must be 16-bit {RATE} Hz")
    audio = np.frombuffer(frames, dtype=np.int16).astype(np.float64) / 32768.0
    if channels == 2:
        audio = audio.reshape(-1, 2).mean(axis=1)
    elif channels != 1:
        raise SystemExit(f"{path} has {channels} channels")
    return audio


def trim(audio: np.ndarray) -> np.ndarray:
    peak = float(np.max(np.abs(audio)))
    if peak < 1e-4:
        raise SystemExit("source is silent")
    on = np.where(np.abs(audio) > peak * 0.02)[0]
    start = max(0, int(on[0]) - int(0.002 * RATE))
    end = min(len(audio), int(on[-1]) + int(0.008 * RATE))
    return audio[start:end]


def pitch_shift(audio: np.ndarray, pitch: float) -> np.ndarray:
    if abs(pitch - 1.0) < 1e-4:
        return audio.copy()
    length = max(8, int(round(len(audio) / pitch)))
    src = np.linspace(0.0, len(audio) - 1.0, length)
    return np.interp(src, np.arange(len(audio)), audio)


def finish(audio: np.ndarray) -> np.ndarray:
    audio = np.asarray(audio, dtype=np.float64)
    audio = audio - float(np.mean(audio))
    fade_in = int(0.0006 * RATE)
    fade_out = int(0.006 * RATE)
    audio[:fade_in] *= np.linspace(0.0, 1.0, fade_in)
    audio[-fade_out:] *= np.linspace(1.0, 0.0, fade_out)
    audio[0] = 0.0
    audio[-1] = 0.0
    peak = float(np.max(np.abs(audio)))
    audio *= PEAK / peak
    return audio


def write_wav(path: Path, audio: np.ndarray) -> None:
    pcm = np.clip(np.rint(audio * 32767.0), -32767, 32767).astype(np.int16)
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(pcm.tobytes())


def render_variants() -> dict[str, list[np.ndarray]]:
    rendered: dict[str, list[np.ndarray]] = {}
    for style, path in STYLES.items():
        base = trim(read_mono(path))
        takes = []
        for index, pitch in enumerate(VARIANTS):
            audio = finish(pitch_shift(base, pitch))
            write_wav(OUT / f"pop_{style}_{index}.wav", audio)
            takes.append(audio)
        rendered[style] = takes
    return rendered


# Strawberry, blueberry, lime, lemon, grape. Matches TdAudio.FRUIT_PITCH.
CHAIN = (
    ("a", 1.06),
    ("a", 1.02),
    ("a", 0.98),
    ("c", 0.94),
    ("c", 0.90),
)


def mix_burst(rendered: dict[str, list[np.ndarray]], rng: np.random.Generator) -> np.ndarray:
    """Twenty mixed pop attempts. Ten pass the 80 ms voice cap."""
    styles = ("a", "c")
    longest = max(len(take) for takes in rendered.values() for take in takes)
    span = int(0.08 * RATE) + int(longest * 1.2)
    mix = np.zeros(span)
    for i in range(POP_CAP):
        style = styles[int(rng.integers(0, len(styles)))]
        takes = rendered[style]
        take = takes[int(rng.integers(0, len(takes)))]
        base = CHAIN[int(rng.integers(0, len(CHAIN)))][1]
        pitch = base * float(rng.uniform(1.0 - PITCH_JITTER, 1.0 + PITCH_JITTER))
        voiced = pitch_shift(take, pitch)
        gain = 10 ** ((POP_DB + POP_DUCK * i) / 20.0)
        at = int(rng.integers(0, int(0.08 * RATE)))
        mix[at : at + len(voiced)] += voiced * gain
    return mix


def write_preview(rendered: dict[str, list[np.ndarray]]) -> Path:
    rng = np.random.default_rng(9)
    gap = int(0.20 * RATE)
    breath = int(0.45 * RATE)
    chunks: list[np.ndarray] = [np.zeros(int(0.06 * RATE))]
    for style, pitch in CHAIN:
        take = rendered[style][1]
        chunks.append(pitch_shift(take, pitch))
        chunks.append(np.zeros(gap))
    chunks.append(np.zeros(breath))
    chunks.append(mix_burst(rendered, rng))
    chunks.append(np.zeros(int(0.1 * RATE)))
    preview = np.concatenate(chunks)
    # The montage is a listening artifact, not a game asset.
    dest = Path("/opt/cursor/artifacts/td_pop_preview.wav")
    dest.parent.mkdir(parents=True, exist_ok=True)
    # Leave a little headroom: the burst is already ducked.
    peak = float(np.max(np.abs(preview)))
    if peak > 0.98:
        preview *= 0.98 / peak
    write_wav(dest, preview)
    return dest


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rendered = render_variants()
    preview = write_preview(rendered)
    print(f"wrote 12 pops under {OUT}")
    print(f"preview {preview} ({sum(len(v) for takes in rendered.values() for v in takes) / RATE:.2f}s of dry pops)")


if __name__ == "__main__":
    main()
