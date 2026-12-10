#!/bin/sh
# The GIFs of the agents filling the Web form, from the recordings already
# in evidence/, Android and iOS side by side at 4x speed, each side labeled.
#
#   ./gif.sh "<left label>" "<right label>"          # emulator | simulator → agent.gif
#   PHONES=1 ./gif.sh "<left label>" "<right label>" # Pixel | iPhone → agent-phones.gif
#
# SKIP_IOS=<seconds> starts the iOS side later: a new session starts
# WebDriverAgent, which leaves the simulator on its home screen until the
# agent brings the app back (18.8 s in the run shown).
# A label is drawn by headless Chrome (CHROME=<path>, default Google Chrome),
# since ffmpeg here has no text filter. The shorter side holds its last frame.
set -e
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
[ -n "$2" ] || { echo "usage: $0 <left label> <right label>" >&2; exit 2; }
W=252; H=560; BAR=44
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# One bar across both sides, a label over each.
esc() { printf '%s' "$1" | sed 's/&/\&amp;/g; s/</\&lt;/g'; }
cat > "$WORK/bar.html" <<HTML
<!doctype html><meta charset="utf-8"><style>
html,body{margin:0;width:$((W * 2))px;height:${BAR}px;background:#14161f;overflow:hidden}
div{display:flex;height:100%}span{flex:1;display:flex;align-items:center;justify-content:center;
font:600 15px -apple-system,system-ui,sans-serif;color:#fff;letter-spacing:.2px}
span+span{border-left:1px solid #2c3040}</style>
<div><span>$(esc "$1")</span><span>$(esc "$2")</span></div>
HTML
"$CHROME" --headless=new --disable-gpu --hide-scrollbars --user-data-dir="$WORK/profile" \
  --window-size=$((W * 2)),$BAR --screenshot="$WORK/bar.png" "file://$WORK/bar.html" >/dev/null 2>&1
[ -s "$WORK/bar.png" ] || { echo "$0: Chrome drew no label (CHROME=$CHROME)" >&2; exit 1; }

side() { echo "[$1]$3fps=$2,scale=$W:-2,pad=$W:$H:0:(oh-ih)/2:white,tpad=stop_mode=clone:stop_duration=30[$4]"; }
if [ -n "$PHONES" ]; then
  A="$EV/agent-android-phone/agent.mp4"; B="$EV/agent-iphone/agent.mp4"; OUT="$EV/agent-phones.gif"
else
  A="$EV/agent-android/agent.mp4"; B="$EV/agent-ios/agent.mp4"; OUT="$EV/agent.gif"
fi
FPS=8; SPEED="setpts=0.25*PTS,"
# The GIF lasts as long as the longer side, plus a second held at the end.
SKIP_IOS="${SKIP_IOS:-0}"
long=$( (ffprobe -v error -show_entries format=duration -of csv=p=0 "$A"
  echo "$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$B") - $SKIP_IOS" | bc -l) | sort -n | tail -1)
[ -n "$SPEED" ] && long=$(echo "$long / 4" | bc -l)
ffmpeg -v error -y -i "$A" -ss "$SKIP_IOS" -i "$B" -i "$WORK/bar.png" -filter_complex \
  "$(side 0 $FPS "$SPEED" a);$(side 1 $FPS "$SPEED" b);[a][b]hstack[v];[2]loop=-1:1:0[bar];\
[bar][v]vstack,trim=duration=$(echo "$long + 1" | bc -l),split[x][y];[x]palettegen=max_colors=96[p];[y][p]paletteuse=dither=bayer" \
  "$OUT"
echo "$OUT"
