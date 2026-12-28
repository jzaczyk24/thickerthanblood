"""Rebuild the approved Whitestone 09 mixes into outputs/pt09.

Run from the repository root with NumPy, SciPy, SoundFile, pyloudnorm and
the local Logic sample library. Source samples are never copied into Git.
Beat positions and durations are in quarter notes. Keep the cue order
fixed because the seeded timing and velocity variations share one generator.
"""

from pathlib import Path as P
import numpy as np, soundfile as sf, pyloudnorm as loud
from scipy.signal import butter, sosfilt, resample_poly
from functools import lru_cache

P("outputs/pt09").mkdir(parents=True, exist_ok=True)
S = 48000
M = loud.Meter(S)
lib = P.home() / "Music/Logic Pro Library.bundle/Samples"
src = P("source/music/pt06")
rng = np.random.default_rng(1683)


@lru_cache(None)
def sm(name):
    f = next(lib.glob("**/" + name + ".aif"))
    a, s = sf.read(f, always_2d=True)
    a = a.mean(1)
    a = a[np.where(abs(a) > 0.001)[0][0] :]
    return a / max(abs(a))


def play(t, n, d, v, part="p", pan=0):
    """Mix one note into the loop. p and b select piano and bass."""
    if part == "p":
        k = round(n / 12) - 2
        a = sm("I-95 Chronicle Piano_C" + str(k))
        semi = n - (k + 2) * 12
    elif part == "b":
        a = sm("Solid Soul Electric Bass")
        semi = n - 42
    else:
        a = sm(part + " - LinnDrum Processed")
        semi = -2
    x = np.arange(int(S * d * q)) * 44100 / S * 2 ** (semi / 12)
    a = np.interp(x, np.arange(len(a)), a, right=0)
    if part == "b":
        a = sosfilt(butter(2, 670, fs=S, output="sos"), a)
    r = min(len(a) // 2, int(S * (0.13 if part == "p" else 0.043)))
    a[-r:] *= np.linspace(1, 0, r)
    a[:55] *= np.linspace(0, 1, 55)
    if part == "p":
        a = np.r_[a, np.zeros(12400)]
        for l in (1270, 2310, 3950, 6200):
            a[l:] += a[:-l] * 0.092
    idx = (np.arange(len(a)) + round(t * q * S)) % len(y)
    y[idx] += a[:, None] * v * np.array([1 - pan, 1 + pan])


def groove(i, big):
    t = i * 4
    for j in range(8):
        play(
            t + j * 0.5 + 0.066 * (j % 2) + rng.uniform(0.002, 0.018),
            0,
            0.19,
            (0.071 if j % 2 else 0.119) * rng.uniform(0.78, 1.07),
            "Hi-Hat",
            0.16,
        )
    for u in [1.028, 3.024]:
        play(t + u + rng.uniform(-0.01, 0.01), 0, 0.38, 0.235, "Rimshot 2", -0.09)
        if big:
            play(t + u + 0.009, 0, 0.26, 0.165, "Snare 1")
    for u in (
        [0, 1.56, 2.28, 3.58]
        if big and i % 2
        else [0, 1.56, 2.55] if i % 2 else [0, 1.78, 2.54] if big else [0, 2.31]
    ):
        play(t + u, 0, 0.49, 0.46 if big else 0.37, "Kick 1")
    if i % 2:
        play(t + 3.78, 0, 0.15, 0.078, "Rimshot 1")


def save(name, ref):
    global y
    y *= 10 ** ((M.integrated_loudness(ref) - M.integrated_loudness(y)) / 20)
    print(name, y.shape, M.integrated_loudness(y), abs(y).max())
    sf.write("outputs/pt09/" + name + ".ogg", y, S)
    sf.write("outputs/pt09/" + name + ".flac", y, S, subtype="PCM_24")


def start(bpm, bars=8):
    global q, y
    q = 60 / bpm
    y = np.zeros((round(S * 4 * bars * q), 2))


# Kitchen Table keeps the approved kitchen bounce under the new groove.
start(90)
k = sf.read(src / "kitchen_keys.wav")[0]
y += k * 1.45
for i, r in enumerate([34, 41, 32, 39] * 2):
    groove(i, False)
    play(i * 4 + 0.009, r, 1.24, 0.185, "b")
    play(i * 4 + 2.32, r + 12, 0.52, 0.118, "b")
    for j, n in enumerate(
        [[72, 73, 68], [], [70, 68, 63], [], [65, 68, 72], [], [75, 72, 68], [67, 65]][
            i
        ]
    ):
        play(
            i * 4 + [2.07, 2.58, 3.24][j], n, 0.58, 0.142 if j != 1 else 0.09, "p", 0.18
        )
save("kitchen_table", k)
# Groceries and Malba Sunday share the phrase and differ in the pocket.
roof = sf.read("assets/music/v3/OGG/06-Under-My-Roof.ogg")[0][: S * 21]
for big in [False, True]:
    start(90 if big else 84)
    for i, (r, ch) in enumerate(
        [
            (41, [57, 60, 64, 67]),
            (38, [53, 57, 60, 65]),
            (34, [53, 57, 62, 65]),
            (36, [52, 55, 60, 62]),
            (41, [57, 60, 64, 67]),
            (33, [55, 60, 64]),
            (34, [53, 57, 62]),
            (36, [53, 55, 60, 62]),
        ]
    ):
        groove(i, big)
        t = i * 4
        for off, d, n in [
            (0, 1.42, r),
            (1.57, 0.38, r + 12),
            (2.07, 0.93, r + 7),
            (3.57, 0.34, [40, 36, 35, 40, 36, 33, 35, 40][i]),
        ]:
            if big or off in [0, 2.07] or i % 2 and off > 3:
                play(t + off + 0.012, n, d, 0.36 if off == 0 else 0.245, "b")
        for off in ([0.035, 2.56] if i % 2 or big else [0.042]):
            for j, n in enumerate(ch):
                play(
                    t + off + 0.011 * j + rng.uniform(0, 0.012),
                    n,
                    1.11 if off < 1 else 0.52,
                    0.115 if off < 1 else 0.079,
                    "p",
                    -0.15,
                )
        for off, n, d in [
            [(0.04, 69, 0.51), (0.58, 72, 0.34), (1.04, 74, 0.85), (2.55, 72, 0.86)],
            [(1.57, 65, 0.46), (2.11, 69, 0.84)],
            [(0.07, 70, 0.69), (0.84, 69, 0.42), (1.59, 65, 0.81)],
            [(2.13, 64, 0.36), (2.58, 67, 0.72)],
            [(0.04, 69, 0.49), (0.58, 72, 0.33), (1.04, 74, 0.8), (2.58, 77, 0.8)],
            [(1.1, 76, 0.56), (1.81, 72, 0.9)],
            [(0.08, 74, 0.79), (1.09, 72, 0.49), (1.59, 70, 0.67), (2.62, 69, 0.61)],
            [(0.6, 67, 0.83), (2.04, 65, 0.95)],
        ][i]:
            play(
                t + off + rng.uniform(-0.013, 0.013),
                n,
                d,
                0.33 * rng.uniform(0.72, 1.06),
                "p",
                0.1,
            )
        if big and i in [1, 3, 5, 7]:
            for j, n in enumerate([[72, 69], [67, 64], [69, 67], [64, 67]][i // 2]):
                play(t + 3.1 + j * 0.47, n, 0.36, 0.155, "p", -0.24)
    save("malba_sunday" if big else "groceries", roof)
# Paid keeps the opening bar of Ordinary Win. Count Up starts on E-flat.
win = sf.read(src / "ordinary_win.wav")[0]
bed = sf.read(src / "results_bed.wav")[0]
start(96, 2)
y[:120000] = win[:120000] * 1.2
y[112000:120000] *= np.linspace(1, 0, 8000)[:, None]
for t in [3.55, 3.79]:
    play(t, 0, 0.23, 0.27, "Snare 1")
for t, n in [(4, 39), (5.55, 46), (6, 39)]:
    play(t, n, 1.35, 0.53, "b")
for t in [4, 6]:
    play(t, 0, 0.55, 0.52, "Kick 1")
play(4, 0, 1.8, 0.115, "Crash")
for j, n in enumerate([55, 58, 63, 67, 70, 75]):
    play(4 + 0.007 * j, n, 1.65, 0.32, "p", (-1) ** j * 0.13)
for t, n in [(5.55, 70), (6, 75)]:
    play(t, n, 1.2, 0.39)
y[-4800:] *= np.linspace(1, 0, 4800)[:, None]
save("paid", win)
start(96)
for i, r in enumerate([39, 36, 32, 34] * 2):
    groove(i, False)
    play(i * 4, r, 1.47, 0.36, "b")
    play(i * 4 + 2.31, r + 7, 0.56, 0.2, "b")
    for j, n in enumerate(
        [[55, 58, 63, 67], [55, 58, 63, 65], [55, 60, 63, 68], [53, 58, 62, 65]][i % 4]
    ):
        play(i * 4 + j * 0.016, n, 1.4, 0.195, "p", -0.1)
    if i % 2:
        play(i * 4 + 2.56, 70 if i != 7 else 65, 0.67, 0.16)
save("count_up", bed)
