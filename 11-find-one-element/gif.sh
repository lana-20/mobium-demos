#!/bin/sh
# The page's GIF: the emulator's and the simulator's recordings side by
# side, at double speed, the shorter held on its last frame.
#
#   ./gif.sh                          # emulator and simulator → evidence/table.gif
#   ./gif.sh android-phone iphone phones.gif   # the phones
set -e
command -v ffmpeg >/dev/null || { echo "$0: needs ffmpeg" >&2; exit 2; }
cd "$(dirname "$0")/evidence"
L="${1:-android}"; R="${2:-simulator}"; OUT="${3:-table.gif}"
a=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$L/table.mp4")
i=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$R/table.mp4")
long=$(echo "if ($a > $i) $a else $i" | bc)
f="[0:v]setpts=PTS/2,fps=10,scale=-2:560:flags=lanczos,tpad=stop_mode=clone:stop_duration=$long[a];"
f="$f[1:v]setpts=PTS/2,fps=10,scale=-2:560:flags=lanczos,tpad=stop_mode=clone:stop_duration=$long[i];"
f="$f[a][i]hstack=inputs=2:shortest=0,pad=iw+0:ih:0:0,trim=duration=$(echo "$long / 2 + 1" | bc),split[x][y];"
f="$f[x]palettegen=max_colors=64[p];[y][p]paletteuse=dither=bayer:bayer_scale=5"
ffmpeg -v error -y -i "$L/table.mp4" -i "$R/table.mp4" -filter_complex "$f" -loop 0 "$OUT"
ls -l "$OUT"
