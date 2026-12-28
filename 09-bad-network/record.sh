#!/bin/sh
# Record MobiumApp's Network Demo on a network that gets worse, for the GIF
# and the video: a fetch as it is, on a slow 3G, the same URL again (the
# cache answers without asking), a URL with a query again (the cache asks,
# and the server answers 304), through adb reverse (the shaping never sees
# it), and in airplane mode.
#
#   ./record.sh <android-emulator-serial>
#
# Writes evidence/android/network.mp4, steps.txt: each command, the seconds
# into the recording it was sent at, and what it answered, and server.txt:
# each request the server got, and its status. The
# network is put back however the script ends. Needs mobium on PATH (or
# MOBIUM=<path>), python3, and MobiumApp on the emulator.
set -e
DEV="$1"
case "$DEV" in
  emulator-*) ;;
  *) echo "usage: $0 <android-emulator-serial>; shaping is an emulator's" >&2; exit 2 ;;
esac
MOBIUM="${MOBIUM:-mobium}"
command -v "$MOBIUM" >/dev/null 2>&1 || { echo "$0: needs mobium on PATH" >&2; exit 2; }
command -v adb >/dev/null 2>&1 || { echo "$0: needs adb on PATH" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence/android"
mkdir -p "$EV"
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo9-rec
PORT=18897
m() { "$MOBIUM" --device "$DEV" "$@"; }

SRV=$(mktemp -d)
python3 -I -c 'import sys; open(sys.argv[1], "w").write(("mobium " * 32 + "\n") * 800)' "$SRV/payload.txt"
# An hour old, as a server's files usually are. The app's HTTP cache then
# answers a repeated URL with no query without asking the server at all. A
# URL with a query, or a file seconds old, is asked about again, and the
# server answers 304, without the body.
touch -t "$(date -v-1H +%Y%m%d%H%M 2>/dev/null || date -d '1 hour ago' +%Y%m%d%H%M)" "$SRV/payload.txt"
# URLs of this run's own: the app's cache outlives a restart of the app.
RUN=$(date +%s)
cp -p "$SRV/payload.txt" "$SRV/cached-$RUN.txt"
# The server's log says what each request got: 200 with the body, or 304.
python3 -I -m http.server "$PORT" --bind 127.0.0.1 --directory "$SRV" > "$SRV/log" 2>&1 & PID=$!
RECORDING=
# The daemon is stopped last: a command after a stop starts another.
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$RECORDING" ] && m record stop -o /dev/null >/dev/null 2>&1
  m network --reset >/dev/null 2>&1
  adb -s "$DEV" reverse --remove "tcp:$PORT" >/dev/null 2>&1
  kill "$PID" 2>/dev/null
  rm -rf "$SRV"
  m daemon stop >/dev/null 2>&1
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
sleep 1
adb -s "$DEV" reverse "tcp:$PORT" "tcp:$PORT" >/dev/null

# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
m network --reset >/dev/null
m terminate "$APP" >/dev/null 2>&1 || true
m launch "$APP" >/dev/null
m scroll-to 'label=Network Demo' >/dev/null 2>&1 || true
m tap 'label=Network Demo' >/dev/null
m wait testid=netFetchResult >/dev/null

m record start >/dev/null
RECORDING=1
T0=$(python3 -c 'import time; print(time.time())')
STEPS="$EV/steps.txt"
: > "$STEPS"
step() {
  at=$(python3 -c "import time; print(f'{time.time() - $T0:.1f}')")
  said=$(m "$@" 2>&1 | head -1) || true
  printf '%s\t%s\t%s\n' "$at" "$*" "$said" >> "$STEPS"
}
# fetch: one request, then its answer, however it ends.
fetch() {
  step fill testid=netUrl "$1"
  step tap testid=netFetch
  m wait testid=netFetchResult --for text --text "fetch: waiting" --not --timeout 60s >/dev/null 2>&1 || true
  step text testid=netFetchResult
  sleep 2
}
sleep 1.5
fetch "http://10.0.2.2:$PORT/payload.txt?run=$RUN&n=1"
step network --latency 300 --download 1600 --upload 750
fetch "http://10.0.2.2:$PORT/cached-$RUN.txt"
fetch "http://10.0.2.2:$PORT/cached-$RUN.txt"
fetch "http://10.0.2.2:$PORT/payload.txt?run=$RUN&n=1"
fetch "http://127.0.0.1:$PORT/payload.txt?run=$RUN&n=3"
step network --offline
fetch "http://10.0.2.2:$PORT/payload.txt?run=$RUN&n=4"
step network --reset
sleep 1
m record stop -o "$EV/network.mp4" >/dev/null
RECORDING=
grep -oE '"GET [^"]*" [0-9]+' "$SRV/log" > "$EV/server.txt"
cut -f1-3 "$STEPS" | cut -c1-150
