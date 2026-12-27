"""Run with a stereo 48 kHz audio-first print and an output folder."""
import sys
from pathlib import Path
import numpy as np
import pyloudnorm as pyln
import soundfile as sf
from scipy.signal import butter, sosfilt

rate = 48000
frames = round(rate * 24 * 4 * 60 / 76)
audio, sr = sf.read(sys.argv[1])
assert sr == rate and audio.shape == (3638400, 2)
out = Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
x = audio[:frames].copy()
# Keep the low end centered, retain the piano and bowed strings in stereo.
side = (x[:, 0] - x[:, 1]) * 0.5
low = sosfilt(butter(2, 90, fs=rate, btype="low", output="sos"), side)
x[:, 0] -= low * 0.85
x[:, 1] += low * 0.85
x[:96] *= np.linspace(0, 1, 96)[:, None]
x[-384:] *= np.linspace(1, 0, 384)[:, None]
meter = pyln.Meter(rate)
x *= 10 ** ((-16.8 - meter.integrated_loudness(x)) / 20)
assert abs(x).max() < 0.90
name = "Before-Eleven-Audio-First-B"
sf.write(out / (name + "-master.wav"), x, rate, subtype="PCM_24")
sf.write(out / (name + ".ogg"), x, rate, format="OGG", subtype="VORBIS", compression_level=.16)
# Audition at the approved B playback target, without a menu fade.
sf.write(out / (name + ".wav"), x * 10 ** (-3.4/20), rate, subtype="PCM_24")
y, sr = sf.read(out / (name + ".ogg"))
assert sr == rate and len(y) == frames and abs(y[0] - y[-1]).max() < .003
print(frames, meter.integrated_loudness(y), abs(y).max(), abs(y[0]-y[-1]).max())
