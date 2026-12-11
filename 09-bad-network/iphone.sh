#!/bin/sh
# An iPhone takes no network condition from outside: MobiumApp's Network
# Demo fetches a public page, Mobium refuses to turn airplane mode on, and
# the same fetch still answers.
#
#   ./iphone.sh <iphone-udid>
#
# Changes nothing on the phone. It records the app for the video: the raw
# take in capture/, which git ignores, and a copy with the status bar
# blurred in evidence/iphone/network.mp4, with steps.txt: each command, the
# seconds into the recording it was sent at, and what it answered. Needs
# mobium on PATH (or MOBIUM=<path>), python3, ffmpeg, and MobiumApp on the
# phone.
set -e
DEV="$1"
case "$DEV" in
  ????????-????????????????) ;;
  *) echo "usage: $0 <iphone-udid>" >&2; exit 2 ;;
esac
MOBIUM="${MOBIUM:-mobium}"
for t in "$MOBIUM" ffmpeg python3; do command -v "$t" >/dev/null 2>&1 || { echo "$0: needs $t on PATH" >&2; exit 2; }; done
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence/iphone"; RAW="$HERE/capture/iphone"
mkdir -p "$EV" "$RAW"
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo9-iphone
m() { "$MOBIUM" --device "$DEV" "$@"; }
RECORDING=
# The daemon is stopped last: a command after a stop starts another.
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$RECORDING" ] && m record stop -o /dev/null >/dev/null 2>&1
  m terminate "$APP" >/dev/null 2>&1
  m daemon stop >/dev/null 2>&1
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

m terminate "$APP" >/dev/null 2>&1 || true
m launch "$APP" >/dev/null
m scroll-to 'label=Network Demo' >/dev/null 2>&1 || true
m tap 'label=Network Demo' >/dev/null
m wait testid=netFetchResult >/dev/null

STEPS="$EV/steps.txt"
: > "$STEPS"
m record start >/dev/null
RECORDING=1
T0=$(python3 -c 'import time; print(time.time())')
# step runs one command and logs when it was sent and what it answered.
step() {
  at=$(python3 -c "import time; print(f'{time.time() - $T0:.1f}')")
  said=$(m "$@" 2>&1 | grep -v -E '^(starting WebDriverAgent|waiting for)' | head -1) || true
  printf '%s\t%s\t%s\n' "$at" "$*" "$said" >> "$STEPS"
}
# URLs of this run's own: the app's cache outlives a restart of the app.
RUN=$(date +%s)
fetch() {
  step fill testid=netUrl "https://example.com/?run=$RUN&n=$1"
  step tap testid=netFetch
  m wait testid=netFetchResult --for text --text "fetch: waiting" --not --timeout 60s >/dev/null 2>&1 || true
  step text testid=netFetchResult
  sleep 1.5
}
sleep 1.5
fetch 1
step network --offline
step network --latency 300
fetch 2
m record stop -o "$RAW/network.mp4" >/dev/null
RECORDING=
cp "$RAW/network.mp4" "$EV/network.mp4"
"$HERE/mask-status-bar.sh" iphone "$EV/network.mp4"
cut -f1-3 "$STEPS" | cut -c1-150
