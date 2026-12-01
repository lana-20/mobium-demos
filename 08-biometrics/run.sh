#!/bin/sh
# Biometric sign-in, with the right face or finger and a stranger's, on
# MobiumApp's Biometrics Demo. Prints a transcript, each command and what it
# printed, and keeps it in evidence/<android|ios>.txt.
#
#   ./run.sh <android-emulator-serial | ios-simulator-udid>
#
# Enrolls a face or a finger if none is, and unenrolls it after; on an
# emulator that also sets, and then removes, a screen-lock PIN. A real phone
# is refused: a person's face is not Mobium's to present. Android counts
# failed touches across prompts and locks the sensor out for 30 seconds
# after five, so run it again no sooner than that.
set -e
DEV="$1"
case "$DEV" in
  *-*-*-*-*) KIND=ios ;;
  emulator-*) KIND=android ;;
  *) echo "usage: $0 <android-emulator-serial | ios-simulator-udid>" >&2; exit 2 ;;
esac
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
m terminate "$APP" >/dev/null 2>&1 || true
m launch "$APP" >/dev/null
m scroll-to 'label=Biometrics Demo' >/dev/null 2>&1 || true
m tap 'label=Biometrics Demo' >/dev/null
show text testid=bioHardware
show text testid=bioEnrolled

echo >> "$OUT"; echo "# A stranger, then the right one" >> "$OUT"
show tap testid=bioSignIn
prompt
show biometric nomatch
show biometric match
sleep 1
away
show text testid=bioOutcome

echo >> "$OUT"; echo "# Strangers until it gives up, then the way back" >> "$OUT"
show tap testid=bioSignIn
prompt
if [ "$KIND" = android ]; then
  # Five strangers lock the sensor out, and Android offers the device's PIN:
  # here the emulator's, which Mobium set on enrolling. A PIN is a person's
  # own way back, and it clears the count of failed touches.
  for _ in 1 2 3 4 5; do show biometric nomatch; done
  for _ in 1 2 3 4; do m tap 'text="1"' >/dev/null; done
  show tap label=Enter
  sleep 2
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
