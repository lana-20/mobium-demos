#!/bin/sh
# Blur a phone's status bar in a recording or a screenshot, in place: its
# notification icons say which apps the phone's owner uses.
#
#   ./mask-status-bar.sh <android-phone | iphone> run.mp4 placed.png ...
set -eu
case $1 in
  android-phone) part=0.045 ;;
  iphone) part=0.055 ;;
  *) echo "usage: $0 <android-phone | iphone> <file>..." >&2; exit 2 ;;
esac
shift
for f in "$@"; do
  w=$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 "$f" | tr -dc 0-9)
  h=$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 "$f" | tr -dc 0-9)
  bar=$(echo "($h * $part + 1) / 2 * 2" | bc)
  filter="[0:v]split[a][b];[b]crop=$w:$bar:0:0,scale=4:1:flags=area,scale=$w:$bar:flags=neighbor[s];[a][s]overlay=0:0"
  tmp="$(dirname "$f")/.masked.$(basename "$f")"
  case $f in
    # Android records at a variable frame rate: passthrough keeps each frame
    # at its own time, where a guessed constant rate dropped some.
    # -bf 0: with B-frames, a take that ends on a still screen gets a length
    # shorter than its last frame's time, and a player can stop early.
    *.mp4) ffmpeg -v error -y -i "$f" -filter_complex "$filter" -fps_mode passthrough -enc_time_base:v demux -an -c:v libx264 -bf 0 -crf 24 -preset slow \
             -pix_fmt yuv420p -movflags +faststart "$tmp" ;;
    *) ffmpeg -v error -y -i "$f" -filter_complex "$filter" "$tmp" ;;
  esac
  mv "$tmp" "$f"
done
