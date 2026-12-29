#!/usr/bin/env bash
# Joins the frames of tools/intro/render_intro.dart into the video intro.
#   tools/intro/make_video.sh <frames folder> <out.mp4> [voice.mp3@seconds ...]
# A .mov output keeps a see-through background (ProRes 4444).
set -euo pipefail
frames=$1 out=$2
shift 2
inputs=(-framerate 30 -i "$frames/f%04d.png" -i assets/audio/sfx/intro.wav)
mix="[1:a]aresample=48000,volume=0.8[a1];" names="[a1]" n=2
for v in "$@"; do
  inputs+=(-i "${v%@*}")
  ms=$(awk "BEGIN{print int(${v#*@}*1000)}")
  mix+="[$n:a]aresample=48000,volume=1.6,adelay=$ms:all=1[a$n];" names+="[a$n]"
  n=$((n + 1))
done
mix+="${names}amix=inputs=$((n - 1)):normalize=0,alimiter=limit=0.9,apad[a]"
if [[ $out == *.mov ]]; then
  codec=(-c:v prores_ks -profile:v 4444 -pix_fmt yuva444p10le -c:a pcm_s16le)
else
  codec=(-c:v libx264 -crf 16 -preset slow -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart)
fi
ffmpeg -y -loglevel error "${inputs[@]}" -filter_complex "$mix" -map 0:v -map "[a]" -shortest "${codec[@]}" "$out"
