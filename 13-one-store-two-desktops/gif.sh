#!/bin/sh
# The MP4s of both machines' takes in capture/, and the GIF with the agent on
# the two desktops side by side: ./gif.sh
# The foot of each screen, under the window, is cut.
set -e
cd "$(dirname "$0")"
command -v ffmpeg >/dev/null || { echo "$0: needs ffmpeg" >&2; exit 2; }
for k in mac windows; do
  for n in steps agent bug; do
    for take in capture/$k/$n.m??; do [ -f "$take" ] || { echo "$0: no take for $k $n" >&2; exit 1; }; done
    # The Mac's recorder writes no frames while nothing moves: hold its last.
    hold=0; [ $k = windows ] || hold=2
    ffmpeg -v error -y -i "$take" -an -vf "fps=30,tpad=stop_mode=clone:stop_duration=$hold,scale=1280:960:flags=lanczos,crop=1280:892:0:0" \
      -c:v libx264 -preset slow -crf 22 -pix_fmt yuv420p -movflags +faststart evidence/$k/$n.mp4
  done
done
ffmpeg -v error -y -i evidence/mac/agent.mp4 -i evidence/windows/agent.mp4 -filter_complex \
  "[0]tpad=stop_mode=clone:stop_duration=30,scale=480:-2:flags=lanczos,pad=iw+8:ih[a];[1]scale=480:-2:flags=lanczos[b];[a][b]hstack=shortest=1,tpad=stop_mode=clone:stop_duration=4,setpts=PTS/2,fps=6,split[x][y];[x]palettegen=max_colors=96[p];[y][p]paletteuse=dither=none" evidence/both.gif
