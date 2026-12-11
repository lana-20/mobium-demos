#!/bin/sh
# What Mobium hears on a real phone: on an Android phone, only what
# interrupts the app, and an expect refused; on an iPhone, a refusal. The
# Audio Demo plays its sequence either way, aloud, at the phone's media
# volume.
#
#   ./phone.sh <android-phone-serial | iphone-udid>
#
# Changes nothing on the phone. It records the app for the video: the raw
# take in capture/, which git ignores, and a copy with the status bar
# blurred in evidence/<android-phone|iphone>/audio.mp4, with steps.txt: each
# command, the seconds into the recording it was sent at, and what it
# answered. Needs mobium on PATH (or MOBIUM=<path>), python3, ffmpeg, and
# MobiumApp on the phone.
set -e
DEV="$1"
case "$DEV" in
  ''|emulator-*|*-*-*-*-*) echo "usage: $0 <android-phone-serial | iphone-udid>" >&2; exit 2 ;;
  ????????-????????????????) KIND=iphone ;;
  *) KIND=android-phone ;;
esac
MOBIUM="${MOBIUM:-mobium}"
for t in "$MOBIUM" ffmpeg python3; do command -v "$t" >/dev/null 2>&1 || { echo "$0: needs $t on PATH" >&2; exit 2; }; done
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence/$KIND"; RAW="$HERE/capture/$KIND"
mkdir -p "$EV" "$RAW"
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo10-phone
m() { "$MOBIUM" --device "$DEV" "$@"; }
RECORDING=
# The daemon is stopped last: a command after a stop starts another.
cleanup() {
  status=$?
  trap - EXIT
  set +e
  m audio stop >/dev/null 2>&1
  [ -n "$RECORDING" ] && m record stop -o /dev/null >/dev/null 2>&1
  m terminate "$APP" >/dev/null 2>&1
  m daemon stop >/dev/null 2>&1
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

m terminate "$APP" >/dev/null 2>&1 || true
m launch "$APP" >/dev/null
m scroll-to 'label=Audio Demo' >/dev/null 2>&1 || true
m tap 'label=Audio Demo' >/dev/null
m wait testid=audioState >/dev/null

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
sleep 1.5
step audio start
step tap testid=audioSequence
m wait testid=audioState --for text --text finished --timeout 20s >/dev/null 2>&1 || true
step text testid=audioState
if [ "$KIND" = android-phone ]; then
  step audio stop --expect 440:1.8-2.3,880:1.8-2.3
  step audio stop
  # A last change on screen puts the final frame into the recording.
  m tap label=Back >/dev/null 2>&1 || true
fi
sleep 1
m record stop -o "$RAW/audio.mp4" >/dev/null
RECORDING=
cp "$RAW/audio.mp4" "$EV/audio.mp4"
"$HERE/mask-status-bar.sh" "$KIND" "$EV/audio.mp4"
cut -f1-3 "$STEPS" | cut -c1-260
