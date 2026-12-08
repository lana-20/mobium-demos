#!/bin/sh
# Join run.sh's two recordings into one GIF, side by side, at twice the speed.
# Each recording starts before its app does; the two start times, in seconds,
# skip to where the store first shows on each.
#
#   ./gif.sh <android-start> <ios-start> [android-end] [ios-end]
#
# An end cuts what follows the test: the simulator goes black as the test's
# session ends. EVIDENCE=evidence/agent joins agent.sh's recordings instead.
set -e
EV="${EVIDENCE:-$(cd "$(dirname "$0")" && pwd)/evidence}"
[ -n "$2" ] || { echo "usage: $0 <android-start> <ios-start>" >&2; exit 2; }
ffmpeg -v error -y -ss "$1" ${3:+-to "$3"} -i "$EV/android.mp4" -ss "$2" ${4:+-to "$4"} -i "$EV/ios.mp4" -filter_complex \
  "[0]fps=16,scale=-2:640,setpts=0.5*(PTS-STARTPTS),fps=8[a];[1]fps=16,scale=-2:640,setpts=0.5*(PTS-STARTPTS),fps=8[b];\
[a][b]hstack=shortest=0,split[x][y];[x]palettegen=max_colors=128[p];[y][p]paletteuse=dither=bayer" \
  "$EV/both.gif"
