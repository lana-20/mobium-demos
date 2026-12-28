#!/bin/sh
# MobiumApp's Network Demo on a slow 3G: while it waits, and once it answers.
#
#   ./shots.sh <android-emulator-serial>
#
# Needs mobium on PATH (or MOBIUM=<path>), python3 and ffmpeg. The network is
# put back however it ends.
set -e
DEV="$1"
case "$DEV" in emulator-*) ;; *) echo "usage: $0 <android-emulator-serial>" >&2; exit 2 ;; esac
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo9-shots
PORT=18899
m() { "$MOBIUM" --device "$DEV" "$@"; }
SRV=$(mktemp -d)
python3 -I -c 'import sys; open(sys.argv[1], "w").write(("mobium " * 32 + "\n") * 800)' "$SRV/payload.txt"
python3 -I -m http.server "$PORT" --bind 127.0.0.1 --directory "$SRV" >/dev/null 2>&1 & PID=$!
trap 'm network --reset >/dev/null 2>&1 || true; kill $PID 2>/dev/null || true; rm -rf "$SRV"; m daemon stop >/dev/null 2>&1 || true' EXIT INT TERM
sleep 1
# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
m terminate dev.mobium.mobiumapp >/dev/null 2>&1 || true
m launch dev.mobium.mobiumapp >/dev/null
m scroll-to 'label=Network Demo' >/dev/null 2>&1 || true
m tap 'label=Network Demo' >/dev/null
m network --latency 300 --download 1600 --upload 750 >/dev/null
m fill testid=netUrl "http://10.0.2.2:$PORT/payload.txt?shot=$(date +%s)" >/dev/null
m keyboard --hide >/dev/null 2>&1 || true
m tap testid=netFetch >/dev/null
m screenshot -o "$EV/waiting.png" >/dev/null
m wait testid=netFetchResult --for text --text "fetch: 200" --timeout 30s >/dev/null
m screenshot -o "$EV/answered.png" >/dev/null
ffmpeg -v error -y -i "$EV/waiting.png" -i "$EV/answered.png" -filter_complex \
  "[0]crop=iw:ih*0.55:0:0,scale=-2:640[a];[1]crop=iw:ih*0.55:0:0,scale=-2:640[b];[a][b]hstack" "$EV/slow-3g.png"
rm -f "$EV/waiting.png" "$EV/answered.png"
