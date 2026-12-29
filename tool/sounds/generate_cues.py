"""Synthesises the cue sounds in assets/sounds/.

Not run by the build. Rerun by hand when the sounds change:

    python -P tool/sounds/generate_cues.py assets/sounds        # the app's set
    python -P tool/sounds/generate_cues.py out --set all --mp3  # to compare

Needs numpy and ffmpeg (on the PATH). Everything is computed here, so the
sounds carry no third-party licence; the files in assets/sounds are part of
eisn. under the licence of the repository.

Three instruments play the same small tunes:

- felt:  a soft electric piano, round and warm
- wood:  a marimba, short and clear
- glass: a kalimba, pure and with a short ring. The app uses this one, the
  owner chose it (2026-12-29).

All tunes use one chord (C, E, G with an added B and D at the top), so any
two that follow each other fit together. The notes sit between C5 and D6:
low enough to be soft, high enough for a phone speaker, which plays little
below 400 Hz. A short room (stereo, about one second) takes the dryness off.
"""

import argparse
import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 44100
PEAK = 0.7  # about -3 dBFS

G4, C5, E5, G5 = 392.00, 523.25, 659.26, 783.99
B5, C6, D6 = 987.77, 1046.50, 1174.66


def _time(length: float) -> np.ndarray:
    return np.arange(int(RATE * length)) / RATE


def _edges(t: np.ndarray, attack: float) -> np.ndarray:
    """A rounded start and a fade at the very end, so nothing clicks."""
    start = 0.5 - 0.5 * np.cos(np.pi * np.minimum(1.0, t / attack))
    end = np.minimum(1.0, (t[-1] - t) / 0.08)
    return start * end


def felt(freq: float, ring: float) -> np.ndarray:
    t = _time(ring * 3)
    index = 1.1 * np.exp(-t / (ring * 0.25)) + 0.15
    body = np.sin(2 * np.pi * freq * t + index * np.sin(2 * np.pi * freq * t))
    warm = 0.35 * np.sin(2 * np.pi * freq * 2.001 * t) * np.exp(-t / (ring * 0.4))
    return (body + warm) * np.exp(-t / (ring * 0.75)) * _edges(t, 0.010)


def wood(freq: float, ring: float) -> np.ndarray:
    t = _time(ring * 2.5)
    out = np.sin(2 * np.pi * freq * t) * np.exp(-t / (ring * 0.45))
    out += 0.28 * np.sin(2 * np.pi * freq * 3.98 * t) * np.exp(-t / 0.06)
    out += 0.05 * np.sin(2 * np.pi * freq * 9.2 * t) * np.exp(-t / 0.018)
    out += 0.18 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t / (ring * 0.2))
    return out * _edges(t, 0.004)


def glass(freq: float, ring: float) -> np.ndarray:
    ring *= 0.5  # pure, but gone before the next step
    t = _time(ring * 3.5)
    out = np.sin(2 * np.pi * freq * t) * np.exp(-t / (ring * 0.9))
    # Two strings a hair apart: a slow shimmer instead of a flat tone.
    out += 0.5 * np.sin(2 * np.pi * freq * 1.0025 * t) * np.exp(-t / (ring * 0.9))
    out += 0.22 * np.sin(2 * np.pi * freq * 2.0 * t) * np.exp(-t / (ring * 0.45))
    out += 0.10 * np.sin(2 * np.pi * freq * 5.4 * t) * np.exp(-t / 0.07)
    return out * _edges(t, 0.005)


SETS = {"felt": felt, "wood": wood, "glass": glass}

# name: (loudness against the others in dB, notes as start, pitch, gain, ring)
TUNES = {
    # Up a fifth, quick: go.
    "run": (0, [(0.0, C5, 0.8, 0.35), (0.13, G5, 1.0, 0.55)]),
    # Down the chord, slower: ease off.
    "walk": (-1, [(0.0, G5, 0.9, 0.4), (0.2, E5, 0.85, 0.45), (0.4, C5, 0.9, 0.7)]),
    # 3, 2, 1: one short, quiet note. "run" is the go.
    "count": (-3, [(0.0, E5, 1.0, 0.22)]),
    # A kilometre: two notes together, unhurried.
    "kilometre": (-2, [(0.0, E5, 0.8, 0.5), (0.05, B5, 0.7, 0.6)]),
    # Done: up the chord, the last one rings.
    "finish": (
        0,
        [
            (0.0, C5, 0.8, 0.45),
            (0.15, E5, 0.8, 0.45),
            (0.30, G5, 0.9, 0.5),
            (0.50, C6, 1.0, 0.9),
            (0.50, E5, 0.4, 0.9),
        ],
    ),
    # A goal reached: the same climb, further and lighter.
    "goal": (
        0,
        [
            (0.0, C5, 0.7, 0.4),
            (0.09, E5, 0.7, 0.4),
            (0.18, G5, 0.8, 0.45),
            (0.27, B5, 0.8, 0.5),
            (0.40, D6, 0.9, 1.0),
            (0.40, G5, 0.5, 1.0),
            (0.40, C5, 0.4, 1.0),
        ],
    ),
}


def room(dry: np.ndarray, wet: float = 0.22, seconds: float = 1.1) -> np.ndarray:
    """A small, dark room: stereo, no echo you could count."""
    rng = np.random.default_rng(7)  # the same room every time
    t = _time(seconds)
    size = len(dry) + len(t)
    spectrum = np.fft.rfft(dry, size)
    hz = np.fft.rfftfreq(size, 1 / RATE)
    dark = 1 / (1 + (hz / 2600) ** 2) * (hz / (hz + 250))
    sides = []
    for _ in range(2):
        tail = rng.standard_normal(len(t)) * np.exp(-t * 6.9 / seconds)
        tail[: int(0.012 * RATE)] = 0
        tail /= np.sqrt(np.sum(tail**2))
        echo = np.fft.irfft(spectrum * np.fft.rfft(tail, size) * dark, size)
        sides.append(np.pad(dry, (0, len(t))) + wet * 2 * echo)
    return np.stack(sides, axis=1)


def loudest(sound: np.ndarray) -> float:
    """RMS of the loudest 100 ms, as heard from a phone (little bass)."""
    size = len(sound)
    hz = np.fft.rfftfreq(size, 1 / RATE)
    heard = np.fft.irfft(
        np.fft.rfft(sound.mean(axis=1)) * hz**2 / (hz**2 + 400**2), size
    )
    window = int(0.1 * RATE)
    power = np.convolve(heard**2, np.ones(window) / window, mode="same")
    return float(np.sqrt(power.max()))


def play(instrument, notes) -> np.ndarray:
    tones = [(int(RATE * at), gain * instrument(f, ring)) for at, f, gain, ring in notes]
    dry = np.zeros(max(i + len(tone) for i, tone in tones))
    for i, tone in tones:
        dry[i : i + len(tone)] += tone
    if instrument is glass:
        return room(dry, wet=0.13, seconds=0.55)
    return room(dry)


def finished(sound: np.ndarray, level: float) -> np.ndarray:
    sound = sound * (0.17 * 10 ** (level / 20) / loudest(sound))
    sound = PEAK * np.tanh(sound / PEAK)  # rounds the odd peak, never clips
    # Cut where it can no longer be heard, with a fade.
    end = np.nonzero(np.abs(sound).max(axis=1) > 0.0015)[0][-1]
    sound = sound[: end + 1]
    fade = min(len(sound), int(0.15 * RATE))
    sound[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 2
    return sound


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("out", type=Path)
    parser.add_argument("--set", default="glass", choices=[*SETS, "all"])
    parser.add_argument("--mp3", action="store_true")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    for name in SETS if args.set == "all" else [args.set]:
        for tune, (level, notes) in TUNES.items():
            sound = finished(play(SETS[name], notes), level)
            prefix = f"{name}_" if args.set == "all" else "cue_"
            wav = args.out / f"{prefix}{tune}.wav"
            with wave.open(str(wav), "wb") as f:
                f.setnchannels(2)
                f.setsampwidth(2)
                f.setframerate(RATE)
                f.writeframes((sound * 32767).astype("<i2").tobytes())
            codec = ["-c:a", "libmp3lame"] if args.mp3 else ["-c:a", "aac"]
            target = wav.with_suffix(".mp3" if args.mp3 else ".m4a")
            subprocess.run(
                ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav),
                 *codec, "-b:a", "96k", str(target)],
                check=True,
            )
            wav.unlink()


if __name__ == "__main__":
    main()
