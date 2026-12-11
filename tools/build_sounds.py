#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Synthesises the app's sound effects into apps/countdownsolver/resources/sounds/.

    python3 tools/build_sounds.py

Every sound is made here from decaying sine waves and filtered noise; nothing is
sampled. They are dry and percussive on purpose (apps/countdownsolver/DESIGN_SPEC.md,
section 6): no tune, and nothing that could recall a television theme. Standard
library only, and seeded, so a run reproduces the committed files.
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "apps" / "countdownsolver" / "resources" / "sounds"


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def tone(freq, seconds, decay, drop=0.0):
    """A sine that dies away. `drop` lowers the pitch by that fraction as it goes."""
    out = []
    phase = 0.0
    for n in range(int(RATE * seconds)):
        t = n / RATE
        phase += 2 * math.pi * freq * (1 - drop * min(1.0, t / seconds)) / RATE
        out.append(math.sin(phase) * math.exp(-t / decay))
    return out


def noise(rng, centre, seconds, decay, q=2.0):
    """A burst of noise through a band-pass filter around `centre` Hz."""
    w = 2 * math.pi * centre / RATE
    alpha = math.sin(w) / (2 * q)
    a0 = 1 + alpha
    b0, a1, a2 = alpha / a0, -2 * math.cos(w) / a0, (1 - alpha) / a0
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for n in range(int(RATE * seconds)):
        x = rng.uniform(-1, 1)
        y = b0 * (x - x2) - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, x, y1, y
        out.append(y * math.exp(-n / RATE / decay))
    return out


def mix(*parts):
    """Each part is (start in seconds, gain, samples)."""
    length = max(int(RATE * start) + len(samples) for start, _, samples in parts)
    out = [0.0] * length
    for start, gain, samples in parts:
        offset = int(RATE * start)
        for i, value in enumerate(samples):
            out[offset + i] += gain * value
    return out


def tok(rng, pitch):
    """A knock on wood: two partials that do not harmonise, and a click."""
    return mix(
        (0, 1.0, tone(pitch, 0.07, 0.012)),
        (0, 0.5, tone(pitch * 2.41, 0.04, 0.006)),
        (0, 0.9, noise(rng, pitch * 3.3, 0.012, 0.003)),
    )


def clack(rng, pitch):
    """Two blocks meeting: mostly noise, with a short ring."""
    return mix(
        (0, 3.0, noise(rng, pitch * 1.9, 0.05, 0.008, q=3.0)),
        (0, 0.6, tone(pitch, 0.05, 0.009)),
        (0, 0.3, tone(pitch * 2.76, 0.03, 0.004)),
    )


def thud(rng, pitch):
    return mix(
        (0, 1.0, tone(pitch, 0.16, 0.045, drop=0.45)),
        (0, 1.6, noise(rng, pitch * 2.5, 0.08, 0.018, q=0.8)),
    )


def clap(rng):
    """Three quick bursts and a short tail, like a pair of hands."""
    return mix(
        (0.000, 2.4, noise(rng, 1500, 0.012, 0.004, q=1.0)),
        (0.011, 2.4, noise(rng, 1700, 0.012, 0.004, q=1.0)),
        (0.023, 3.0, noise(rng, 1400, 0.150, 0.032, q=0.9)),
    )


def sounds():
    rng = random.Random(20261211)
    out = {
        "pick": (tok(rng, 620), 0.55),
        "combine": (mix((0, 0.8, tok(rng, 560)), (0.075, 1.0, tok(rng, 790))), 0.6),
        "reject": (thud(rng, 150), 0.6),
        "time_up": (
            mix(
                (0.000, 0.9, clack(rng, 760)),
                (0.085, 0.8, clack(rng, 590)),
                (0.150, 0.9, thud(rng, 190)),
                (0.245, 0.6, clack(rng, 470)),
                (0.290, 1.0, thud(rng, 130)),
                (0.390, 0.7, thud(rng, 95)),
            ),
            0.8,
        ),
        "exact": (
            mix(
                (0.000, 0.5, clack(rng, 700)),
                (0.075, 0.6, clack(rng, 820)),
                (0.135, 0.7, clack(rng, 960)),
                (0.180, 0.8, clack(rng, 1120)),
                (0.250, 1.0, clap(rng)),
            ),
            0.75,
        ),
    }
    # The last ten seconds: tick_10 first and lowest, tick_1 last and highest.
    # The ratio is not a musical interval, so a run of them is not a scale.
    for second in range(10, 0, -1):
        out[f"tick_{second}"] = (clack(rng, 640 * 1.065 ** (10 - second)), 0.35 + 0.025 * (10 - second))
    # The steps of a reveal, each a little higher than the one before.
    for step in range(1, 7):
        out[f"step_{step}"] = (clack(rng, 520 * 1.13 ** (step - 1)), 0.5)
    return out


def write(path, samples, peak):
    scale = peak / max(abs(s) for s in samples)
    # Fade the last two milliseconds, so a clip never ends on a step.
    fade = int(RATE * 0.002)
    frames = bytearray()
    for i, s in enumerate(samples):
        gain = min(1.0, (len(samples) - 1 - i) / fade)
        frames += struct.pack("<h", int(round(s * scale * gain * 32767)))
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(bytes(frames))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (samples, peak) in sounds().items():
        write(OUT / f"{name}.wav", samples, peak)
        print(f"{name}.wav  {len(samples) / RATE * 1000:.0f} ms")


if __name__ == "__main__":
    main()
