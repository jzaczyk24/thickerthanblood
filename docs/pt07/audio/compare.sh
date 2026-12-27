#!/bin/bash
set -eu
cd "$(dirname "$0")"
m="$1/assets/music/v3/OGG"
ffmpeg -loglevel error -y -i "Before-Eleven-Logic-Archive.ogg" -af volume=4dB -c:a pcm_s24le Before-Eleven-B.wav
ffmpeg -loglevel error -y -i "$m/16-Return-to-Title.ogg" -af 'atrim=end=4.65,afade=t=out:st=4.25:d=0.40' -c:a pcm_s24le Return-B.wav
for v in A B; do
t="Before-Eleven-Logic-Archive.ogg"; r="$m/16-Return-to-Title.ogg"; g=-3
if [ "$v" = B ]; then t=Before-Eleven-B.wav; r=Return-B.wav; g=0; fi
ffmpeg -loglevel error -y -i "$m/01-150th-Street.ogg" -i "$m/08-On-Sight.ogg" -i "$r" -i "$t" -filter_complex "[0:a]atrim=end=6,afade=t=out:st=5.8:d=0.2[s];[1:a]atrim=end=6,afade=t=out:st=5.8:d=0.2[c];[3:a]atrim=end=36,volume=${g}dB,afade=t=in:d=1.5,afade=t=out:st=35.7:d=0.3[t];[s][c][2:a][t]concat=n=4:v=0:a=1[out]" -map '[out]' -c:a pcm_s16le "$v.wav"
done
ffmpeg -loglevel error -y -i A.wav -i B.wav -filter_complex '[0:a][1:a]concat=n=2:v=0:a=1' -b:a 256k Before-Eleven-AB.mp3
rm A.wav B.wav
python3 meter.py "$m"/{01,08,16,17}*.ogg *-B.wav Before-Eleven-AB.mp3
