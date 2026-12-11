#!/bin/sh
# The page's GIFs, 10 frames a second, each with its own palette. A GIF has
# no sound: they show what the app said while Mobium listened.
#
#   ./gif.sh            the emulator's take at double speed → evidence/audio.gif
#   ./gif.sh phones     the Pixel and the iPhone side by side → evidence/phones.gif
set -e
command -v ffmpeg >/dev/null 2>&1 || { echo "$0: needs ffmpeg on PATH" >&2; exit 2; }
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
PAL="split[a][b];[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=bayer:bayer_scale=4"
if [ "${1:-}" = phones ]; then
  # The Pixel's take ends on the app's list: the tap that makes Android write
  # the frame before it. It is cut where those last frames start, within a
  # second of the end. The shorter take holds its last frame until the
  # longer one ends.
  END=$(ffprobe -v error -select_streams v:0 -show_entries frame=pts_time -of csv=p=0 "$EV/android-phone/audio.mp4" |
    tr -d , | awk '{t[NR]=$1} END{for(i=1;i<=NR;i++) if(t[i]>t[NR]-1){print t[i]; exit}}')
  ffmpeg -v error -y -i "$EV/android-phone/audio.mp4" -i "$EV/iphone/audio.mp4" -filter_complex \
    "[0]trim=end=$END,fps=10,scale=-2:520:flags=lanczos,tpad=stop_mode=clone:stop_duration=30[a];[1]fps=10,scale=-2:520:flags=lanczos,tpad=stop_mode=clone:stop_duration=30[b];[a][b]hstack=inputs=2:shortest=0,trim=duration=10,$PAL" \
    "$EV/phones.gif"
  OUT="$EV/phones.gif"
else
  ffmpeg -v error -y -i "$EV/android/audio.mp4" -vf "setpts=PTS/2,fps=10,scale=320:-1:flags=lanczos,$PAL" "$EV/audio.gif"
  OUT="$EV/audio.gif"
fi
ls -l "$OUT" | awk '{print $5}'
