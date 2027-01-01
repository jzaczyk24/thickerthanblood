#!/usr/bin/env python3
"""Mix the title alternatives from instrument stems.

    python3 mix.py STEMS_DIR OUT_DIR [--reference 17-Before-Eleven.ogg]

STEMS_DIR holds A/, B/ and C/, each with one 48 kHz stereo WAV per MIDI track,
named after the track (piano_melody.wav ...), starting at bar 1, beat 1.
Writes 24-bit masters, loop masters, processed stems, MP3s and the A/B/C reel.
Nothing here writes into assets/. Needs numpy, scipy, soundfile, pyloudnorm, ffmpeg.
"""
import argparse
import shutil
import subprocess
from pathlib import Path

import numpy as np
import pyloudnorm as pyln
import soundfile as sf
from scipy.ndimage import maximum_filter1d, uniform_filter1d
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt

SR = 48000
LOUDNESS = -16.8  # the level of the other V3 cues
CEILING = -1.5
rng = np.random.default_rng(2002)
NAMES = {"A": "A-Refinement", "A2": "A-Refinement-v2", "A3": "A-Refinement-v3", "A4": "A-Refinement-v4", "A5": "A-Refinement-v5", "AP": "A-Piano-alone", "B": "B-Reinterpretation", "C": "C-Clean-Slate"}


def db(x):
    return 10 ** (x / 20)


def filt(x, kind, freq, order=2):
    return sosfilt(butter(order, freq, kind, fs=SR, output="sos"), x, axis=0)


def active_rms(x):
    """RMS of the 50 ms windows that are actually playing."""
    mono = x.mean(1)
    win = SR // 20
    energy = (mono[: len(mono) // win * win].reshape(-1, win) ** 2).mean(1)
    energy = energy[energy > db(-60) ** 2]
    return np.sqrt(energy.mean()) if len(energy) else None


def make_room(seconds, decay, bright, predelay):
    n = int(seconds * SR)
    ir = rng.standard_normal((n, 2)) * np.exp(-np.arange(n) / SR / decay)[:, None]
    ir = filt(filt(ir, "highpass", 250), "lowpass", bright)
    ir = np.vstack([np.zeros((int(predelay * SR), 2)), ir])
    return ir / np.sqrt((ir ** 2).sum(0))


def reverb(send, ir):
    return np.stack([fftconvolve(send[:, i], ir[:, i])[: len(send)] for i in range(2)], 1)


# track: (level dBFS active RMS, pan -1..1, reverb send, highpass Hz, lowpass Hz)
MIX = {
    "piano_melody": (-19, -0.08, 0.20, 90, 14000),
    "piano_left": (-25, -0.18, 0.18, 55, 11000),
    "flugelhorn_final": (-22, 0.20, 0.28, 160, 9000),
    "piano_octave": (-26, 0.10, 0.24, 300, 12000),
    "piano_solo": (-19, 0.0, 0.22, 35, 14000),
    "flugelhorn": (-19, 0.12, 0.26, 160, 11000),
    "solo_cello": (-21, 0.28, 0.24, 60, 10000),
    "violins": (-22, -0.35, 0.32, 220, 12000),
    "violins_low": (-27, 0.10, 0.32, 150, 10000),
    "violas": (-29, 0.30, 0.32, 150, 9000),
    "cellos": (-28, 0.45, 0.30, 60, 8000),
    "french_horn": (-26, -0.40, 0.36, 100, 8000),
    "upright_bass": (-21, 0.0, 0.04, 35, 5000),
    "drums": (-22, 0.0, 0.10, 35, 14000),
    "brushes": (-29, 0.06, 0.16, 60, 13000),
    "vibraphone": (-29, 0.40, 0.34, 200, 12000),
    "nylon_guitar_melody": (-19, -0.06, 0.20, 90, 12000),
    "nylon_guitar": (-24, -0.28, 0.18, 80, 10000),
    "rhodes": (-25, -0.22, 0.20, 80, 8000),
    # B: the source record's parts, then the beat's own.
    "src_vibes_lead": (-20, -0.12, 0.28, 200, 11000),
    "src_flute": (-22, 0.18, 0.30, 250, 10000),
    "src_horns": (-23, 0.35, 0.24, 160, 9000),
    "src_strings": (-27, -0.38, 0.34, 200, 10000),
    "src_rhodes": (-23, -0.24, 0.16, 90, 7000),
    "src_guitar": (-30, 0.42, 0.14, 250, 7000),
    "src_bass": (-23, 0.0, 0.03, 45, 4000),
    "src_drums": (-31, 0.0, 0.14, 80, 10000),
    "beat_drums": (-18, 0.0, 0.05, 35, 13000),
    "beat_bass": (-20, 0.0, 0.0, 32, 900),
}


def load_tracks(folder):
    paths = sorted(folder.glob("*.wav"))
    if not paths:
        raise SystemExit(f"no stems in {folder}")
    raw = {}
    for path in paths:
        if path.stem not in MIX:
            raise SystemExit(f"{path}: not a track name mix.py knows")
        x, sr = sf.read(path, always_2d=True)
        if sr != SR:
            raise SystemExit(f"{path}: {sr} Hz, expected {SR}")
        raw[path.stem] = x if x.shape[1] == 2 else np.repeat(x, 2, 1)
    length = max(len(x) for x in raw.values()) + 4 * SR
    return {k: np.pad(v, ((0, length - len(v)), (0, 0))) for k, v in raw.items()}


def channel(name, x, hall):
    """Filter, level and place one part; returns dry plus its share of the room."""
    level, pan, send, hp, lp = MIX[name]
    y = filt(filt(x, "highpass", hp), "lowpass", lp)
    rms = active_rms(y)
    if rms is None:
        raise SystemExit(f"{name}: the stem is silent")
    y = y * (db(level) / rms)
    y = y * np.array([min(1.0, 1.0 - pan), min(1.0, 1.0 + pan)])
    return y + reverb(y * send, hall)


def bus(x, window=0.08, ratio=1.6):
    """Centre the low end and glue gently."""
    side = (x[:, 0] - x[:, 1]) * 0.5
    low = filt(side, "lowpass", 120)
    x = x.copy()
    x[:, 0] -= low
    x[:, 1] += low
    env = np.sqrt(uniform_filter1d((x ** 2).mean(1), int(window * SR)) + 1e-12)
    over = np.maximum(0.0, 20 * np.log10(env / db(-16)))
    gain = db(-over * (1 - 1 / ratio))
    return x * uniform_filter1d(gain, int(0.05 * SR))[:, None]


def limit(x, ceiling):
    peaks = np.abs(resample_poly(x, 4, 1, axis=0)).max(1)[: len(x) * 4].reshape(-1, 4).max(1)
    need = np.minimum(1.0, ceiling / (peaks + 1e-12))
    win = int(0.006 * SR)
    gain = -maximum_filter1d(-need, win * 2 + 1)
    return x * np.minimum(uniform_filter1d(gain, win), need)[:, None]


def master(x, target=LOUDNESS):
    meter = pyln.Meter(SR)
    gain = db(target - meter.integrated_loudness(x))
    for _ in range(3):
        y = limit(x * gain, db(CEILING))
        gain *= db(target - meter.integrated_loudness(y))
    return limit(x * gain, db(CEILING)), gain


def grid(bpm, bpb):
    return lambda bar, beat=0.0: int(round(((bar - 1) * bpb + beat) * 60 / bpm * SR))


def sampler_grit(x):
    """About 26 kHz and 12 bits: what the sampler gives back."""
    y = resample_poly(resample_poly(x, 13, 24, axis=0), 24, 13, axis=0)[: len(x)]
    return np.round(y * 2048) / 2048


def flip(tracks, hall):
    """Concept B: play the record on the broken stereo, then chop it."""
    at = grid(88, 4)
    parts = {k: channel(k, v, hall) for k, v in tracks.items()}
    record = sum(v for k, v in parts.items() if k.startswith("src_"))
    crate = sum(v * (db(-12) if k == "src_drums" else 1.0)
                for k, v in parts.items() if k.startswith("src_"))
    # Tape: slow wow, a little saturation, a narrow top.
    t = np.arange(len(record)) / SR
    warped = t + 0.0009 * np.sin(2 * np.pi * 0.55 * t)
    record, crate = (np.stack([np.interp(warped, t, x[:, i]) for i in range(2)], 1)
                     for x in (record, crate))
    record = np.tanh(filt(record, "lowpass", 9000) * 2.2) / 2.2
    crate = sampler_grit(np.tanh(crate * 2.6) / 2.6)

    total = 40
    size = at(total + 1) + 4 * SR
    stems = {k: np.zeros((size, 2)) for k in ("record", "chops", "drums", "bass", "hiss")}

    def put(name, x, bar, beat=0.0, gain=1.0):
        start = at(bar, beat)
        n = min(len(x), size - start)
        stems[name][start:start + n] += x[:n] * gain

    def cut(x, bar, beat, beats):
        seg = x[at(bar, beat): at(bar, beat) + int(beats * 60 / 88 * SR)].copy()
        edge = int(0.004 * SR)
        seg[:edge] *= np.linspace(0, 1, edge)[:, None]
        seg[-edge * 3:] *= np.linspace(1, 0, edge * 3)[:, None]
        return seg

    def speaker(x):
        mono = filt(filt(x.mean(1), "highpass", 220, 3), "lowpass", 4200, 3)
        return np.tanh(mono * 3.0) / 3.0

    # Bars 1-4: one speaker, the right one. The left is dead.
    tune = cut(record, 1, 0, 16)
    one = np.zeros_like(tune)
    one[:, 1] = speaker(tune) * 1.4
    put("record", one, 1)
    # Bars 5-8: the left speaker cuts in (two crackles, then it holds).
    rest = cut(record, 5, 0, 16)
    right = np.stack([np.zeros(len(rest)), speaker(rest) * 1.4], 1)
    open_up = np.zeros(len(rest))
    for on, off in ((0.0, 0.12), (0.38, 0.5), (0.75, None)):
        a = int(on * 60 / 88 * SR)
        b = int(off * 60 / 88 * SR) if off else len(rest)
        open_up[a:b] = 1.0
    open_up = uniform_filter1d(open_up, int(0.004 * SR))[:, None]
    put("record", right * (1 - open_up) + rest * open_up, 5)

    def chopped(first_source_bar, first_bar, bars, gain=1.0):
        for i in range(bars):
            src, bar = first_source_bar + i, first_bar + i
            if i % 4 == 3:  # turnaround: stutter the downbeat, then let the bar go
                for k, beat in enumerate((0.0, 0.5, 1.0)):
                    put("chops", cut(crate, src, 0, 0.5), bar, beat, gain * (1 - 0.1 * k))
                put("chops", cut(crate, src, 1.5, 2.5), bar, 1.5, gain)
            elif i % 2 == 1:  # answer bar: drag the second half a shade late
                put("chops", cut(crate, src, 0, 2.0), bar, 0.0, gain)
                put("chops", cut(crate, src, 2.0, 1.9), bar, 2.06, gain)
            else:  # retrigger the top of the bar under the melody's pickup
                put("chops", cut(crate, src, 0, 2.5), bar, 0.0, gain)
                put("chops", cut(crate, src, 2.5, 1.5), bar, 2.5, gain)
            for name in ("drums", "bass"):
                beat_src = (src - 1) % 16 + 1
                put(name, cut(parts["beat_" + name], beat_src, 0, 4.0), bar)

    chopped(1, 9, 8)    # the theme
    chopped(9, 17, 8)   # the turn
    low = filt(cut(crate, 1, 0, 16), "lowpass", 1100, 3)
    put("chops", low, 25, 0.0, 1.15)  # breakdown: the tune from the next room
    chopped(1, 29, 8)   # the theme, one more time
    end = cut(record, 5, 0, 16)
    end_right = np.stack([np.zeros(len(end)), speaker(end) * 1.4], 1)
    fall = np.clip(1 - (np.arange(len(end)) - at(3)) / at(2), 0, 1)[:, None]
    put("record", end * fall + end_right * (1 - fall), 37)  # and back to one speaker

    hiss = filt(filt(rng.standard_normal((size, 2)), "highpass", 900), "lowpass", 7000)
    hiss *= db(-56)
    clicks = rng.random(size) < 5 / SR
    hiss[clicks] += rng.uniform(-db(-30), db(-30), (clicks.sum(), 1))
    hiss[: at(5), 0] = 0.0
    hiss[at(41):] *= 0.0
    stems["hiss"] = hiss
    stems["source_record"] = record
    return stems, at(total + 1)


def shape_v4(stems, at):
    """The bridge opens up, and the last statement arrives as an event."""
    def gain(name, points):
        """points: (bar, beat, dB or None for silence), joined by straight lines."""
        x = stems[name]
        t = [at(bar, beat) for bar, beat, _ in points]
        g = [0.0 if v is None else db(v) for _, _, v in points]
        stems[name] = x * np.interp(np.arange(len(x)), t, g)[:, None]

    edge = 0.06  # beats
    # Bars 17-20: the beat leaves. 21-22: it comes back from far off. 23-24: it opens.
    for name in ("beat_drums", "beat_bass"):
        x = stems[name]
        n = np.arange(len(x))
        wet = np.interp(n, [at(21), at(23), at(24, 3)], [1.0, 1.0, 0.0])
        wet = np.where((n < at(21)) | (n >= at(25)), 0.0, wet)[:, None]
        stems[name] = x * (1 - wet) + filt(x, "lowpass", 700) * wet
    gain("beat_drums", [(16, 4 - edge, 0), (17, 0, None), (21, 0, None), (21, edge, -6),
                        (23, 0, -3), (24, 2, 0), (25, 0, 0.5), (33, 0, 0.5)])
    # A breath before the last statement: the low end stops on beat 3 of bar 24.
    gain("beat_bass", [(16, 4 - edge, 0), (17, 0, None), (21, 0, None), (21, edge, -6),
                       (23, 0, -3), (24, 2 - edge, 0), (24, 2, None), (25, 0 - edge, None),
                       (25, 0, 0.5), (33, 0, 0.5)])
    gain("upright_bass", [(16, 4, 0), (17, 0, -4), (22, 0, -4), (23, 0, 0), (24, 2 - edge, 0),
                          (24, 2, None), (25, -edge, None), (25, 0, 0)])
    gain("piano_left", [(16, 4, 0), (17, 0, -4), (23, 0, -4), (25, 0, 0)])
    for name, lift in (("piano_melody", 1.0), ("violins", 2.5), ("violas", 3.0),
                       ("cellos", 3.0), ("solo_cello", 1.0)):
        gain(name, [(25, -edge, 0), (25, 0, lift), (32, 3, lift), (33, 0, 0)])


def straight(key, tracks, hall):
    bpm, bpb, bars = {"A": (76, 4, 34), "A2": (76, 4, 34), "A3": (76, 4, 34), "A4": (76, 4, 34), "A5": (76, 4, 34), "AP": (76, 4, 34), "C": (92, 3, 52)}[key]
    stems = {k: channel(k, v, hall) for k, v in tracks.items()}
    if key in ("A", "A2", "A3", "A4", "A5"):  # the violins sit under the piano here; in C they carry the tune
        stems["violins"] = stems["violins"] * db(-3)
    if key in ("A2", "A3", "A4", "A5"):
        # More bottom, and the beat fades up out of the opening sigh (bars 3-4).
        at = grid(bpm, bpb)
        stems["upright_bass"] *= db(1.5)
        stems["beat_drums"] *= db(-2)
        stems["beat_bass"] *= db(-2)
        if key in ("A3", "A4", "A5"):  # harder: driven drums, a little more of both
            x = stems["beat_drums"]
            driven = np.tanh(x * (2.5 / np.abs(x).max()))
            driven *= np.sqrt((x ** 2).mean() / (driven ** 2).mean())
            stems["beat_drums"] = (x + driven) * 0.5 * db(2.5)
            stems["beat_bass"] *= db(1.5)
        for name in ("beat_drums", "beat_bass"):
            x = stems[name]
            ramp = np.clip((np.arange(len(x)) - at(3)) / (at(5) - at(3)), 0, 1)[:, None]
            muffled = filt(x, "lowpass", 900)
            stems[name] = (muffled * (1 - ramp) + x * ramp) * np.sqrt(ramp)
    if key in ("A4", "A5"):
        shape_v4(stems, grid(bpm, bpb))
    return stems, grid(bpm, bpb)(bars + 1)


def save(path, x):
    path.parent.mkdir(parents=True, exist_ok=True)
    sf.write(path, x, SR, subtype="PCM_24")


def mp3(wav, out):
    subprocess.run([shutil.which("ffmpeg") or _bundled_ffmpeg(), "-v", "error", "-y", "-i",
                    str(wav), "-codec:a", "libmp3lame", "-b:a", "320k", str(out)], check=True)


def _bundled_ffmpeg():
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def trim(x, loop_frames):
    """Keep the ring-out after the last bar, then fade what is left of it."""
    loud = np.nonzero(np.abs(x).max(1) > db(-62))[0]
    end = max(loop_frames, min(len(x), loud[-1] + 1 if len(loud) else loop_frames))
    y = x[:end].copy()
    fade = min(int(1.5 * SR), end)
    y[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade))[:, None] ** 2
    return y


def build(key, folder, out, hall):
    tracks = load_tracks(folder)
    if key == "B":
        stems, loop = flip(tracks, hall)
        mix = sum(v for k, v in stems.items() if k != "source_record")
    else:
        stems, loop = straight(key, tracks, hall)
        mix = sum(stems.values())
    # A5: ride the level slowly, so the compressor no longer ducks around each drum hit.
    mix = bus(filt(mix, "highpass", 28), *((0.6, 1.3) if key == "A5" else ()))
    # The loop master folds the tail back over bar 1, so the game can repeat it.
    tail = mix[loop:]
    looped = mix[:loop].copy()
    looped[: len(tail)] += tail[:loop]
    final, _ = master(trim(mix, loop))
    loop_master, loop_gain = master(looped)
    name = NAMES[key]
    save(out / "masters" / f"{name}.wav", final)
    save(out / "masters" / f"{name}-loop.wav", loop_master)
    for stem, x in stems.items():
        # Stems share one gain, so they sum to the mix before bus glue and limiting.
        save(out / "stems" / key / f"{stem}.wav", np.clip(x[: len(final)] * loop_gain, -1, 1))
    (out / "listen").mkdir(parents=True, exist_ok=True)
    mp3(out / "masters" / f"{name}.wav", out / "listen" / f"{name}.mp3")
    meter = pyln.Meter(SR)
    peak = 20 * np.log10(np.abs(resample_poly(final, 4, 1, axis=0)).max())
    mono = meter.integrated_loudness(np.repeat(final.mean(1, keepdims=True), 2, 1))
    print(f"{name}: {len(final) / SR:.1f}s (loop {loop / SR:.3f}s) "
          f"{meter.integrated_loudness(final):.1f} LUFS, {peak:.1f} dBTP, "
          f"mono {mono:.1f} LUFS, seam step {np.abs(loop_master[0] - loop_master[-1]).max():.4f}")
    return final


# Reel excerpts in seconds: the part of each that shows what it is.
EXCERPTS = {"current": [(12.6, 50.5)], "A": [(37.9, 94.7)], "B": [(0.0, 43.7)],
            "C": [(0.0, 15.65), (62.6, 97.8)]}


def excerpt(x, spans):
    fade = int(0.4 * SR)
    pieces = []
    for a, b in spans:
        p = x[int(a * SR): int(b * SR)].copy()
        p[:fade] *= np.linspace(0, 1, fade)[:, None]
        p[-fade:] *= np.linspace(1, 0, fade)[:, None]
        pieces.append(p)
    return np.vstack(pieces)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("stems", type=Path)
    parser.add_argument("out", type=Path)
    parser.add_argument("--reference", type=Path, help="the current title, 48 kHz")
    parser.add_argument("--only", help="comma-separated concepts, such as A,C")
    args = parser.parse_args()
    hall = make_room(2.6, 0.62, 7500, 0.022)
    finals = {}
    for key in (args.only or "A,B,C").split(","):
        finals[key] = build(key, args.stems / key, args.out, hall)
    if args.reference and not args.only:
        current, sr = sf.read(args.reference, always_2d=True)
        assert sr == SR
        finals = {"current": current, **finals}
        reel, marks, clock = [], [], 0.0
        meter = pyln.Meter(SR)
        for key, x in finals.items():
            part = excerpt(x, EXCERPTS[key])
            part = limit(part * db(LOUDNESS - meter.integrated_loudness(part)), db(CEILING))
            marks.append(f"{int(clock // 60)}:{clock % 60:04.1f}  {NAMES.get(key, 'Current title')}")
            gap = np.zeros((int(1.5 * SR), 2))
            reel += [part, gap]
            clock += (len(part) + len(gap)) / SR
        save(args.out / "masters" / "Title-reel-current-A-B-C.wav", np.vstack(reel))
        mp3(args.out / "masters" / "Title-reel-current-A-B-C.wav",
            args.out / "listen" / "Title-reel-current-A-B-C.mp3")
        shutil.copy(args.reference, args.out / "listen" / "0-Current-Before-Eleven.ogg")
        mp3(args.reference, args.out / "listen" / "0-Current-Before-Eleven.mp3")
        print("\n".join(marks))


if __name__ == "__main__":
    main()
