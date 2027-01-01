#!/usr/bin/env python3
"""Title theme alternatives: writes one MIDI file per concept into midi/.

    python3 compose.py [out_dir]

Melodies are written as "Note:beats" tokens, one bar between "|" marks; every bar
is checked to add up. Each MIDI track is one instrument part (see PATCHES.md).
"""
import random
import re
import sys
from pathlib import Path

import mido

PPQ = 480
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def pitch(name):
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    acc = {"#": 1, "b": -1, "": 0}[m[2]]
    return 12 * (int(m[3]) + 1) + STEPS[m[1]] + acc


class Song:
    def __init__(self, bpm, beats_per_bar, bars, seed):
        self.bpm, self.bpb, self.bars = bpm, beats_per_bar, bars
        self.tracks = {}
        self.rng = random.Random(seed)

    def note(self, track, beat, dur, num, vel):
        self.tracks.setdefault(track, []).append((beat, dur, num, vel))

    def line(self, track, bar, text, vel, octave=0, legato=1.0, shape=True):
        """A melody starting at 1-based `bar`. "r" is a rest."""
        for i, chunk in enumerate(text.split("|")):
            at = 0.0
            for token in chunk.split():
                name, dur = token.split(":")
                dur = float(dur)
                if name != "r":
                    # Phrase shaping: downbeats and long notes lean in a little.
                    v = vel + (6 if at == 0 and shape else 0) + (4 if dur >= 2 and shape else 0)
                    self.note(track, (bar - 1 + i) * self.bpb + at, dur * legato,
                              pitch(name) + 12 * octave, v)
                at += dur
            assert abs(at - self.bpb) < 1e-6, f"{track} bar {bar + i}: {at} beats in '{chunk}'"

    def chord(self, track, bar, notes, vel, beat=0.0, dur=None, roll=0.0):
        dur = dur or self.bpb - beat
        for i, n in enumerate(notes.split()):
            self.note(track, (bar - 1) * self.bpb + beat + i * roll, dur - i * roll,
                      pitch(n), vel)

    def hits(self, track, bar, num, beats, vel, dur=0.2):
        for b in beats:
            self.note(track, (bar - 1) * self.bpb + b, dur, num, vel)

    def save(self, path):
        mid = mido.MidiFile(ticks_per_beat=PPQ)
        meta = mido.MidiTrack()
        mid.tracks.append(meta)
        meta.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(self.bpm)))
        meta.append(mido.MetaMessage("time_signature", numerator=self.bpb, denominator=4))
        meta.append(mido.MetaMessage("end_of_track", time=self.bars * self.bpb * PPQ))
        channel = 0
        for name, notes in self.tracks.items():
            drums = "drums" in name or "brushes" in name
            ch = 9 if drums else channel
            if not drums:
                channel += 2 if channel == 8 else 1
            events = []
            for beat, dur, num, vel in sorted(notes):
                jitter = self.rng.gauss(0, 0.007) if beat > 0 else 0.0
                start = max(0, round((beat + jitter) * PPQ))
                end = max(start + 30, round((beat + dur) * PPQ) - 8)
                v = max(1, min(127, int(vel + self.rng.gauss(0, 3.5))))
                events.append((start, 1, num, v))
                events.append((end, 0, num, 0))
            # Never let a repeated note's old release cut the new one.
            track = mido.MidiTrack()
            mid.tracks.append(track)
            track.append(mido.MetaMessage("track_name", name=name))
            now = 0
            for tick, on, num, v in sorted(events, key=lambda e: (e[0], e[1])):
                track.append(mido.Message("note_on" if on else "note_off", channel=ch,
                                          note=num, velocity=v, time=tick - now))
                now = tick
        mid.save(path)


# ---------------------------------------------------------------- A: Refinement
def concept_a():
    """Before Eleven, grown up: same key, tempo, piano opening and F#-C#-D sigh."""
    s = Song(76, 4, 34, seed=11)
    theme = ("F#5:1.5 C#5:0.5 D5:2 | B4:1.5 A4:0.5 F#4:2 | A4:1 D5:0.5 E5:0.5 F#5:2 | "
             "E5:3 C#5:1 | G5:1.5 F#5:0.5 D5:2 | F#5:1.5 C#5:0.5 D5:1 B4:1 | "
             "B4:0.5 D5:0.5 G5:1 F#5:1.5 E5:0.5 | C#5:2.5 r:0.5 A#4:1")
    bridge = ("B4:1 D5:1 A5:2 | G5:1.5 F#5:0.5 E5:2 | F#5:1 E5:0.5 C#5:0.5 A4:2 | "
              "D5:3 F#5:1 | G5:1 B5:1.5 A5:0.5 G5:1 | A5:2.5 E5:0.5 G5:1 | "
              "F#5:4 | E5:2 C#5:1 A#4:1")
    a_ch = [("B1", "B2", "F#3 B3 D4"), ("G1", "G2", "F#3 B3 D4"),
            ("F#1", "F#2", "A3 D4 E4"), ("E2", "E3", "A3 C#4 E4"),
            ("E2", "E3", "G3 B3 D4"), ("D2", "D3", "F#3 B3 D4"),
            ("G1", "G2", "B3 D4 F#4"), ("F#1", "F#2", "B3 C#4 E4")]
    b_ch = [("G1", "G2", "B3 D4 F#4"), ("A1", "A2", "B3 C#4 E4"),
            ("F#2", "F#3", "A3 C#4 E4"), ("B1", "B2", "A3 C#4 D4"),
            ("G1", "G2", "B3 D4 F#4"), ("A1", "A2", "C#4 E4 G4"),
            ("D2", "D3", "A3 D4 F#4"), ("F#1", "F#2", "A#3 C#4 E4")]
    # Bars 1-8: piano alone, as the current theme opens.
    s.line("piano_melody", 1, theme, 66)
    for i, (lo, hi, up) in enumerate(a_ch):
        bar = i + 1
        s.chord("piano_left", bar, lo, 46)
        for k, n in enumerate((hi + " " + up.replace("B3 C#4", "A#3 C#4")).split()):
            s.note("piano_left", i * 4 + 0.5 + k * 0.5, 3.4 - k * 0.5, pitch(n), 38 + k * 2)
    # Bars 9-16: the band arrives; the piano keeps the tune, cello answers under it.
    # Bars 17-24: the new bridge; flugelhorn sings.  25-32: everyone, theme in octaves.
    s.line("piano_melody", 9, theme, 74)
    s.line("flugelhorn", 17, bridge, 80, octave=-1, legato=0.98)
    s.line("piano_melody", 25, theme, 84)
    s.line("solo_cello", 25, theme, 86, octave=-2, legato=1.02)
    s.line("violins", 25, theme.replace("r:0.5 A#4:1", "r:0.5 C#5:1"), 70, legato=1.02)
    cello_answer = ("r:4 | r:1 D3:1 F#3:1 B3:1 | r:4 | r:1 E3:1 A3:1 C#4:1 | "
                    "B3:4 | A3:2 F#3:2 | G3:2 B3:2 | A#3:4")
    s.line("solo_cello", 9, cello_answer, 68)
    high_counter = ("D5:4 | E5:4 | C#5:4 | D5:2 E5:2 | D5:4 | E5:2 G5:2 | A5:4 | G5:2 F#5:2")
    s.line("violins", 17, high_counter, 60, shape=False)
    for section, start, chords, level in (("v", 9, a_ch, 52), ("b", 17, b_ch, 60),
                                          ("f", 25, a_ch, 70)):
        for i, (lo, hi, up) in enumerate(chords):
            bar = start + i
            notes = up.split()
            # Bar 8 of the theme: the suspension resolves as the melody reaches A#.
            sus = up == "B3 C#4 E4"
            s.chord("violas", bar, "C#4 E4" if sus else " ".join(notes[:2]), level)
            if section != "v":
                s.chord("cellos", bar, hi, level)
            # Bass: root on one, a pickup into the next bar.
            s.chord("upright_bass", bar, lo, 82, dur=1.5)
            s.chord("upright_bass", bar, lo, 66, beat=1.75, dur=0.7)
            s.chord("upright_bass", bar, hi if i % 2 else lo, 74, beat=2.5, dur=1.4)
            for k, b in enumerate((0.0, 1.5, 2.5)):
                s.chord("piano_left", bar, "A#3 C#4 E4" if sus and k == 2 else up,
                        44 + (level - 52) // 2 - k * 3,
                        beat=b, dur=1.3 if k < 2 else 1.5, roll=0.018)
            s.chord("piano_left", bar, lo, 52, dur=3.9)
            kick = [0.0, 1.75, 2.5] if i % 2 == 0 else [0.0, 2.25, 2.5]
            s.hits("drums", bar, 36, kick, 88 if section != "v" else 78)
            s.hits("drums", bar, 38 if section != "v" else 37, [1.0, 3.0],
                   86 if section != "v" else 70)
            for k in range(8):
                swung = k * 0.5 + (0.08 if k % 2 else 0.0)
                s.hits("drums", bar, 51 if section == "f" else 42, [swung],
                       54 if k % 2 == 0 else 34)
        s.hits("drums", start, 49, [0.0], 52 if section != "f" else 66, dur=2.0)
    for bar, n in ((12, "C#6"), (16, "A#5"), (20, "F#6"), (28, "E6")):
        s.note("vibraphone", (bar - 1) * 4 + 2.0, 2.0, pitch(n), 46)
    # Fill into the last statement.
    for k, b in enumerate((2.0, 2.5, 3.0, 3.25, 3.5, 3.75)):
        s.hits("drums", 24, 38, [b], 50 + k * 10)
    # Bars 33-34: everything stops; the sigh once more, alone, unresolved.
    s.line("piano_melody", 33, "F#5:1.5 C#5:0.5 D5:2 | r:4", 58)
    s.chord("piano_left", 33, "G1 G2 F#3 B3", 42, dur=5.0, roll=0.06)
    s.chord("piano_left", 34, "F#2 C#3 B3", 36, beat=1.0, dur=3.0, roll=0.08)
    s.chord("cellos", 33, "G2", 40, dur=8.0)
    s.theme, s.bridge, s.a_ch, s.b_ch = theme, bridge, a_ch, b_ch
    return s


# ---------------------------------------------------- A2: A with a hip hop beat
def concept_a2():
    """A with more weight: the opening sigh fades into a slow boom bap beat."""
    s = concept_a()
    del s.tracks["drums"]
    # Root of each bar from 5 to 32: the theme's second half, theme, bridge, theme.
    theme = [35, 31, 30, 40, 40, 38, 31, 30]
    bridge = [31, 33, 42, 35, 31, 33, 38, 30]
    roots = theme[4:] + theme + bridge + theme
    for bar in range(3, 33):
        i = bar - 1
        level = {3: 0.55, 4: 0.75}.get(bar, 1.0)  # creeping in under the sigh
        kick = [0.0, 0.75, 2.5] if i % 2 == 0 else [0.0, 1.75, 2.25]
        s.hits("beat_drums", bar, 36, kick, int(108 * level))
        s.hits("beat_drums", bar, 38, [1.02, 3.02], int(104 * level))
        for k in range(8):
            s.hits("beat_drums", bar, 42, [k * 0.5 + (0.1 if k % 2 else 0)],
                   int((66 if k % 2 == 0 else 42) * level))
        if bar >= 5:
            low = roots[bar - 5]
            s.note("beat_bass", i * 4, 0.7, low, 100)
            s.note("beat_bass", i * 4 + 0.75, 0.9, low, 82)
            s.note("beat_bass", i * 4 + 2.5, 1.2, low, 90)
    for k, b in enumerate((3.0, 3.25, 3.5, 3.75)):  # into the last statement
        s.hits("beat_drums", 24, 38, [b], 56 + k * 12)
    return s


# ------------------------------------- A4: the last statement, and A on piano alone
def concept_a4():
    """A2 plus the parts that lift the last statement: horn below, piano above."""
    s = concept_a2()
    a = concept_a()
    s.line("flugelhorn_final", 25, a.theme.replace("r:0.5 A#4:1", "r:0.5 A#4:1"), 84,
           octave=-1, legato=1.0)
    s.line("piano_octave", 25, a.theme, 68, octave=1)
    return s


def concept_ap():
    """A for one pianist: the same melody, harmony and form, no production."""
    a = concept_a()
    s = Song(76, 4, 34, seed=12)
    t = "piano_solo"
    for bar, (lo, hi, up) in enumerate(a.a_ch, 1):  # the opening, as arranged
        s.chord(t, bar, lo, 46)
        for k, n in enumerate((hi + " " + up.replace("B3 C#4", "A#3 C#4")).split()):
            s.note(t, (bar - 1) * 4 + 0.5 + k * 0.5, 3.4 - k * 0.5, pitch(n), 38 + k * 2)
    s.line(t, 1, a.theme, 66)

    def rolling(start, chords, vel):
        """Left hand: bass, then the chord opening upward and back."""
        for i, (lo, hi, up) in enumerate(chords):
            beat = (start + i - 1) * 4
            low, mid = pitch(lo.split()[0]) + 12, pitch(hi)
            notes = [pitch(n) for n in up.replace("B3 C#4", "A#3 C#4").split()]
            s.note(t, beat, 4.0, low, vel + 6)
            for k, n in enumerate([mid] + notes + [notes[1], notes[0]]):
                s.note(t, beat + 0.5 * (k + 1), min(1.5, 3.5 - 0.5 * k), n, vel - 4 + k % 3 * 2)

    s.line(t, 9, a.theme, 74)
    rolling(9, a.a_ch, 44)
    s.line(t, 17, a.bridge, 78)
    rolling(17, a.b_ch, 46)
    s.line(t, 25, a.theme, 86)
    s.line(t, 25, a.theme, 66, octave=1)
    rolling(25, a.a_ch, 54)
    s.line(t, 33, "F#5:1.5 C#5:0.5 D5:2 | r:4", 56)  # the sigh, unresolved
    s.chord(t, 33, "G1 G2 F#3 B3", 40, dur=5.0, roll=0.06)
    s.chord(t, 34, "F#2 C#3 B3", 34, beat=1.0, dur=3.0, roll=0.08)
    return s


# ---------------------------------------------------------- B: Reinterpretation
def concept_b():
    """The theme reheard as a 1970s soul record, then sampled from the $50 stereo.

    Bars 1-16 are the "source record" (src_ tracks). The beat's own drums and
    bass (beat_ tracks) play on the same grid; mix.py chops the source for it.
    """
    s = Song(88, 4, 16, seed=22)
    tune = ("r:0.5 F#5:1 C#5:0.5 D5:2 | r:0.5 B4:1 A4:0.5 F#4:1.5 A4:0.5 | "
            "B4:1.5 D5:0.5 G5:2 | F#5:1.5 E5:0.5 C#5:2 | "
            "r:0.5 F#5:1 C#5:0.5 E5:1 D5:1 | r:0.5 D5:1 B4:0.5 A5:2 | "
            "G5:1 F#5:0.5 D5:0.5 E5:1.5 C#5:0.5 | D5:3 r:1")
    turn = ("G5:1.5 A5:0.5 B5:2 | A#5:1 F#5:1 C#5:2 | D5:1.5 E5:0.5 F#5:1 D5:1 | "
            "B4:2 E5:1 G5:1 | F#5:1.5 C#5:0.5 D5:2 | G5:1 F#5:0.5 D5:0.5 Bb4:2 | "
            "C#5:1 E5:1 G5:1 B5:1 | A5:4")
    chords = [("G1", "B3 D4 F#4 A4"), ("F#1", "A3 C#4 E4"), ("E2", "G3 B3 D4 F#4"),
              ("A1", "G3 B3 D4 F#4"), ("D2", "F#3 A3 C#4 E4"), ("B1", "A3 C#4 D4 F#4"),
              ("E2", "G3 B3 D4"), ("D2", "F#3 A3 C#4 E4"),
              ("G1", "B3 D4 F#4 A4"), ("F#1", "A#3 C#4 E4"), ("B1", "A3 C#4 D4 F#4"),
              ("E2", "G3 B3 D4 F#4"), ("G1", "B3 D4 F#4"), ("G1", "Bb3 D4 E4"),
              ("A1", "B3 D4 E4 G4"), ("A1", "G3 C#4 E4")]
    s.line("src_vibes_lead", 1, tune, 78)
    s.line("src_flute", 9, turn, 74)
    s.line("src_vibes_lead", 9, turn, 58, octave=-1)
    horn_answers = ("r:4 | r:4 | r:4 | r:2 A4:0.5 B4:0.5 D5:1 | r:4 | r:4 | r:4 | "
                    "r:1 A4:0.5 A4:0.5 D5:0.5 E5:0.5 F#5:1")
    s.line("src_horns", 1, horn_answers, 84)
    s.line("src_strings", 9, "B4:4 | A#4:4 | A4:4 | G4:4 | B4:4 | Bb4:4 | D5:4 | C#5:4", 66,
           shape=False)
    for i, (root, up) in enumerate(chords):
        bar = i + 1
        s.chord("src_rhodes", bar, up, 62, dur=1.9, roll=0.03)
        s.chord("src_rhodes", bar, up, 50, beat=2.5, dur=1.4, roll=0.02)
        top = up.split()[-2:]
        for b in (1.0, 3.0):
            s.chord("src_guitar", bar, " ".join(top), 58, beat=b, dur=0.25)
        low = pitch(root)
        for b, d, n, v in ((0.0, 1.25, low, 92), (1.5, 0.4, low + 12, 66),
                           (2.0, 0.9, low + 7, 78), (3.5, 0.45, low + 10, 70)):
            s.note("src_bass", i * 4 + b, d, n, v)
        if bar >= 5:
            s.chord("src_strings", bar, up.split()[1] + " " + up.split()[-1], 46)
        s.hits("src_drums", bar, 36, [0.0, 2.5], 66)
        s.hits("src_drums", bar, 37, [1.0, 3.0], 60)
        s.hits("src_drums", bar, 42, [k * 0.5 for k in range(8)], 36)
        # The beat: a lazy, late boom bap written for these changes.
        s.hits("beat_drums", bar, 36, [0.0, 0.75, 2.5] if i % 2 == 0 else [0.0, 1.75, 2.25], 106)
        s.hits("beat_drums", bar, 38, [1.02, 3.02], 104)
        for k in range(8):
            s.hits("beat_drums", bar, 42, [k * 0.5 + (0.1 if k % 2 else 0)],
                   68 if k % 2 == 0 else 44)
        s.note("beat_bass", i * 4, 0.7, low, 100)
        s.note("beat_bass", i * 4 + 0.75, 0.9, low, 82)
        s.note("beat_bass", i * 4 + 2.5, 1.0, low + 7 if low < 36 else low - 5, 90)
    return s


# --------------------------------------------------------------- C: Clean slate
def concept_c():
    """A slow waltz built on Sergio's father's drill: two taps, then the reach."""
    s = Song(92, 3, 52, seed=33)
    theme_1 = ("A4:0.5 A4:0.5 F#5:2 | E5:1.5 D5:0.5 C#5:1 | F#4:0.5 F#4:0.5 D5:2 | "
               "C#5:1 B4:0.5 A4:1.5 | B4:0.5 B4:0.5 G5:2 | E5:1.5 D5:0.5 Bb4:1 | "
               "A4:1 D5:1 F#5:1 | E5:3")
    theme_2 = ("A4:0.5 A4:0.5 A5:2 | F#5:1.5 E5:0.5 A#4:1 | D5:0.5 D5:0.5 B5:2 | "
               "A5:1 G5:0.5 E5:0.5 C5:1 | B4:0.5 B4:0.5 F#5:2 | E5:1.5 D5:0.5 Bb4:1 | "
               "A4:1 F#5:1 E5:1 | D5:3")
    theme = theme_1 + " | " + theme_2
    middle = ("D5:2 F#5:1 | E5:2 C#5:1 | B4:2 D5:1 | A4:3 | G4:1 B4:1 E5:1 | "
              "D5:2 Bb4:1 | A4:1 D5:1 E5:1 | G5:2 C#5:1")
    ch_theme = [("D2", "F#3 A3 D4"), ("C#2", "F#3 A3 D4"), ("B1", "F#3 A3 D4"),
                ("A1", "F#3 A3 D4"), ("G1", "F#3 B3 D4"), ("G1", "G3 Bb3 E4"),
                ("F#1", "A3 D4 E4"), ("A1", "G3 D4 E4"),
                ("D2", "F#3 A3 D4"), ("C#2", "F#3 A#3 E4"), ("B1", "F#3 B3 D4"),
                ("A1", "G3 C4 E4"), ("G1", "F#3 B3 D4"), ("G1", "G3 Bb3 E4"),
                ("A1", "F#3 D4 E4"), ("D2", "F#3 A3 D4")]
    ch_mid = [("B1", "F#3 B3 D4"), ("A1", "F#3 A3 C#4"), ("G1", "F#3 B3 D4"),
              ("F#1", "F#3 A3 D4"), ("E2", "G3 B3 D4"), ("G1", "G3 Bb3 E4"),
              ("A1", "G3 D4 E4"), ("A1", "G3 C#4 E4")]

    def broken(track, start, chords, vel):
        """Guitar or Rhodes waltz: bass on one, the chord opening upward after it."""
        for i, (low, up) in enumerate(chords):
            beat = (start + i - 1) * 3
            bass = pitch(low) + 12
            s.note(track, beat, 3.0, bass, vel + 8)
            notes = [pitch(n) for n in up.split()]
            for k, n in enumerate(notes + notes[1:2]):
                s.note(track, beat + 0.5 * (k + 1), 3.0 - 0.5 * (k + 1), n, vel - 4 + k)

    # 1-8: one guitar and the tune.  9-24: flugelhorn takes the whole theme.
    # 25-32: middle strain on cellos.  33-48: strings and horn.  49-52: coda.
    s.line("nylon_guitar_melody", 1, theme_1, 70)
    broken("nylon_guitar", 1, ch_theme[:8], 44)
    s.line("flugelhorn", 9, theme, 78, legato=0.97)
    broken("nylon_guitar", 9, ch_theme, 42)
    s.line("solo_cello", 25, middle, 82, octave=-1, legato=1.02)
    broken("rhodes", 25, ch_mid, 46)
    s.line("violins", 33, theme, 88, legato=1.03)
    s.line("violins_low", 33, theme, 70, octave=-1, legato=1.03)
    broken("nylon_guitar", 33, ch_theme, 48)
    horn_counter = ("r:3 | r:1 F#4:1 A4:1 | B4:3 | r:1 A4:1 F#4:1 | D4:3 | r:1 G4:1 Bb4:1 | "
                    "D5:3 | C#5:1 B4:1 A4:1 | D5:3 | C#5:3 | D5:1 F#5:2 | E5:2 D5:1 | "
                    "D5:3 | Bb4:3 | D5:2 C#5:1 | A4:3")
    s.line("french_horn", 33, horn_counter, 72, octave=-1)
    for start, chords, level, full in ((9, ch_theme, 50, False), (25, ch_mid, 56, False),
                                       (33, ch_theme, 66, True)):
        for i, (low, up) in enumerate(chords):
            bar = start + i
            s.chord("upright_bass", bar, low, 80, dur=1.8)
            s.chord("upright_bass", bar, low, 60, beat=2.0, dur=0.9)
            s.hits("brushes", bar, 36, [0.0], 62 if not full else 80)
            s.hits("brushes", bar, 38, [1.0, 2.0], 40 if not full else 66)
            s.hits("brushes", bar, 42, [0.0, 0.5, 1.5, 2.5], 30 if not full else 44)
            if start >= 25 or i >= 8:
                s.chord("violas", bar, " ".join(up.split()[1:]), level - 6)
                s.chord("cellos", bar, up.split()[0], level - 4)
        if full:
            s.hits("brushes", start, 49, [0.0], 58, dur=2.0)
    for bar, n in ((16, "A6"), (24, "F#6"), (32, "A6"), (40, "A6"), (48, "D6")):
        s.note("vibraphone", (bar - 1) * 3 + 1.0, 2.0, pitch(n), 44)
    # Coda: the drill, twice. The second time the reach never comes; the loop supplies it.
    s.line("nylon_guitar_melody", 49, "A4:0.5 A4:0.5 F#5:2 | E5:1.5 D5:0.5 C#5:1 | "
           "r:3 | A4:0.5 A4:0.5 r:2", 60)
    broken("nylon_guitar", 49, [ch_theme[0], ch_theme[1]], 38)
    s.chord("nylon_guitar", 51, "B1 G3 B3", 34, dur=3.0, roll=0.12)
    s.chord("cellos", 49, "D3", 40, dur=6.0)
    return s


# --------------------------------- A5: A4 with one groove for the rhythm section
def regroove(src, dst):
    """Retime A4's rhythm parts only. Notes, velocities and melodic tracks stay.

    A4 swung the hats to 0.6 of the beat against straight comp, bass and kick
    (a 79 ms flam), let snare and hat drift apart, doubled the snare at the
    bar 24 fill and left the beat's bass off the kick in even-numbered bars.
    """
    swing, back = 0.53, 0.015  # off-beat position; backbeat lay-back (12 ms)
    mid = mido.MidiFile(src)
    for tr in mid.tracks:
        if tr.name not in ("beat_drums", "beat_bass", "upright_bass", "piano_left"):
            continue
        tick, open_notes, notes, meta = 0, {}, [], []
        for msg in tr:
            tick += msg.time
            if msg.type == "note_on" and msg.velocity:
                open_notes.setdefault(msg.note, []).append((tick, msg))
            elif msg.type in ("note_on", "note_off"):
                start, on = open_notes[msg.note].pop(0)
                notes.append([start / PPQ, (tick - start) / PPQ, on.note, on.velocity, on.channel])
            elif msg.type != "end_of_track":
                meta.append(msg.copy(time=0))
        first_bar = 3 if tr.name.startswith("beat_") else 9
        out, rolls = [], {}
        for beat, dur, num, vel, ch in sorted(notes):
            grid = round(beat * 4) / 4
            bar, pos = int(grid // 4) + 1, grid % 4
            if bar < first_bar or bar > 32:  # the opening and the ending, as played
                out.append((beat, dur, num, vel, ch))
                continue
            # The ghost snare under the fill's first backbeat.
            if tr.name == "beat_drums" and bar == 24 and num == 38 and pos == 3.0 and vel < 80:
                continue
            if tr.name == "beat_bass" and bar % 2 == 0:  # follow the kick
                if pos == 0.75:
                    grid, pos, dur = grid + 1.0, 1.75, 0.45
                elif pos == 2.5:
                    grid, pos, dur = grid - 0.25, 2.25, 1.45
            at = grid
            if pos % 1 == 0.5 and not (bar == 24 and pos == 3.5):  # the fill stays even
                at += swing - 0.5
            if tr.name == "beat_drums" and pos in (1.0, 3.0):
                at += back
            if tr.name == "piano_left":  # keep the small upward roll
                k = rolls.get(grid, 0)
                rolls[grid] = k + 1
                at += 0.012 * k
            out.append((at, dur, num, vel, ch))
        events = []
        for beat, dur, num, vel, ch in out:
            start = round(beat * PPQ)
            events.append((start, 1, num, vel, ch))
            events.append((start + max(30, round(dur * PPQ)), 0, num, 0, ch))
        tr.clear()
        tr.extend(meta)
        now = 0
        for t, on, num, vel, ch in sorted(events, key=lambda e: (e[0], e[1])):
            tr.append(mido.Message("note_on" if on else "note_off", channel=ch,
                                   note=num, velocity=vel, time=t - now))
            now = t
    mid.save(dst)


CONCEPTS = {"A": concept_a, "A2": concept_a2, "A4": concept_a4, "AP": concept_ap, "B": concept_b, "C": concept_c}

if __name__ == "__main__":
    out = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).parent / "midi")
    out.mkdir(parents=True, exist_ok=True)
    for key, build in CONCEPTS.items():
        song = build()
        song.save(out / f"{key}.mid")
        print(key, song.bpm, "BPM", song.bars, "bars",
              f"{song.bars * song.bpb * 60 / song.bpm:.1f}s", list(song.tracks))
    regroove(out / "A4.mid", out / "A5.mid")
