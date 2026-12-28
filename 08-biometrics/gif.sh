#!/bin/sh
# The page's GIFs, 10 frames a second, each with its own palette.
#
#   ./gif.sh            the simulator's sign-in → evidence/signin.gif
#   ./gif.sh phones     the Pixel and the iPhone side by side → evidence/phones.gif
set -e
command -v ffmpeg >/dev/null 2>&1 || { echo "$0: needs ffmpeg on PATH" >&2; exit 2; }
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
PAL="split[a][b];[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=bayer:bayer_scale=4"
if [ "${1:-}" = phones ]; then
  # The shorter take holds its last frame until the longer one ends. The
  # Pixel's ends on the app's list, a change that only makes Android write
  # the frame before it, so it is cut where those last frames start, within
  # a second of the end.
  END=$(ffprobe -v error -select_streams v:0 -show_entries frame=pts_time -of csv=p=0 "$EV/android-phone/graybox.mp4" |
    tr -d , | awk '{t[NR]=$1} END{for(i=1;i<=NR;i++) if(t[i]>t[NR]-1){print t[i]; exit}}')
  ffmpeg -v error -y -i "$EV/android-phone/graybox.mp4" -i "$EV/iphone/graybox.mp4" -filter_complex \
    "[0]trim=end=$END,fps=10,scale=-2:520:flags=lanczos,tpad=stop_mode=clone:stop_duration=30[a];[1]fps=10,scale=-2:520:flags=lanczos,tpad=stop_mode=clone:stop_duration=30[b];[a][b]hstack=inputs=2:shortest=0,trim=duration=20,$PAL" \
    "$EV/phones.gif"
  OUT="$EV/phones.gif"
else
  # The last frame, which says what the app made of it, is held for 2 s: it
  # is too short to be in a GIF otherwise.
  ffmpeg -v error -y -i "$EV/simulator/signin.mp4" -vf "tpad=stop_mode=clone:stop_duration=2,fps=10,scale=360:-1:flags=lanczos,$PAL" "$EV/signin.gif"
  OUT="$EV/signin.gif"
fi
ls -l "$OUT" | awk '{print $5}'
