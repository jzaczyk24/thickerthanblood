#!/usr/bin/env python3
"""Writes Pippo's placeholder sound cues (assets/placeholder/sfx/):

    python3 tools/audio/make_cat_sfx.py

meow.wav, hiss.wav and purr.wav are synthesised (no samples, no license
questions) and are stand-ins until real effects are recorded. 22.05 kHz mono.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "placeholder", "sfx")


def write(name, samples):
    peak = max(1e-6, max(abs(s) for s in samples))
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s / peak * 0.85)) * 32767)) for s in samples)
    with wave.open(os.path.join(OUT, name), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)


def meow():
    n = int(RATE * 0.55)
    out, phase = [], 0.0
    for i in range(n):
        t = i / n
        # up then down, like a small "mrrow"; a little vibrato
        freq = 420 + 520 * math.sin(math.pi * min(1.0, t * 1.15)) + 18 * math.sin(2 * math.pi * 7 * t * 0.55)
        phase += 2 * math.pi * freq / RATE
        tone = math.sin(phase) + 0.45 * math.sin(2 * phase) + 0.25 * math.sin(3 * phase)
        env = min(1.0, t / 0.08) * (1.0 - t) ** 0.8
        out.append(tone * env)
    return out


def hiss():
    random.seed(7)
    n = int(RATE * 0.6)
    out, prev = [], 0.0
    for i in range(n):
        t = i / n
        noise = random.uniform(-1, 1)
        prev = noise - 0.55 * prev  # tilts the noise toward the highs
        env = min(1.0, t / 0.05) * (1.0 - t) ** 0.5
        out.append(prev * env)
    return out


def purr():
    random.seed(3)
    n = int(RATE * 1.4)
    out, lp = [], 0.0
    for i in range(n):
        t = i / n
        lp += 0.12 * (random.uniform(-1, 1) - lp)  # low-passed rumble
        pulse = 0.5 + 0.5 * math.sin(2 * math.pi * 26 * i / RATE)
        env = min(1.0, t / 0.15) * min(1.0, (1.0 - t) / 0.25)
        out.append((lp * 4 + 0.3 * math.sin(2 * math.pi * 55 * i / RATE)) * pulse * env)
    return out


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    write("meow.wav", meow())
    write("hiss.wav", hiss())
    write("purr.wav", purr())
    print("wrote meow.wav, hiss.wav, purr.wav")
