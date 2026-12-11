#!/bin/sh
# Record MobiumApp's Audio Demo while Mobium listens, for the GIF and the
# video: the silent player, the sequence heard and asserted, and on an
# emulator, a call over it.
#
#   ./record.sh <android-emulator-serial | ios-simulator-udid>
#
# Writes evidence/<android|simulator>/audio.mp4, each capture's WAV, and
# steps.txt: each command, the seconds into the recording it was sent at and
# answered at, and what it answered. Needs mobium on PATH (or
# MOBIUM=<path>), python3, and MobiumApp on the device; a simulator also
# needs System Audio Recording allowed for the terminal.
set -e
DEV="$1"
case "$DEV" in
  *-*-*-*-*) KIND=simulator ;;
  emulator-*) KIND=android ;;
  *) echo "usage: $0 <android-emulator-serial | ios-simulator-udid>" >&2; exit 2 ;;
esac
MOBIUM="${MOBIUM:-mobium}"
command -v "$MOBIUM" >/dev/null 2>&1 || { echo "$0: needs mobium on PATH" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || { echo "$0: needs python3" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence/$KIND"
mkdir -p "$EV"
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo10-rec
m() { "$MOBIUM" --device "$DEV" "$@"; }

RECORDING=
# The daemon is stopped last: a command after a stop starts another.
cleanup() {
  status=$?
  trap - EXIT
  set +e
  m audio stop -o "$EV/leftover.wav" >/dev/null 2>&1; rm -f "$EV/leftover.wav"
  [ -n "$RECORDING" ] && m record stop -o /dev/null >/dev/null 2>&1
  m daemon stop >/dev/null 2>&1
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

m lock unlock >/dev/null 2>&1 || true
m terminate "$APP" >/dev/null 2>&1 || true
m launch "$APP" >/dev/null
m scroll-to 'label=Audio Demo' >/dev/null 2>&1 || true
m tap 'label=Audio Demo' >/dev/null
m wait testid=audioState >/dev/null

m record start >/dev/null
RECORDING=1
T0=$(python3 -c 'import time; print(time.time())')
STEPS="$EV/steps.txt"
: > "$STEPS"
now() { python3 -c "import time; print(f'{time.time() - $T0:.2f}')"; }
step() {
  at=$(now)
  said=$(m "$@" 2>&1 | sed "s|$EV/||g" | head -1) || true
  printf '%s\t%s\t%s\t%s\n' "$at" "$(now)" "$(printf '%s' "$*" | sed "s|$EV/||g")" "$said" >> "$STEPS"
}
finished() { m wait testid=audioState --for text --text finished --timeout 20s >/dev/null 2>&1 || true; }

sleep 1.5
# The app says it is playing; the capture hears nothing.
step audio start
step tap testid=audioSilent
step text testid=audioState
finished
sleep 0.8
step audio stop -o "$EV/silent.wav" --expect silence
sleep 1
# 440 Hz, a second of silence, 880 Hz, heard and asserted.
step audio start
step tap testid=audioSequence
finished
sleep 0.8
step audio stop -o "$EV/sequence.wav" --expect 440:1.8-2.3,880:1.8-2.3
if [ "$KIND" = android ]; then
  sleep 1
  # A call one second into the sequence.
  step audio start --app "$APP"
  step tap testid=audioSequence
  sleep 1
  step call
  sleep 2
  step call hang
  finished
  sleep 1
  step audio stop -o "$EV/call.wav"
fi
sleep 1
m record stop -o "$EV/audio.mp4" >/dev/null
RECORDING=
cut -f1-4 "$STEPS" | cut -c1-200
