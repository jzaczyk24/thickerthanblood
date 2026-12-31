"""Stage A: three fictional source records, written as performances (MIDI)."""
import random, sys
from pathlib import Path
import mido

OUT = Path(sys.argv[1]); TPB = 480
R = random.Random(2002)

def N(s):
    p = {'C':0,'D':2,'E':4,'F':5,'G':7,'A':9,'B':11}[s[0]]; i = 1
    while s[i] in '#b':
        p += 1 if s[i] == '#' else -1; i += 1
    return p + 12 * (int(s[i:]) + 1)

class Song:
    def __init__(self, name, bpm, beats):
        self.name, self.bpm, self.beats = name, bpm, beats
        self.tracks = {}
    def add(self, tr, bar, beat, note, dur, vel, late=0.0, jit=0.012):
        t = self.tracks.setdefault(tr, [])
        start = bar * self.beats + beat + late + R.gauss(0, jit)
        start = max(0, start)
        n = N(note) if isinstance(note, str) else note
        v = int(max(12, min(124, vel + R.randint(-5, 5))))
        t.append((int(start * TPB), 1, mido.Message('note_on', note=n, velocity=v)))
        t.append((int((start + max(0.05, dur + R.uniform(-.02, .02))) * TPB), 0, mido.Message('note_off', note=n, velocity=0)))
    def cc(self, tr, bar, beat, val, num=11):
        t = self.tracks.setdefault(tr, [])
        t.append((int((bar * self.beats + beat) * TPB), 0, mido.Message('control_change', control=num, value=int(val))))
    def swell(self, tr, bar, lo, hi, beats=None):
        beats = beats or self.beats
        for k in range(17):
            x = k / 16
            y = lo + (hi - lo) * (1 - abs(2 * x - 1.15) if x < .575 else max(0, 1 - (x - .575) * 1.9))
            self.cc(tr, bar, x * beats * .98, max(lo, min(127, y)))
    def save(self):
        order = list(self.tracks)
        for i, tr in enumerate(order):
            f = mido.MidiFile(ticks_per_beat=TPB)
        f = mido.MidiFile(ticks_per_beat=TPB)
        meta = mido.MidiTrack(); f.tracks.append(meta)
        meta.append(mido.MetaMessage('set_tempo', tempo=mido.bpm2tempo(self.bpm), time=0))
        meta.append(mido.MetaMessage('time_signature', numerator=self.beats, denominator=4, time=0))
        ch = 0
        for name in order:
            track = mido.MidiTrack(); f.tracks.append(track)
            track.append(mido.MetaMessage('track_name', name=name, time=0))
            c = 9 if name == 'Drums' else 0
            prog = {'Violins':40,'Violas':41,'Cellos':42,'Piano':0,'Bass':33,'Vibes':11,'Flute':73,'Horns':61,
                    'Organ':18,'Guitar':28,'Clav':7,'Choir':52,'Sax':67}.get(name)
            if prog is not None:
                track.append(mido.Message('program_change', channel=c, program=prog, time=0))
            last = 0
            for tick, _, msg in sorted(self.tracks[name], key=lambda e: (e[0], e[1])):
                track.append(msg.copy(time=tick - last, channel=c)); last = tick
        f.save(OUT / f'{self.name}.mid')
        print(self.name, {k: sum(1 for e in v if e[2].type == 'note_on') for k, v in self.tracks.items()})

# ---------------------------------------------------------------- A
# "La stanza del notaio" - fictional 1972 Italian crime-film cue. C minor, 96.
def source_a():
    s = Song('A-Source', 96, 4)
    A = [  # bass, violins(top), viola, cello, piano voicing
        ('C2',  'G4',  'Eb4', 'C3',  ['C3','G3','D4','Eb4']),
        ('Ab1', 'D5',  'C4',  'Ab2', ['Ab2','G3','C4','D4']),
        ('F2',  'G4',  'Ab3', 'F3',  ['F3','Ab3','Eb4','G4']),
        ('G1',  'Eb5', 'B3',  'G2',  ['G2','F3','Ab3','B3','Eb4']),
        ('Bb1', 'D5',  'Eb4', 'Bb2', ['Bb2','Eb3','G3','D4']),
        ('A1',  'C5',  'Eb4', 'A2',  ['A2','G3','C4','Eb4']),
        ('Ab1', 'Bb4', 'C4',  'Ab2', ['Ab2','G3','Bb3','C4','Eb4']),
        ('G1',  'Ab4', 'B3',  'G2',  ['G2','F3','Ab3','B3','D4']),
    ]
    B = [
        ('Db2', 'F5',  'Ab4', 'Db3', ['Db3','Ab3','C4','Eb4','F4']),
        ('C2',  'Eb5', 'G4',  'C3',  ['C3','Bb3','D4','Eb4']),
        ('Db2', 'C5',  'F4',  'Ab2', ['Db3','F3','Ab3','C4']),
        ('Bb1', 'C5',  'Db4', 'F3',  ['Bb2','Ab3','C4','Db4','F4']),
        ('Gb1', 'C5',  'Bb3', 'Db3', ['Gb2','F3','Bb3','C4']),
        ('F1',  'Bb4', 'Ab3', 'C3',  ['F2','Eb3','Ab3','Bb3']),
        ('Ab1', 'G4',  'C4',  'Eb3', ['Ab2','G3','Bb3','C4']),
        ('G1',  'B4',  'F4',  'D3',  ['G2','F3','B3','Eb4','Ab4']),
    ]
    form = A + A + B + A
    for bar, (bs, vn, va, vc, pno) in enumerate(form):
        sec = bar // 8  # 0 intro statement, 1 full, 2 B, 3 return
        lo, hi = [(54, 92), (64, 108), (72, 124), (68, 116)][sec]
        for tr, note in (('Violins', vn), ('Violas', va), ('Cellos', vc)):
            s.add(tr, bar, 0, note, 3.96, 62 + sec * 8, late=.02 if tr == 'Violins' else 0)
            s.swell(tr, bar, lo, hi)
        if sec >= 1:
            s.add('Violins', bar, 0, N(vn) - 12, 3.9, 54 + sec * 6)
        # violin appoggiatura pickups into the next bar
        if bar % 8 in (1, 3, 5) and sec >= 1:
            s.add('Violins', bar, 3.0, N(vn) + 2, .45, 70)
            s.add('Violins', bar, 3.5, N(vn) + 3, .42, 78)
        # upright piano: low, sparse, behind the beat
        roll = 0
        for i, note in enumerate(pno):
            s.add('Piano', bar, 0 + i * .025, note, 1.3, 76 - i * 2, late=.015)
        for note in pno[1:]:
            s.add('Piano', bar, 2.5, note, .35, 50, late=.03)
        if bar % 4 == 3:
            for k, note in enumerate(pno[-3:]):
                s.add('Piano', bar, 3.25 + k * .22, N(note) + 12, .3, 58 + k * 5)
        # electric bass: melodic, film-library style
        nxt = N(form[(bar + 1) % len(form)][0])
        s.add('Bass', bar, 0, bs, 1.35, 104)
        s.add('Bass', bar, 1.5, N(bs) + 12, .28, 72)
        s.add('Bass', bar, 2.0, N(bs) + 7, .7, 88)
        s.add('Bass', bar, 3.0, N(bs) + 10 if bar % 2 else N(bs) + 12, .45, 78)
        s.add('Bass', bar, 3.5, nxt + (1 if nxt < N(bs) else -1), .45, 84)
        # drums: brushes-light, sidestick
        if bar >= 4:
            for q in range(8):
                s.add('Drums', bar, q * .5 + (.06 if q % 2 else 0), 51 if sec == 2 else 42, .2, 58 if q % 2 == 0 else 40)
            s.add('Drums', bar, 0, 36, .3, 84); s.add('Drums', bar, 2.5, 36, .3, 70)
            for b in (1, 3):
                s.add('Drums', bar, b, 37 if sec < 2 else 38, .2, 74)
            if bar % 8 == 7:
                for k, (pos, n) in enumerate([(3.0, 48), (3.25, 47), (3.5, 45), (3.75, 43)]):
                    s.add('Drums', bar, pos, n, .2, 62 + k * 8)
    # vibraphone: a three-note question, answered an octave of silence later
    for start in (4, 8, 12, 28):
        for rel, beat, note, d in [(0,1.5,'G4',.5),(0,2.0,'Bb4',.5),(0,2.5,'D5',1.4),
                                   (1,1.5,'C5',.5),(1,2.0,'G4',1.6),
                                   (2,1.5,'Ab4',.5),(2,2.0,'C5',.5),(2,2.5,'Eb5',1.4),
                                   (3,.75,'D5',.25),(3,1.0,'B4',2.2)]:
            s.add('Vibes', start + rel, beat, note, d, 74)
    # flute in the B section and on the last statement
    for bar, beat, note, d, v in [
        (16,.5,'C5',1.5,80),(16,2,'Eb5',.5,74),(16,2.5,'F5',1.4,86),
        (17,0,'G5',2.6,92),(17,3,'D5',.9,70),
        (18,.5,'Eb5',1.0,82),(18,1.5,'F5',.5,76),(18,2,'C5',1.9,82),
        (19,.5,'Db5',1.0,80),(19,1.5,'C5',.5,70),(19,2,'Ab4',1.8,76),
        (20,.5,'Bb4',.5,78),(20,1,'C5',.5,82),(20,1.5,'F5',2.4,94),
        (21,1,'Eb5',.5,80),(21,1.5,'Bb4',2.3,76),
        (22,.5,'C5',1.5,82),(22,2,'Bb4',.5,70),(22,2.5,'G4',1.4,74),
        (23,.5,'Ab4',.75,80),(23,1.25,'B4',.75,86),(23,2,'D5',.5,90),(23,2.5,'F5',1.4,96),
        (24,0,'Eb5',3.5,88)]:
        s.add('Flute', bar, beat, note, d, v)
    # trumpet stabs: film-noir punctuation
    for bar in (11, 15, 23, 27, 31):
        for note in ('D4', 'F4', 'B4'):
            s.add('Horns', bar, 2.5, note, .22, 96); s.add('Horns', bar, 3.0, note, .8, 108)
    s.save()

# ---------------------------------------------------------------- B
# "Weights and Measures" - fictional 1971 organ-combo funk 45. E dorian, 108.
def source_b():
    s = Song('B-Source', 108, 4)
    V = {'Em9':  (['G3','B3','D4','F#4'], 'E2'),
         'A13':  (['G3','C#4','F#4','B4'], 'A1'),
         'Cmaj9':(['E3','B3','D4','G4'], 'C2'),
         'B7#9': (['D#3','A3','D4','F#4'], 'B1'),
         'Am11': (['G3','C4','D4','E4'], 'A1'),
         'F13':  (['Eb3','A3','D4','G4'], 'F2')}
    A = ['Em9','A13','Em9','A13','Em9','A13','Cmaj9','B7#9']
    Bs = ['Am11','Am11','Em9','Em9','F13','F13','Cmaj9','B7#9']
    form = A + A + Bs + A
    for bar, c in enumerate(form):
        chord, root = V[c]; r = N(root); sec = bar // 8; turn = bar % 8 == 7
        # organ: chops on the off beats, one held swell every other bar
        if bar % 2 == 0:
            for note in chord:
                s.add('Organ', bar, 0, note, 1.4, 86)
                s.add('Organ', bar, 1.75, note, .18, 96)
                s.add('Organ', bar, 2.5, note, .18, 82)
                s.add('Organ', bar, 3.5, note, .4, 92)
        else:
            for note in chord:
                s.add('Organ', bar, .5, note, .18, 84)
                s.add('Organ', bar, 1.5, note, .2, 98)
                s.add('Organ', bar, 2.25, note, 1.6, 74)
        s.swell('Organ', bar, 74, 118)
        # bass: the riff
        line = ([(0,0,.4,112),(.75,12,.2,70),(1.0,10,.35,92),(1.75,7,.2,76),(2.5,0,.2,100),
                 (2.75,3,.2,84),(3.0,5,.4,96),(3.5,6,.22,80),(3.75,7,.22,90)] if bar % 2 == 0 else
                [(0,0,.6,110),(1.25,0,.2,70),(1.5,12,.2,88),(2.0,10,.45,94),(2.75,7,.2,82),
                 (3.25,3,.2,86),(3.5,2,.22,84),(3.75,1,.22,90)])
        for pos, iv, d, v in line:
            if turn and pos >= 3: continue
            s.add('Bass', bar, pos, r + iv, d, v, late=.008)
        if turn:
            for k, iv in enumerate([12, 10, 7, 6]):
                s.add('Bass', bar, 3 + k * .25, r + iv, .22, 90 + k * 6)
        # guitar: muted 16th scratch, accents on the "a"
        if bar >= 2:
            for k in range(16):
                if k in (0, 1, 5, 8, 9, 13): continue
                acc = k in (3, 7, 11, 14)
                for j, note in enumerate(chord[1:3]):
                    s.add('Guitar', bar, k * .25 + (.02 if k % 2 else 0) + j * .006, N(note) + (12 if c != 'A13' else 0), .14 if acc else .07, 98 if acc else 52)
        # clavinet answers in even-numbered pairs
        if sec >= 1 and bar % 4 in (1, 3):
            for pos, iv in [(2.5,12),(2.75,15),(3.0,17),(3.5,19),(3.75,17)]:
                s.add('Clav', bar, pos, r + 12 + iv if r < N('C2') else r + iv, .17, 90)
        # break
        for q in range(8):
            s.add('Drums', bar, q * .5 + (.07 if q % 2 else 0), 46 if (q == 7 and bar % 2) else 42, .2, 92 if q % 2 == 0 else 62)
        for pos in ([0, .75, 2.25, 2.5] if bar % 2 == 0 else [0, .5, 2.5, 3.25]):
            s.add('Drums', bar, pos, 36, .2, 106)
        for pos, v in [(1,112),(1.75,38),(2.25,30),(3,116),(3.75,42)]:
            s.add('Drums', bar, pos, 38, .15, v, late=.01)
        if turn:
            for k, n in enumerate([38,38,48,45]):
                s.add('Drums', bar, 3 + k * .25, n, .15, 70 + k * 14)
    # horns: the sort of riff people remember
    hits = [(0,2.5,['B3','E4','G4'],.2,100),(0,3.0,['C#4','F#4','A4'],.2,104),(0,3.5,['D4','G4','B4'],.9,116),
            (1,2.0,['C#4','G4','A4'],.18,96),(1,2.75,['C#4','F#4','A4'],.7,108)]
    for start in (8, 10, 12, 24, 26, 28):
        for rel, beat, ch, d, v in hits:
            for note in ch: s.add('Horns', start + rel, beat, note, d, v)
    for bar in (7, 15, 23, 31):
        for beat, ch in [(1.5,['D#4','A4','D5']),(2.0,['D#4','A4','D5'])]:
            for note in ch: s.add('Horns', bar, beat, note, .22, 118)
    for bar in (16, 18, 20, 22):
        top = ['C4','E4','G4'] if bar < 20 else ['Eb4','A4','C5']
        if bar == 18: top = ['B3','E4','G4']
        for note in top:
            s.add('Horns', bar, 0, note, 3.4, 82)
        s.swell('Horns', bar, 60, 118)
    s.save()

# ---------------------------------------------------------------- C
# "Walc dla dozorcy" - fictional 1969 Polish jazz-noir waltz. Bb minor, 3/4, 126.
def source_c():
    s = Song('C-Source', 126, 3)
    V = [('Bb1', ['Db4','F4','A4','C5']),   # Bbm(maj9)
         ('Gb1', ['Bb3','Db4','F4','C5']),  # Gbmaj7#11
         ('Eb2', ['Gb3','Db4','F4','Bb4']), # Ebm9
         ('F1',  ['A3','Eb4','Ab4','Db5']), # F7#9b13
         ('Bb1', ['Db4','F4','Ab4','C5']),
         ('Ab1', ['C4','Eb4','G4','Bb4']),  # Abmaj9
         ('Gb1', ['Bb3','E4','Ab4','C5']),  # Gb9#11
         ('F1',  ['A3','Eb4','Gb4','Bb4'])]
    form = V + V + V + V
    for bar, (root, chord) in enumerate(form):
        sec = bar // 8; r = N(root)
        # upright piano: oom, then two dry chords; held on odd bars
        s.add('Piano', bar, 0, r + 12, .8, 82)
        if bar % 2 == 0:
            for note in chord:
                s.add('Piano', bar, 1, note, .42, 70); s.add('Piano', bar, 2, note, .3, 56, late=.04)
        else:
            for i, note in enumerate(chord):
                s.add('Piano', bar, 1 + i * .045, note, 1.9, 74)
        s.add('Bass', bar, 0, r, 1.6, 108)
        s.add('Bass', bar, 2, r + (7 if bar % 2 == 0 else 12), .5, 82)
        if bar % 4 == 3:
            s.add('Bass', bar, 2.5, r + 1, .45, 90)
        if sec >= 1:
            for note in chord[:3]:
                s.add('Choir', bar, 0, note, 2.95, 52)
            s.swell('Choir', bar, 40, 96)
        # brushes
        for pos, v in [(0,54),(1,70),(1.67,44),(2,62)]:
            s.add('Drums', bar, pos, 42, .15, v)
        s.add('Drums', bar, 0, 36, .2, 66)
        if bar % 2: s.add('Drums', bar, 2, 37, .1, 70)
    # vibes: the theme. Lopsided, a little drunk.
    theme = [(0,0,'F5',1.0),(0,1,'A5',.67),(0,1.67,'C6',1.3),
             (1,0,'Bb5',2.0),(1,2,'F5',.9),
             (2,0,'Gb5',.67),(2,.67,'F5',.33),(2,1,'Db5',1.9),
             (3,0,'Eb5',1.0),(3,1,'A4',1.0),(3,2,'Db5',.95),
             (4,0,'C5',1.67),(4,1.67,'Db5',.33),(4,2,'F5',1.0),
             (5,0,'G5',2.6),
             (6,0,'E5',1.0),(6,1,'Ab5',.67),(6,1.67,'Gb5',1.3),
             (7,0,'F5',2.8)]
    for start in (0, 8, 24):
        for rel, beat, note, d in theme:
            s.add('Vibes', start + rel, beat, N(note) - 12 if start == 24 else note, d, 78)
    # baritone sax: grunts, then a solo phrase
    for start in (8, 24):
        for rel in (1, 3, 5, 7):
            low = N(form[rel][0]) + 12
            s.add('Sax', start + rel, 2.0, low + 1, .22, 104)
            s.add('Sax', start + rel, 2.33, low, .55, 116)
    for bar, beat, note, d, v in [
        (16,0,'Bb2',.67,108),(16,.67,'Db3',.33,90),(16,1,'F3',1.9,104),
        (17,0,'Gb3',1.0,100),(17,1,'F3',.67,86),(17,1.67,'C3',1.3,94),
        (18,0,'Db3',2.4,102),(18,2.5,'Eb3',.5,88),
        (19,0,'F3',.67,108),(19,.67,'A2',.33,90),(19,1,'Eb3',1.9,100),
        (20,0,'F3',1.0,104),(20,1,'Ab3',1.0,108),(20,2,'C4',1.0,116),
        (21,0,'Bb3',2.8,108),
        (22,0,'Ab3',.67,100),(22,.67,'E3',.33,88),(22,1,'C3',1.9,96),
        (23,0,'F2',2.6,112)]:
        s.add('Sax', bar, beat, note, d, v)
    s.save()

source_a(); source_b(); source_c()
