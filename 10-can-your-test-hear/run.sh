#!/bin/sh
# What an app played, heard and asserted, on MobiumApp's Audio Demo. Prints a
# transcript, each command and what it printed, and keeps it and the WAVs in
# evidence/.
#
#   ./run.sh <android-emulator-serial | ios-simulator-udid>
#
# An emulator's sound is captured whole; a simulator's through a process tap
# on the Mac, which needs macOS's System Audio Recording allowed for the
# terminal that runs mobium. A real phone's sound is not captured. Needs
# mobium on PATH (or MOBIUM=<path>) and MobiumApp on the device.
set -e
DEV="$1"
case "$DEV" in
  *-*-*-*-*) KIND=ios ;;
  emulator-*) KIND=android ;;
  *) echo "usage: $0 <android-emulator-serial | ios-simulator-udid>" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo10
EV="$HERE/evidence"
OUT="$EV/$KIND.txt"
m() { "$MOBIUM" --device "$DEV" "$@"; }
# show prints a command as typed and what it printed, with evidence/'s own
# path left off both.
show() {
  { printf '$ mobium'; for a in "$@"; do case "$a" in *[!A-Za-z0-9_=@.:/,-]*) printf " '%s'" "$a" ;; *) printf ' %s' "$a" ;; esac; done; echo; } | sed "s|$EV/||g" >> "$OUT"
  m "$@" 2>&1 | grep -v -E '^(waiting for|the simulator is on its home)' | sed "s|$EV/||g" >> "$OUT" || true
}
trap 'm audio stop -o "$EV/leftover.wav" >/dev/null 2>&1 || true; rm -f "$EV/leftover.wav"; m daemon stop >/dev/null 2>&1 || true' EXIT INT TERM
: > "$OUT"
m lock unlock >/dev/null 2>&1 || true
m terminate dev.mobium.mobiumapp >/dev/null 2>&1 || true
m launch dev.mobium.mobiumapp >/dev/null
m scroll-to 'label=Audio Demo' >/dev/null 2>&1 || true
m tap 'label=Audio Demo' >/dev/null

echo "# The app says it is playing" >> "$OUT"
show tap testid=audioSilent
show text testid=audioState
show audio start
show tap testid=audioSilent
sleep 3
show audio stop -o "$EV/$KIND-silent.wav" --expect silence

echo >> "$OUT"; echo "# 440 Hz, a second of silence, 880 Hz" >> "$OUT"
show audio start
show tap testid=audioSequence
sleep 6
show audio stop -o "$EV/$KIND-sequence.wav" --expect 440:1.8-2.3,880:1.8-2.3

echo >> "$OUT"; echo "# The wrong order fails, and says what was heard" >> "$OUT"
show audio start
show tap testid=audioSequence
sleep 6
show audio stop -o "$EV/$KIND-wrong.wav" --expect 880,440

if [ "$KIND" = android ]; then
  echo >> "$OUT"; echo "# A call over the sound" >> "$OUT"
  show audio start --app dev.mobium.mobiumapp
  show tap testid=audioSequence
  sleep 1
  show call
  sleep 2
  show call hang
  sleep 4
  show audio stop -o "$EV/$KIND-call.wav"
fi
cat "$OUT"
