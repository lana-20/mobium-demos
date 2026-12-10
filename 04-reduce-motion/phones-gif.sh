#!/bin/sh
# Join agent.sh's two phone recordings into one GIF, side by side, at four
# times speed: the Pixel on the left, the iPhone on the right. The shorter one
# holds its last frame until the other ends.
#
#   ./phones-gif.sh      # → evidence/agent-phones.gif
set -e
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
command -v ffmpeg >/dev/null || { echo "$0: needs ffmpeg" >&2; exit 2; }
ffmpeg -v error -y -i "$EV/agent-android-phone/agent.mp4" -i "$EV/agent-iphone/agent.mp4" -filter_complex \
  "[0]fps=32,scale=-2:560,setpts=0.25*(PTS-STARTPTS),fps=8[a];[1]fps=32,scale=-2:560,setpts=0.25*(PTS-STARTPTS),fps=8[b];\
[a][b]hstack=shortest=0,split[x][y];[x]palettegen=max_colors=128[p];[y][p]paletteuse=dither=bayer" \
  "$EV/agent-phones.gif"
