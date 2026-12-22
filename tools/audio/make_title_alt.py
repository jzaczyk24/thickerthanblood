#!/usr/bin/env python3
"""Alternate title opening (playtest 03): a drum pulse in the first bar.

Derived from James's Before Eleven master only; no James file is modified.
Bars 1-8 of the master have no kit (it enters at bar 9, ~25.3 s). Over them
this mixes, on the same bar grid, the drum-only parts of bars 9-16 of the same
master: everything above 4 kHz (hats and snare crack; the intro has next to
nothing there) and a short low-passed window at each kick the cue's MIDI marks.
The pulse drops out for the last beat of bar 8 so the full beat still lands.
Length, bars 9-24 and the loop point are the master's.

Needs ffmpeg and numpy. Run from the repository root:

    python3 tools/audio/make_title_alt.py [--clips OUT_DIR]

then `godot --headless --path . --import`. To go back to James's opening, clear
`title_render` in data/music/music_config.tres.
"""
import argparse
import os
import struct
import subprocess

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MASTER = os.path.join(ROOT, "assets/music/v3/OGG/17-Before-Eleven.ogg")
MIDI = os.path.join(ROOT, "assets/music/v3/MIDI/17-Before-Eleven.mid")
OUT = os.path.join(ROOT, "assets/music/derived/17-Before-Eleven-drum-opening.ogg")

RATE = 44100
BPM = 76
BEAT = 60.0 / BPM * RATE  # samples
INTRO_BEATS = 32  # the kit enters after eight bars
HIGH_CUT = 4000.0
KICK_CUT = 150.0
HIGH_GAIN = 0.55
KICK_GAIN = 0.6
KICK_NOTE = 36
KICK_SECONDS = 0.16


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "2",
                          "-ar", str(RATE), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)


def encode(samples, path, codec):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(RATE),
                    "-i", "-", *codec, path], input=samples.astype(np.float32).tobytes(), check=True)


def kick_beats(path):
    """Beat positions of the kick on the MIDI's drum channel."""
    data = open(path, "rb").read()
    tracks, division = struct.unpack(">HH", data[10:14])
    at, beats = 14, []
    for _ in range(tracks):
        end = at + 8 + struct.unpack(">I", data[at + 4:at + 8])[0]
        i, tick, status = at + 8, 0, 0

        def number():
            nonlocal i
            value = 0
            while True:
                byte = data[i]
                i += 1
                value = value << 7 | byte & 127
                if byte < 128:
                    return value

        while i < end:
            tick += number()
            if data[i] & 128:
                status = data[i]
                i += 1
            if status == 0xFF:
                i += 1
                length = number()
                i += length
            elif status in (0xF0, 0xF7):
                length = number()
                i += length
            elif status & 0xF0 in (0xC0, 0xD0):
                i += 1
            else:
                if status == 0x99 and data[i] == KICK_NOTE and data[i + 1] > 0:
                    beats.append(tick / division)
                i += 2
        at = end
    return beats


def band(samples, low=None, high=None):
    """Zero-phase FFT filter with soft edges, so nothing shifts in time."""
    pad = 8192
    padded = np.pad(samples, ((pad, pad), (0, 0)))
    spectrum = np.fft.rfft(padded, axis=0)
    freq = np.fft.rfftfreq(len(padded), 1.0 / RATE)
    gain = np.ones_like(freq)
    if low is not None:
        gain *= np.clip((freq - low * 0.8) / (low * 0.4), 0.0, 1.0)
    if high is not None:
        gain *= np.clip((high * 1.2 - freq) / (high * 0.4), 0.0, 1.0)
    return np.fft.irfft(spectrum * gain[:, None], len(padded), axis=0)[pad:-pad]


def build(master):
    intro = int(round(INTRO_BEATS * BEAT))
    donor = master[intro:intro * 2]
    pulse = band(donor, low=HIGH_CUT) * HIGH_GAIN
    lows = band(donor, high=KICK_CUT)
    length = int(KICK_SECONDS * RATE)
    window = np.ones(length)
    attack, release = int(0.002 * RATE), int(0.06 * RATE)
    window[:attack] = np.linspace(0.0, 1.0, attack)
    window[-release:] = np.cos(np.linspace(0.0, np.pi / 2, release)) ** 2
    for beat in kick_beats(MIDI):
        if INTRO_BEATS <= beat < INTRO_BEATS * 2:
            start = max(0, int(round((beat - INTRO_BEATS) * BEAT)))
            end = min(intro, start + length)
            pulse[start:end] += lows[start:end] * window[:end - start, None] * KICK_GAIN
    # A break before the drop, and no click at the loop point.
    stop = int(round((INTRO_BEATS - 1) * BEAT))
    fade = int(0.03 * RATE)
    pulse[stop:stop + fade] *= np.linspace(1.0, 0.0, fade)[:, None]
    pulse[stop + fade:] = 0.0
    pulse[:attack] *= np.linspace(0.0, 1.0, attack)[:, None]
    out = master.copy()
    out[:intro] += pulse
    return np.clip(out, -1.0, 1.0)


def first_beat(samples):
    """Seconds to the first drum hit: the first 10 ms with real level above 4 kHz."""
    high = band(samples[:40 * RATE], low=HIGH_CUT).mean(axis=1)
    step = RATE // 100
    for i in range(0, len(high) - step, step):
        if np.sqrt(np.mean(high[i:i + step] ** 2)) > 0.01:
            return i / RATE
    return -1.0


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--clips", help="also write short A/B mp3 clips here")
    args = parser.parse_args()
    master = decode(MASTER)
    alternate = build(master)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    encode(alternate, OUT, ["-c:a", "libvorbis", "-q:a", "6"])
    written = decode(OUT)
    print("frames: master %d, alternate %d" % (len(master), len(written)))
    print("first beat: master %.2f s, alternate %.2f s" % (first_beat(master), first_beat(written)))
    if args.clips:
        os.makedirs(args.clips, exist_ok=True)
        mp3 = ["-c:a", "libmp3lame", "-q:a", "2"]
        drop = int(round(INTRO_BEATS * BEAT))
        for name, audio in (("A-original", master), ("B-drum-opening", written)):
            encode(audio[:8 * RATE], os.path.join(args.clips, "title-%s-first-8s.mp3" % name), mp3)
            encode(audio[drop - 5 * RATE:drop + 4 * RATE],
                   os.path.join(args.clips, "title-%s-into-full-beat.mp3" % name), mp3)
        seam = np.concatenate([written[-4 * RATE:], written[:4 * RATE]])
        encode(seam, os.path.join(args.clips, "title-B-loop-seam.mp3"), mp3)


if __name__ == "__main__":
    main()
