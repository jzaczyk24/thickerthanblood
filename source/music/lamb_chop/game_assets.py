"""Cut the game-ready Ogg Vorbis files from the approved masters. Nothing is re-mixed.

A and B loop from sample zero, like every cue in the game: the file is the approved
master from its first sample to the bar line where the run out starts, so the needle
intro comes round on each pass. The only edit is a 10 ms fade at the very end, so the
jump back to the top cannot click. C is the whole record.

    python3 game_assets.py <archive folder> <output folder>
"""
import json, subprocess, sys
from pathlib import Path
import numpy as np, soundfile as sf, imageio_ffmpeg

SR = 48000
FADE = .010
TRACKS = {  # master, key, bpm, bars before the run out (None: whole record)
    'A': ('A-Imported-Goods', 'imported_goods', 86, 28),
    'B': ('B-Market-Price', 'market_price', 94, 30),
    'C': ('C-White-Label', 'white_label', 89, None),
}


def cut(master, bpm, bars):
    if bars is None:
        return master.copy()
    out = master[:round(bars * 4 * 60 / bpm * SR)].copy()
    n = round(FADE * SR)
    out[-n:] *= np.linspace(1, 0, n)[:, None]
    return out


def main():
    archive, dest = Path(sys.argv[1]), Path(sys.argv[2])
    dest.mkdir(parents=True, exist_ok=True)
    report = {}
    for _, (name, key, bpm, bars) in TRACKS.items():
        master, sr = sf.read(archive / 'demos' / f'{name}.wav', always_2d=True)
        assert sr == SR
        audio = cut(master, bpm, bars)
        wav = dest / f'{key}.wav'
        ogg = dest / f'{key}.ogg'
        sf.write(wav, audio, SR, subtype='PCM_24')
        subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', str(wav),
                        '-c:a', 'libvorbis', '-q:a', '6', '-map_metadata', '-1', '-fflags', '+bitexact',
                        '-flags:a', '+bitexact', str(ogg)], check=True)
        wav.unlink()
        back, _ = sf.read(ogg, always_2d=True)
        err = back[:len(audio)] - audio[:len(back)]
        report[key] = dict(frames=len(audio), decoded=len(back), bars=bars,
                           error_db=round(float(10 * np.log10((err ** 2).mean() / (audio ** 2).mean())), 1),
                           bytes=ogg.stat().st_size)
        if bars is not None:
            step = np.abs(back[0] - back[-1]).max()
            typical = np.percentile(np.abs(np.diff(back, axis=0)).max(1), 99)
            report[key].update(seam_step=round(float(step), 4), p99_step=round(float(typical), 4))
    print(json.dumps(report, indent=1))


if __name__ == '__main__':
    main()
