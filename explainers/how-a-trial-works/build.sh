#!/bin/sh
# Rebuilds the video from cues.json: the narration, the frames, the mix.
#
#   TTS=build/tts CHROME=<chrome> TRACK=<audio file> ./build.sh
#
# TTS is a Python environment with Kokoro, CHROME a Chrome or
# chrome-headless-shell binary, TRACK the music. Writes out/.
set -eu
cd "$(dirname "$0")"

need() { command -v "$1" >/dev/null 2>&1 || { echo "build.sh: needs $1" >&2; exit 2; }; }
need node
need ffmpeg
need python3
for v in TTS CHROME TRACK; do
  eval "val=\${$v:-}"
  [ -n "$val" ] || { echo "build.sh: set $v (see README.md)" >&2; exit 2; }
done
[ -x "$TTS/bin/python" ] || { echo "build.sh: no Python at $TTS/bin/python" >&2; exit 2; }
[ -x "$CHROME" ] || { echo "build.sh: no browser at $CHROME" >&2; exit 2; }
[ -f "$TRACK" ] || { echo "build.sh: no track at $TRACK" >&2; exit 2; }

mkdir -p build out
VIRTUAL_ENV="$TTS" "$TTS/bin/python" voice.py af_heart          # cues.json → build/voice/, build/timeline.json
python3 -I make_stage.py                                        # → build/stage.html
total=$(python3 -I -c 'import json; print(json.load(open("build/timeline.json"))["total"])')
rm -rf build/frames build/profile
node render.mjs "$CHROME" "$PWD/build/stage.html" "$PWD/build/frames" 30 0 "$total"   # → build/frames/
python3 -I mix.py "$TRACK" "$PWD/out/how-a-trial-works.mp4"     # → out/: the video and its captions
cp out/how-a-trial-works.srt how-a-trial-works.srt
ffmpeg -v error -y -i out/how-a-trial-works.mp4 -vf "select=eq(n\,0)" -frames:v 1 -q:v 3 poster.jpg
echo "out/how-a-trial-works.mp4"
