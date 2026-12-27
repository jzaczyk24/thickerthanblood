# Before Eleven | Audio First B

[Approved recording at menu level](Before-Eleven-Audio-First-B.mp3) · [Game master](../../../assets/music/v3/OGG/17-Before-Eleven.ogg) · [Previous Logic master](Before-Eleven-Logic-Archive.ogg)

## Claude | integrated in PR #81

James approved the new audio-first performance on December 26. Cue 17 (`before_eleven`) now plays it through the normal V3 manifest on startup and return to title. This change ships independently of the optional room and convoy patch.

- Keep the pinned OGG byte-for-byte. Its SHA-256 is `e1d646c7ec82c3298e3edbc7e99906c00d7280a01f68aa00e6bc307d1753be01`. Leave `title_render` empty. The original MIDI and Logic session are archived arrangements.
- Apply `title_volume_db = -3.4` once in MusicConfig. The title role already supplies this trim. The old +4 dB suggestion and the older B WAV are superseded. Leave street, combat, music bus and cue 16 unchanged.
- Keep 3,637,895 stereo frames at 48 kHz, 76 BPM and 96 beats. Loop from sample zero. Preserve the 1.5 s title fade. Check the drum entrance at 25.26 s, release at 69.47 s and seam at 75.79 s.
- For independent QA, run `tools/ttb.sh audio validate` and the Godot music and title tests. Listen at first boot and after Game Over. Confirm a single start, clean loop and unchanged New Game fade.

FFmpeg measures the OGG at -16.7 LUFS integrated and -3.0 dBTP. Applying the title trim gives -20.1 LUFS and -6.4 dBTP before the entrance fade. The review MP3 includes trim and measures -20.2 LUFS. LRA is 3.6 LU.

Original take SHA-256 is aaf8ec1d4985b622fe70a2de093b41292f69788d3d812589a620177b3a8a5d23. Run master_b.py with the private source WAV and an output directory using NumPy, SciPy, SoundFile and pyloudnorm. Keep the original Logic performance archived. The separate Return to Title proposal is unchanged.

## Historical comparison | superseded Logic performance



[Listen to A and B](Before-Eleven-AB.mp3) at a fixed volume, with player normalization off. Both halves open with six seconds each of **150th Street** and **On Sight**, then play the return cue and 36 seconds of the title. The game transition is simulated with a linear 1.5 s title fade. The comparison uses the approved V3 files. Nothing here selects a different performance.

| Playback | A · original | B · gain trial |
|---|---:|---:|
| Street | 0:00 | 0:56 |
| Combat | 0:06 | 1:02 |
| Return to Title | 0:12 | 1:08 |
| Before Eleven | 0:20 | 1:12.65 |
| Listen for the fuller section | 0:45 | 1:37.65 |

**Earlier audition.** Preserve the quiet first eight bars. The contrast belongs to the arrangement. The additional 3 dB title attenuation compounds a difference already present in the source. B lifts title playback by 7 dB overall, leaving the full-cue average 3.5 LU below the street. No limiter, compression, new instruments or tempo change.

## Measurements

FFmpeg 9.0 ebur128, stereo, 3 s short-term window sampled every 100 ms. Whole-file measurements before game bus settings. A playback below is calculated with the constant title trim, excluding the entrance fade.

| Cue | Integrated LUFS | Max short-term LUFS | True peak dBTP | LRA LU |
|---|---:|---:|---:|---:|
| 150th Street | -16.7 | -15.3 | -5.2 | 2.0 |
| On Sight | -16.7 | -15.1 | -7.0 | 3.3 |
| Before Eleven · source | -24.2 | -21.6 | -6.2 | 7.8 |
| A · title at -3 dB | -27.2 | -24.6 | -9.2 | 7.8 |
| B · title | -20.2 | -17.6 | -2.2 | 7.8 |
| Return to Title · A | -20.7 | -19.1 | -4.8 | 20.1 |
| Return to Title · B | -20.4 | -19.1 | -4.8 | 10.4 |

Median short-term loudness in the original title for 3–12, 12–24, 24–48 and 48 s to end is -29.4, -30.1, -23.8 and -23.8 LUFS. A point peak from QA cannot describe the entire piece. At 76 BPM the 24-bar loop lasts about 75.79 s. The final decay is audible in the [end-to-start check](Title-Seam.mp3), with the seam about 7.79 seconds in. This seam sample uses the archived performance.

**The long hold is on cue 16.** The QA timeline starts the return around 90.48 s, reads -59.6 dB at 95.06 s and -102.1 dB at 98.10 s, then releases the title at 98.48 s. The isolated return file reaches -69.9 LUFS momentary at 5 s. B fades the return from 4.25 to 4.65 s and releases the title 3.35 s sooner. Its reduced LRA reflects the removed decay.

The [return audition](Return-B.wav) remains a separate proposal for cue 16. The earlier [gain-only B](Before-Eleven-B.wav) is archived. Reproduce the historical comparison with compare.sh and seam.sh using the archived Logic recording.
