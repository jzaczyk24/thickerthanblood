"""Stage A record mixes, then Stage B chop / drum / mix engine."""
import sys, os, glob, subprocess, json
from pathlib import Path
import numpy as np, soundfile as sf, pyloudnorm as pyln, imageio_ffmpeg
from scipy.signal import butter, sosfilt, fftconvolve, resample_poly
from scipy.ndimage import maximum_filter1d, uniform_filter1d
import beats

SR = 48000
# The archive holds the Logic packages whose bounces this reads. Outputs go to the
# same folder unless TTB_LAMB_OUT names another (use that to compare with the approved demos).
D = Path(os.environ.get('TTB_LAMB_ARCHIVE', Path.home() / 'Documents/ChatGPT/Thicker Than Blood/Lamb Chop Challenge'))
OUT = Path(os.environ.get('TTB_LAMB_OUT', D))
LIB = Path.home() / 'Music/Logic Pro Library.bundle/Samples/Drums & Percussion/Electronic Drums'
CACHE = OUT / 'cache'; CACHE.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(2002)
db = lambda x: 10 ** (x / 20)

def filt(x, kind, f, order=2):
    return sosfilt(butter(order, f, kind, fs=SR, output='sos'), x, axis=0)
hp = lambda x, f, o=2: filt(x, 'highpass', f, o)
lp = lambda x, f, o=2: filt(x, 'lowpass', f, o)
def peak(x, lo, hi, gain):          # broad boost/cut of one band
    return x + (db(gain) - 1) * filt(x, 'bandpass', [lo, hi], 1)
def sat(x, drive, mix=1.0):
    ref = np.percentile(np.abs(x), 99.5) + 1e-9
    y = np.tanh(x / ref * drive) / np.tanh(drive) * ref
    return x * (1 - mix) + y * mix
def pan(x, p):                      # -1 left .. 1 right
    return x * np.array([min(1, 1 - p), min(1, 1 + p)])
def active_rms(x):
    m = x.mean(1); w = SR // 20
    e = (m[:len(m) // w * w].reshape(-1, w) ** 2).mean(1)
    e = e[e > db(-55) ** 2]
    return np.sqrt(e.mean()) if len(e) else 1e-9
def level(x, target): return x * db(target) / active_rms(x)

def room(seconds, decay, bright, predelay=.012):
    n = int(seconds * SR); t = np.arange(n) / SR
    ir = rng.standard_normal((n, 2)) * np.exp(-t / decay)[:, None]
    ir = lp(hp(ir, 220), bright)
    ir = np.vstack([np.zeros((int(predelay * SR), 2)), ir])
    return ir / np.sqrt((ir ** 2).sum(0))
def reverb(x, ir, wet):
    y = np.stack([fftconvolve(x[:, i], ir[:, i])[:len(x)] for i in range(2)], 1)
    return x + wet * y

def place(buf, x, start, gain=1.0):
    s = int(round(start * SR))
    if s < 0: x = x[-s:]; s = 0
    n = min(len(x), len(buf) - s)
    if n > 0: buf[s:s + n] += x[:n] * gain

def limiter(x, ceiling):
    peaks = np.abs(resample_poly(x, 4, 1, axis=0)).max(1)
    peaks = peaks[:len(x) * 4].reshape(-1, 4).max(1)
    need = np.minimum(1, ceiling / (peaks + 1e-12))
    w = int(.006 * SR)
    g = -maximum_filter1d(-need, w * 2 + 1)
    g = uniform_filter1d(g, w)
    return x * np.minimum(g, need)[:, None]

def master(x, target=-14.8, ceiling=-1.2):
    meter = pyln.Meter(SR)
    for _ in range(4):
        y = x * db(target - meter.integrated_loudness(x))
        y = np.tanh(y * 1.05) / 1.05          # soft clip the stray transients
        y = limiter(y, db(ceiling))
        x = x * db((target - meter.integrated_loudness(y)) * .9)
    y = x * db(target - meter.integrated_loudness(x))
    y = limiter(np.tanh(y * 1.05) / 1.05, db(ceiling))
    return y

def save(path, x, sub='PCM_24'):
    path.parent.mkdir(parents=True, exist_ok=True); sf.write(path, x, SR, subtype=sub)

def mp3(wav, out):
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-y', '-loglevel', 'error', '-i', str(wav),
                    '-codec:a', 'libmp3lame', '-b:a', '320k', str(out)], check=True)

# ------------------------------------------------------------------ Stage A: the "records"
SOURCE = {
 'A': dict(name='A-source-La-stanza-del-notaio', drum_at=10.0,
    mix=dict(Violins=(-22,-.45), Violas=(-25,.15), Cellos=(-22,.45), Piano_bip_1=(-23,-.15), Bass=(-22,0),
             Drums=(-23,0), Vibes=(-27,.35), Flute=(-26,-.3), Horns=(-27,.1)), rev=(2.2,.55,5500,.30)),
 'B': dict(name='B-source-Weights-and-Measures', drum_at=0,
    mix=dict(Organ=(-23,-.3), Bass=(-20,0), Drums=(-19,0), Guitar=(-29,.45), Clav=(-27,-.5), Horns=(-23,.2)),
    rev=(1.0,.22,6500,.14)),
 'C': dict(name='C-source-Walc-dla-dozorcy', drum_at=0,
    mix=dict(Piano=(-23,-.25), Bass=(-22,0), Drums=(-24,.15), Choir=(-28,0), Vibes=(-23,.35), Sax=(-21,-.1)),
    rev=(2.6,.7,4800,.34)),
}

def build_record(k):
    spec = SOURCE[k]; folder = D / f'{k}-Source-Record.logicx/Media/Audio Files'
    stems = {}
    for name, (lvl, p) in spec['mix'].items():
        f = folder / (f'{name}.wav' if name.endswith('_1') else f'{name}_bip.wav')
        x, sr = sf.read(f, always_2d=True); assert sr == SR
        if name == 'Drums' and spec['drum_at']:
            x = np.vstack([np.zeros((int(spec['drum_at'] * SR), 2)), x])
        x = pan(level(x, lvl), p)
        if name in ('Guitar', 'Clav'): x = lp(x, 7000)
        if name == 'Sax': x = sat(peak(x, 500, 1600, 2), 1.6, .5)
        if name == 'Drums': x = sat(lp(x, 9000), 1.8, .7)
        stems[name] = x
    n = max(len(x) for x in stems.values()) + SR
    pad = lambda x: np.vstack([x, np.zeros((n - len(x), 2))])
    full = sum(pad(x) for x in stems.values())
    nodrum = full - pad(stems['Drums']) * (1 - db(-15))
    ir = room(*spec['rev'][:3]); wet = spec['rev'][3]
    t = np.arange(n) / SR
    wow = t + .0009 * np.sin(2 * np.pi * .55 * t) / 1.0 + .00012 * np.sin(2 * np.pi * 7.3 * t)
    def tape(x):
        x = reverb(x, ir, wet)
        x = np.stack([np.interp(wow, t, x[:, i]) for i in range(2)], 1)
        x = lp(hp(x, 45), 11500)
        x = peak(x, 250, 900, 1.5)
        return sat(x, 1.5, .8)
    a, b = tape(full), tape(nodrum)
    g = db(-18 - pyln.Meter(SR).integrated_loudness(a))
    return limiter(a * g, db(-1)), b * g

# ------------------------------------------------------------------ Stage B: crate work
def swung(b, sw):
    i = np.floor(b + 1e-6); f = b - i
    f = np.interp(f, [0, .5, 1], [0, sw, 1])
    return i + f

def chop(rec, c, spec):
    bar, beat, at, length = spec[:4]; flag = spec[4] if len(spec) > 4 else None
    r = 2 ** (c['semis'] / 12); spb = 60 / c['bpm']
    t0 = (bar * c['src_beats'] + beat) * 60 / c['src_bpm']
    dur = (swung(at + length, c['swing']) - swung(at, c['swing'])) * spb
    n = int(dur * SR); pos = np.arange(n) * r
    if flag == 'stop':
        x = np.arange(n) / n
        rate = r * np.clip(1 - np.clip((x - .25) / .75, 0, 1) ** 1.6, .03, 1)
        pos = np.concatenate([[0], np.cumsum(rate[:-1])])
    pos = pos + max(0, t0 - .004) * SR
    if flag == 'rev': pos = pos[::-1]
    idx = np.arange(int(pos.min()), int(pos.max()) + 3)
    idx = idx[idx < len(rec)]
    y = np.stack([np.interp(pos, idx, rec[idx, i]) for i in range(2)], 1)
    fi, fo = int(.003 * SR), int(.012 * SR)
    y[:fi] *= np.linspace(0, 1, fi)[:, None]; y[-fo:] *= np.linspace(1, 0, fo)[:, None]
    return y

def mpc(x):
    y = resample_poly(resample_poly(x, 13, 24, axis=0), 24, 13, axis=0)[:len(x)]   # ~26 kHz sampler
    step = np.abs(y).max() / 2048
    return np.round(y / step) * step                                                # ~12 bit

def chop_bus(rec, c, total):
    buf = np.zeros((int(total * SR), 2)); spb = 60 / c['bpm']
    sections = {}
    for n, pat, i, flag, *_ in beats.timeline(c):
        for spec in c['chops'][pat][i]:
            y = chop(rec, c, spec)
            y = sat(mpc(y), 1.7, .6) if len(y) > 100 else y
            if flag == 'full':  y = peak(hp(y, 170), 1800, 5000, 1.5)
            elif flag == 'verse':  y = lp(hp(y, 180), 4200) * db(-2.5)
            elif flag == 'verse2': y = lp(hp(y, 260), 7500) * db(-2.0)
            elif flag == 'break':  y = hp(y, 55) * db(1.0)
            elif flag == 'intro':  y = lp(hp(y, 320, 2), 3200, 3) * db(-1.0)
            else: y = lp(hp(y, 120), 8000)
            place(buf, y, (n * 4 + swung(spec[2], c['swing'])) * spb)
    # turntable: cut the hook's first hit back and forth on the way out of the intro, break and last verse
    first = c['chops']['hook'][0][0]
    grab = chop(rec, c, (first[0], first[1], 0, 1.5))
    rows = list(beats.timeline(c))
    for n, pat, i, flag, sec, j, bars in rows:
        if j != bars - 1 or flag not in ('intro', 'break', 'verse2'): continue
        m = int(spb * SR); t = np.arange(m) / m
        pos = (.07 + .16 * np.abs(np.sin(np.pi * t * 3)) * (1 - .3 * t)) * SR
        y = np.stack([np.interp(pos, np.arange(len(grab)), grab[:, k]) for k in range(2)], 1)
        gate = uniform_filter1d(((np.sin(2 * np.pi * t * 6 + .6) > -.55)).astype(float), int(.004 * SR))
        y = hp(y, 350) * (gate * np.minimum(1, (1 - t) * 30))[:, None] * 1.25
        s = int((n * 4 + 3) * spb * SR)
        buf[s:s + m] *= .15
        place(buf, y, (n * 4 + 3) * spb)
    return buf

def shot(path):
    p = LIB / path
    try:
        x, sr = sf.read(p, always_2d=True)
    except Exception:
        w = CACHE / (p.stem + '.wav')
        if not w.exists(): subprocess.run(['afconvert', '-f', 'WAVE', '-d', 'LEI24@48000', str(p), str(w)], check=True)
        x, sr = sf.read(w, always_2d=True)
    if sr != SR: x = resample_poly(x, SR, sr, axis=0)
    if x.shape[1] == 1: x = x.repeat(2, 1)
    m = np.abs(x).max(1); start = np.argmax(m > m.max() * .03)
    x = x[max(0, start - 24):]
    return x / np.abs(x).max()

def tune(x, semis):
    r = 2 ** (semis / 12); pos = np.arange(0, len(x) - 1, r)
    return np.stack([np.interp(pos, np.arange(len(x)), x[:, i]) for i in range(2)], 1)
def shorten(x, secs, tail=.03):
    n = min(len(x), int(secs * SR)); y = x[:n].copy(); f = min(n, int(tail * SR))
    y[-f:] *= np.linspace(1, 0, f)[:, None]; return y
def layer(*parts):
    n = max(len(x) for x, g in parts); out = np.zeros((n, 2))
    for x, g in parts: out[:len(x)] += x * g
    return out / np.abs(out).max()

def S(kit, what): return shot(f'{kit}/{what} - {kit}.aif')
MB, DF = 'Mixed Boom Bap', 'Dusty Fingers'

def kit(k):
    mk = lambda i: S(MB, f'Kick {i}')
    if k == 'A':
        kick = layer((mk(4), 1), (mk(3), .7)); snare = layer((S(DF,'Snare 1'), 1), (S(MB,'Snare 1'), .75))
        kick = shorten(sat(kick, 2.0), .42, .15); snare = shorten(sat(snare, 1.8), .5, .2)
    elif k == 'B':
        kick = layer((mk(4), 1), (mk(5), .45)); snare = layer((S(MB,'Snare 1'), 1), (S(DF,'Snare 2'), .7))
        kick = shorten(sat(kick, 2.2), .30, .1); snare = shorten(sat(snare, 2.0), .34, .12)
    else:
        kick = layer((mk(3), 1), (S(DF,'Kick 1'), .7)); snare = layer((S(DF,'Snare 3'), 1), (S(MB,'Snare 2'), .6), (S(DF,'Rim'), .35))
        kick = shorten(sat(tune(kick, -1), 1.8), .45, .18); snare = shorten(sat(tune(snare, -2), 1.7), .45, .18)
    hats = [shorten(S(DF,'Hi-Hat 1'), .16), shorten(S(DF,'Hi-Hat 2'), .16)]
    return dict(kick=kick, snare=snare, hat=hats, open=shorten(S(DF,'Hi-Hat Open'), .34, .15),
                shaker=[shorten(S(DF,'Shaker 1'), .2), shorten(S(DF,'Shaker 2'), .2)],
                ride=shorten(S(DF,'Ride'), 1.1, .5), rim=S(DF,'Rim'), crash=shorten(S(DF,'Crash'), 2.0, 1.0),
                clap=shorten(S(DF,'Clap 1'), .3, .1))

# beat positions, alternated bar by bar
PAT = {
 'A': dict(kick=[[(0,1),(.75,.45),(2.25,.55),(2.5,.95)], [(0,1),(1.75,.5),(2.5,.95),(3.75,.4)]],
           ghost=[[(3.75,.16)], [(2.25,.13),(3.25,.12)]], hat=[x*.5 for x in range(8)]),
 'B': dict(kick=[[(0,1),(.75,.6),(2.25,.8),(2.75,.7)], [(0,1),(.5,.5),(1.75,.65),(2.5,.9),(3.75,.5)]],
           ghost=[[(1.75,.2),(2.25,.15),(3.75,.22)], [(.75,.14),(2.25,.2),(3.5,.16)]], hat=[x*.5 for x in range(8)]),
 'C': dict(kick=[[(0,1),(2.5,.85)], [(0,1),(1.75,.45),(2.5,.85),(2.75,.5)]],
           ghost=[[(3.75,.12)], [(1.75,.1),(3.5,.11)]], hat=[x*.5 for x in range(8)]),
}

def drums(c, total):
    k = c['key']; K = kit(k); spb = 60 / c['bpm']
    bus = {n: np.zeros((int(total * SR), 2)) for n in ('Kick', 'Snare', 'Percussion')}
    kicks = []
    def hit(b, x, n, beat, vel, late=0.0, swing=True, p=0.0):
        t = (n * 4 + (swung(beat, c['swing']) if swing else beat)) * spb + late + rng.normal(0, .0025)
        place(bus[b], pan(x, p) if p else x, max(0, t), vel * db(rng.normal(0, .5)))
    for n, pat, i, flag, sec, j, bars in beats.timeline(c):
        P = PAT[k]; v = i if i < 2 else i % 2
        last = j == bars - 1
        if flag == 'intro':
            if last:                                            # pickup into the first hook
                for bt, vel in ((3.0,.35),(3.5,.55),(3.75,.8)): hit('Snare', K['snare'], n, bt, vel)
            continue
        if flag == 'break':
            for bt in (1, 3): hit('Percussion', K['rim'], n, bt, .22, .012)
            if k != 'A':
                for q in range(8): hit('Percussion', K['shaker'][q % 2], n, q * .5, .11 if q % 2 else .07, p=.3)
            if last:
                hit('Kick', K['kick'], n, 2.5, .8)
                for bt, vel in ((3.0,.4),(3.5,.65),(3.75,.9)): hit('Snare', K['snare'], n, bt, vel)
            continue
        if flag == 'end' and j == bars - 1:
            hit('Kick', K['kick'], n, 0, 1); hit('Percussion', K['crash'], n, 0, .3); continue
        drop = (flag == 'verse' and j == bars - 1)              # leave the rapper a hole
        for bt, vel in P['kick'][v]:
            if drop and bt > 1: continue
            if flag == 'end' and bt > 2.6: continue
            hit('Kick', K['kick'], n, bt, vel); kicks.append((n * 4 + swung(bt, c['swing'])) * spb)
        for bt in (1, 3):
            if drop and bt == 3: continue
            if flag == 'end' and bt == 3: continue
            hit('Snare', K['snare'], n, bt, 1.0, .011 if k != 'B' else .006)   # snare leans back
            if flag == 'full' and k == 'B': hit('Percussion', K['clap'], n, bt, .22, .014)
        for bt, vel in P['ghost'][v]:
            if not drop: hit('Snare', K['snare'], n, bt, vel)
        if j % 4 == 3 and flag == 'full':                        # turnaround
            hit('Kick', K['kick'], n, 3.5, .6); hit('Snare', K['snare'], n, 3.75, .4)
        for q, bt in enumerate(P['hat']):
            if drop and bt > 2: continue
            accent = .30 if q % 2 == 0 else .17
            if k == 'C' and flag == 'full':
                if q % 2 == 0: hit('Percussion', K['ride'], n, bt, .11, p=.35)
            if bt == 3.5 and i % 2 == 1 and flag != 'verse':
                hit('Percussion', K['open'], n, bt, .22, p=-.2)
            else:
                hit('Percussion', K['hat'][q % 2], n, bt, accent * (.75 if k == 'C' else 1), p=-.22)
        if flag in ('full', 'verse2') and k in ('B', 'C'):
            for q in range(16):
                hit('Percussion', K['shaker'][q % 2], n, q * .25, (.13 if q % 4 == 2 else .055), swing=False, p=.35)
        if flag == 'full' and j == 0: hit('Percussion', K['crash'], n, 0, .14)
    return bus, kicks

def duck(x, times, depth, rel=.16):
    g = np.ones(len(x))
    for t in times:
        s = int(t * SR); n = min(int(rel * SR), len(x) - s)
        if n > 0: g[s:s+n] = np.minimum(g[s:s+n], 1 - depth * (1 - np.linspace(0, 1, n) ** 2))
    g = uniform_filter1d(g, int(.004 * SR))
    return x * g[:, None]

def crackle(total):
    n = int(total * SR); x = np.zeros((n, 2))
    for ch in range(2):
        idx = rng.integers(0, n, int(total * 9)); x[idx, ch] = rng.standard_normal(len(idx)) ** 3
    x = lp(hp(x, 900), 7000) + lp(hp(rng.standard_normal((n, 2)), 400), 5000) * .05
    return x / np.abs(x).max()

BAL = dict(A=dict(chops=-19.0, kick=-4.5, snare=-6.0, perc=-6.0, bass=-20.0),
           B=dict(chops=-19.5, kick=-4.5, snare=-6.0, perc=-6.0, bass=-19.5),
           C=dict(chops=-19.0, kick=-4.5, snare=-6.5, perc=-6.5, bass=-20.5))

def build_beat(c, rec):
    k = c['key']; spb = 60 / c['bpm']
    bars = sum(x[2] for x in c['form']); total = bars * 4 * spb + 2.5
    n = int(total * SR); fit = lambda x: np.vstack([x[:n], np.zeros((max(0, n - len(x)), 2))])
    B = BAL[k]
    ch = chop_bus(rec, c, total)
    ch = reverb(ch, room(.9, .2, 6000), .10)
    ch = level(ch, B['chops'])
    d, kicks = drums(c, total)
    kick = lp(d['Kick'], 7000) * db(B['kick'])
    kick = peak(kick, 45, 95, 1.5)
    snare = peak(peak(d['Snare'], 160, 260, 2.0), 2500, 7000, 3.0)
    snare = reverb(snare, room(.7, .13, 7000, .006), .16) * db(B['snare'])
    perc = lp(hp(d['Percussion'], 300), 13500) * db(B['perc'])
    bass, sr = sf.read(D / f'{k}-Beat.logicx/Media/Audio Files/Bass_bip.wav', always_2d=True)
    bass = fit(bass).mean(1, keepdims=True).repeat(2, 1)
    bass = level(bass, B['bass'])
    bass = lp(hp(bass, 33), 2600)
    bass = bass + .22 * hp(sat(bass, 3.5), 250)          # harmonics so small speakers hear it
    bass = duck(bass, kicks, .45)
    ch = duck(ch, kicks, .16, .20)
    noise = crackle(total) * db(-40)
    for nn, pat, i, flag, *_ in beats.timeline(c):
        if flag == 'intro': s, e = int(nn*4*spb*SR), int((nn+1)*4*spb*SR); noise[s:e] *= 2.6
    stems = dict(Chops=fit(ch + noise), Kick=kick, Snare=snare, Percussion=perc)
    mix = sum(stems.values()) + bass
    mix = hp(mix, 30, 3)
    # glue compression: slow enough to leave the transients alone
    env = np.sqrt(uniform_filter1d((mix ** 2).mean(1), int(.03 * SR)))
    thr = np.percentile(env, 75)
    gain = np.minimum(1, (thr / (env + 1e-9)) ** .25)
    mix = mix * uniform_filter1d(gain, int(.08 * SR))[:, None]
    low = lp(mix, 140, 4); mix = low.mean(1, keepdims=True) + (mix - low)   # mono low end
    end = bars * 4 * spb + 1.8
    fade = np.clip((end - np.arange(n) / SR) / 1.2, 0, 1)
    mix = (mix * fade[:, None])[:int(end * SR)]
    stems['Bass-processed'] = bass
    return master(mix), stems

if __name__ == '__main__':
    only = sys.argv[1:] or ['A', 'B', 'C']
    for c in beats.BEATS:
        k = c['key']
        if k not in only: continue
        full, clean = build_record(k)
        save(OUT / 'sources' / f"{SOURCE[k]['name']}.wav", full)
        # The reduced-drum copy the chops are cut from (same take, drums 15 dB down).
        save(OUT / 'sources' / f"{SOURCE[k]['name']}-sampling-copy.wav", clean, 'FLOAT')
        mix, stems = build_beat(c, clean)
        name = f"{k}-{c['title'].replace(' ', '-')}"
        save(OUT / 'demos' / f'{name}.wav', mix)
        mp3(OUT / 'demos' / f'{name}.wav', OUT / 'demos' / f'{name}.mp3')
        top = max(np.abs(x).max() for x in stems.values())
        for s, x in stems.items():
            save(OUT / 'stems' / k / f'{k}-{s}.wav', x * min(1, .9 / top))
        print(name, round(len(mix) / SR, 1), 's', {s: round(float(20*np.log10(active_rms(x))), 1) for s, x in stems.items()})
