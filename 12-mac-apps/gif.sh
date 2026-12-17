#!/bin/sh
# The MP4s and GIFs of the runs, from their raw takes in capture/: ./gif.sh
set -e
cd "$(dirname "$0")"
command -v ffmpeg >/dev/null || { echo "$0: needs ffmpeg" >&2; exit 2; }
make() {  # take, out without extension
  [ -f "$1" ] || return 0
  ffmpeg -v error -y -i "$1" -an -vf "scale=1600:-2:flags=lanczos,fps=30,tpad=stop_mode=clone:stop_duration=1" -c:v libx264 -crf 20 -pix_fmt yuv420p -movflags +faststart "$2.mp4"
  ffmpeg -v error -y -i "$2.mp4" -vf "tpad=stop_mode=clone:stop_duration=2,setpts=PTS/2,fps=8,scale=640:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=none" "$2.gif"
}
make capture/run.mov evidence/run
make capture/agent.mov evidence/agent/run
make capture/moved.mov evidence/moved; rm -f evidence/moved.gif  # the page shows no GIF of it
