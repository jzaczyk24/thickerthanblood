#!/bin/bash
set -eu
cd "$(dirname "$0")"
ffmpeg -y -loglevel error -i Before-Eleven-B.wav -filter_complex '[0:a]asplit=2[t][s];[t]atrim=start=68,asetpts=PTS-STARTPTS[t1];[s]atrim=end=8,afade=t=out:st=7.8:d=0.2[s1];[t1][s1]concat=n=2:v=0:a=1[out]' -map '[out]' -b:a 256k Title-Seam.mp3
