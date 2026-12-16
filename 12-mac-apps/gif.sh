#!/bin/sh
# The GIFs and MP4s of a run, from its raw takes: ./gif.sh vm | mac
# A VM's take keeps the screen down to the window's foot; a Mac's take, which
# holds the app's windows only, is cropped to them.
set -e
K="$1"; case "$K" in vm|mac) ;; *) echo "usage: $0 vm|mac" >&2; exit 2 ;; esac
cd "$(dirname "$0")"
command -v ffmpeg >/dev/null || { echo "$0: needs ffmpeg" >&2; exit 2; }
make() {  # take, out without extension, speed
  [ -f "$1" ] || return 0
  if [ "$K" = vm ]; then crop=crop=iw:iw*0.62:0:0
  else crop=$(ffmpeg -hide_banner -i "$1" -vf "fps=4,lutyuv=y='if(gt(val,60),255,0)',cropdetect=limit=24:round=2:reset=0" -an -f null - 2>&1 | grep -o 'crop=[0-9:]*' | tail -1); fi
  ffmpeg -v error -y -i "$1" -vf "$crop,scale=1600:-2:flags=lanczos,fps=30" -c:v libx264 -crf 24 -pix_fmt yuv420p -movflags +faststart "$2.mp4"
  ffmpeg -v error -y -i "$2.mp4" -vf "tpad=stop_mode=clone:stop_duration=2,setpts=PTS/$3,fps=8,scale=640:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=none" "$2.gif"
  echo "$2: $crop"
}
make "capture/$K/run.mov" "evidence/$K/run" 2
mkdir -p "evidence/$K/agent"; make "capture/$K/agent.mov" "evidence/$K/agent/run" 2
