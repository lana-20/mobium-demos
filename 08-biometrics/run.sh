#!/bin/sh
# Biometric sign-in, with the right face or finger and a stranger's, on
# MobiumApp's Biometrics Demo. Prints a transcript, each command and what it
# printed, and keeps it in evidence/<android|ios>.txt.
#
#   ./run.sh <android-emulator-serial | ios-simulator-udid>
#
# Enrolls a face or a finger if none is, and unenrolls it after; on an
# emulator that also sets, and then removes, a screen-lock PIN. A real phone
# is refused: a person's face is not Mobium's to present.
#
# After a failed touch, Android's sensor cools down: on the emulator for up
# to 10 s, and a finger inside the cooldown locks it out. So each touch on
# Android comes 11 s after the last. Five strangers in a row lock the
# device, and its PIN, 1111, unlocks it.
#
# The emulator keeps two counts of failures, so one run would start where
# the last stopped. Its fingerprint driver's count lengthens each cooldown
# until the driver restarts. Android's count of failures in a row locks the
# device on the fifth, until a sign-in or the PIN. On Android this restarts
# the driver first, then unlocks once with the PIN; the restart needs su,
# which a Google APIs emulator image has.
set -e
DEV="$1"
case "$DEV" in
  *-*-*-*-*) KIND=ios ;;
  emulator-*) KIND=android ;;
  *) echo "usage: $0 <android-emulator-serial | ios-simulator-udid>" >&2; exit 2 ;;
esac
command -v "${MOBIUM:-mobium}" >/dev/null 2>&1 || { echo "$0: needs mobium on PATH" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo8
APP=dev.mobium.mobiumapp
OUT="$HERE/evidence/$KIND.txt"
m() { "$MOBIUM" --device "$DEV" "$@"; }
show() {
  printf '$ mobium' >> "$OUT"; for a in "$@"; do case "$a" in *[!A-Za-z0-9_=@.:/-]*) printf " '%s'" "$a" ;; *) printf ' %s' "$a" ;; esac; done >> "$OUT"; echo >> "$OUT"
  m "$@" 2>&1 | grep -v -E '^(waiting for|the simulator is on its home)' >> "$OUT" || true
}
# prompt waits until the system's prompt is in front of the app.
prompt() {
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    [ "$(m current 2>/dev/null)" != "$APP" ] && return 0
    sleep 0.5
  done
  echo "the biometric prompt never came up" >&2; exit 1
}
# away puts the prompt away, whichever it is, and comes back to the app.
away() {
  for _ in 1 2 3; do
    [ "$(m current 2>/dev/null)" = "$APP" ] && return 0
    m tap 'label=Cancel' >/dev/null 2>&1 || m press back >/dev/null 2>&1 || true
    sleep 1
  done
}
: > "$OUT"
was=$(m biometric 2>/dev/null | head -1)
case "$was" in [Nn]o\ *) enrolled_here=1 ;; *) enrolled_here= ;; esac
trap 'away; [ -n "$enrolled_here" ] && m biometric unenroll >/dev/null 2>&1; m daemon stop >/dev/null 2>&1 || true' EXIT INT TERM

echo "# Enrolled, and the app sees it" >> "$OUT"
show biometric
[ -n "$enrolled_here" ] && show biometric enroll
if [ "$KIND" = android ]; then
  # A fresh sensor: restart the driver, which clears its count, then unlock
  # once with the PIN, which clears Android's.
  command -v adb >/dev/null 2>&1 || { echo "$0: needs adb on PATH" >&2; exit 2; }
  A="adb -s $DEV shell su 0"
  pid=$($A pidof android.hardware.biometrics.fingerprint-service.ranchu) || { echo "$0: the emulator has no su; use a Google APIs image" >&2; exit 2; }
  $A kill "$pid"; sleep 1
  $A start vendor.biometrics.fingerprint-service.ranchu; sleep 2
  m lock lock >/dev/null
  adb -s "$DEV" shell input keyevent KEYCODE_WAKEUP; sleep 1
  m swipe up >/dev/null; sleep 1
  for _ in 1 2 3 4; do m tap 'text="1"' >/dev/null; done
  m tap label=Enter >/dev/null; sleep 2
  [ "$(m lock)" = unlocked ] || { echo "$0: could not unlock the emulator with its PIN" >&2; exit 1; }
fi
m terminate "$APP" >/dev/null 2>&1 || true
m launch "$APP" >/dev/null
m scroll-to 'label=Biometrics Demo' >/dev/null 2>&1 || true
m tap 'label=Biometrics Demo' >/dev/null
show text testid=bioHardware
show text testid=bioEnrolled

echo >> "$OUT"; echo "# Nothing is asking yet" >> "$OUT"
show biometric nomatch
[ "$KIND" = android ] && sleep 11   # past the cooldown, in case the touch counted

echo >> "$OUT"; echo "# A stranger, then the right one" >> "$OUT"
show tap testid=bioSignIn
prompt
show biometric nomatch
[ "$KIND" = android ] && sleep 11   # past the sensor's cooldown
show biometric match
sleep 1
away
show text testid=bioOutcome

echo >> "$OUT"; echo "# Strangers until it gives up, then the way back" >> "$OUT"
show tap testid=bioSignIn
prompt
if [ "$KIND" = android ]; then
  # Strangers, each past the cooldown, until the device locks. The way back
  # is the PIN, at the lock screen: here the emulator's, which Mobium set on
  # enrolling.
  for n in 1 2 3 4 5 6; do
    [ "$n" -gt 1 ] && sleep 11
    show biometric nomatch
    [ "$(m lock 2>/dev/null)" = locked ] && break
  done
  show lock
  m swipe up >/dev/null; sleep 1
  for _ in 1 2 3 4; do m tap 'text="1"' >/dev/null; done
  m tap label=Enter >/dev/null; sleep 2
  show lock
  show text testid=bioOutcome
  show tap testid=bioSignIn
  prompt
  show biometric match
else
  # The simulator's Face ID sheet takes one stranger, then waits for a match
  # or Cancel.
  show biometric nomatch
  show biometric nomatch
  show biometric match
fi
sleep 1
away
show text testid=bioOutcome
show text testid=bioAttempts
cat "$OUT"
