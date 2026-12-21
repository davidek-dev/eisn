"""Synthesises the run/walk cue sounds in assets/sounds/.

Not run by the build. Rerun by hand when the sounds change:

    python -P tool/sounds/generate_cues.py assets/sounds

Needs numpy and ffmpeg (on the PATH). The sounds are made from sine waves
here, so they carry no third-party licence; the files in assets/sounds are
part of eisn. under the licence of the repository.

Timbre: a soft bell. A sine fundamental with a quiet octave and a quiet
twelfth, a 6 ms fade-in so there is no click, and an exponential decay. No
harsh high partials, so it is a round "bing", not a beep. All cues use the
same bell and the same two notes G5 and C6, so they sound related:

- run:    G5 then C6, rising (up and go)
- walk:   C6 then G5, falling (ease off)
- finish: G5, C6, E6, rising and a little longer (done)
"""

import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

RATE = 44100
PEAK = 0.45  # about -7 dBFS, leaves room next to music

G5, C6, E6 = 783.99, 1046.50, 1318.51


def bell(freq: float, length: float, decay: float) -> np.ndarray:
    t = np.arange(int(RATE * length)) / RATE
    partials = ((1.0, 1.0, 1.0), (2.0, 0.22, 0.7), (3.0, 0.08, 0.5))
    out = np.zeros_like(t)
    for ratio, gain, speed in partials:
        out += gain * np.sin(2 * np.pi * freq * ratio * t) * np.exp(
            -t * decay / speed
        )
    fade_in = np.minimum(1.0, t / 0.006)
    fade_out = np.minimum(1.0, (length - t) / 0.03)
    return out * fade_in * fade_out


def sequence(notes: list[tuple[float, float, float, float]]) -> np.ndarray:
    """notes: (start seconds, freq, length, decay)."""
    total = max(start + length for start, _, length, _ in notes)
    out = np.zeros(int(RATE * total) + 1)
    for start, freq, length, decay in notes:
        tone = bell(freq, length, decay)
        i = int(RATE * start)
        out[i : i + len(tone)] += tone
    return out * (PEAK / np.max(np.abs(out)))


CUES = {
    "cue_run": [(0.0, G5, 0.7, 5.0), (0.16, C6, 0.9, 4.5)],
    "cue_walk": [(0.0, C6, 0.7, 5.0), (0.16, G5, 0.9, 4.5)],
    "cue_finish": [
        (0.0, G5, 0.8, 5.0),
        (0.18, C6, 0.9, 4.5),
        (0.36, E6, 1.4, 3.5),
    ],
}


def main(out_dir: Path) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    for name, notes in CUES.items():
        samples = (sequence(notes) * 32767).astype(np.int16)
        wav = out_dir / f"{name}.wav"
        with wave.open(str(wav), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(samples.tobytes())
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav),
             "-c:a", "aac", "-b:a", "64k", str(out_dir / f"{name}.m4a")],
            check=True,
        )
        wav.unlink()


if __name__ == "__main__":
    main(Path(sys.argv[1]) if len(sys.argv) > 1 else Path("assets/sounds"))
