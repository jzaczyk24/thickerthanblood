# Before Eleven | Audio First B

[Full take at B playback level](Before-Eleven-Audio-First-B.mp3) · [Game-level OGG candidate](Before-Eleven-Audio-First-B.ogg)

James selected B and requested an audio-first production. This new Sound performance follows the V3 motif, 76 BPM and 24-bar form. It is a new interpretation, with a closer piano, a bowed answer, and swung drums entering at 25.26 seconds. The drums clear at 69.47 seconds. Audition before replacing any file.

The game candidate decodes to 3,637,895 stereo frames at 48 kHz. Integrated level measures -16.7 LUFS with -3.0 dBTP. For this file use about -3.4 dB title trim, never the old +4 dB proposal. The MP3 already includes trim and measures -20.2 LUFS with -6.4 dBTP. LRA is 3.6 LU. Original take SHA-256 is aaf8ec1d4985b622fe70a2de093b41292f69788d3d812589a620177b3a8a5d23. Run master_b.py with the private source WAV and an output directory using NumPy, SciPy, SoundFile and pyloudnorm. Keep the original Logic performance archived. The separate Return to Title proposal is unchanged.

## Earlier gain comparison for the existing Logic performance only



[Listen to A and B](Before-Eleven-AB.mp3) at a fixed volume, with player normalization off. Both halves open with six seconds each of **150th Street** and **On Sight**, then play the return cue and 36 seconds of the title. The game transition is simulated with a linear 1.5 s title fade. The comparison uses the approved V3 files. Nothing here selects a different performance.

| Playback | A · shipping | B · suggested |
|---|---:|---:|
| Street | 0:00 | 0:56 |
| Combat | 0:06 | 1:02 |
| Return to Title | 0:12 | 1:08 |
| Before Eleven | 0:20 | 1:12.65 |
| Listen for the fuller section | 0:45 | 1:37.65 |

**My pick is B.** Preserve the quiet first eight bars. The contrast belongs to the arrangement. The additional 3 dB title attenuation compounds a difference already present in the source. B lifts title playback by 7 dB overall, leaving the full-cue average 3.5 LU below the street. No limiter, compression, new instruments or tempo change.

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

Median short-term loudness in the original title for 3–12, 12–24, 24–48 and 48 s to end is -29.4, -30.1, -23.8 and -23.8 LUFS. A point peak from QA cannot describe the entire piece. At 76 BPM the 24-bar loop lasts about 75.79 s. The final decay is audible in the [end-to-start check](Title-Seam.mp3), with the seam about 7.79 seconds in. Leave cue 17 intact.

**The long hold is on cue 16.** The QA timeline starts the return around 90.48 s, reads -59.6 dB at 95.06 s and -102.1 dB at 98.10 s, then releases the title at 98.48 s. The isolated return file reaches -69.9 LUFS momentary at 5 s. B fades the return from 4.25 to 4.65 s and releases the title 3.35 s sooner. Its reduced LRA reflects the removed decay.

## Handoff after approval

Claude can keep the original title OGG and set title_volume_db to +4 dB for the title role only. Verify the music bus with SFX and check the seam at default volume. Alternatively the [B audition WAV](Before-Eleven-B.wav) already has that gain baked in and takes 0 dB. Never stack both. The [return audition](Return-B.wav) illustrates the cue-specific release. Use the original source and the same envelope for playback, preserving one-shot callbacks, queued requests and skip behavior. No global silence gate. WAVs are 24-bit audition renders from shipped OGGs, unsuitable as new source masters.

Reproduce with Bash, FFmpeg and Python 3. Pass an absolute repository root to compare.sh, then run seam.sh. The MP3 is a listening copy. Use the OGGs and WAVs for metering.
