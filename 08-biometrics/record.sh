#!/bin/sh
# Record a stranger, then the right face or finger, on MobiumApp's
# Biometrics Demo, for the GIF and the video. The line under the button says
# what the app made of each sign-in. Android draws its prompt as a secure
# window, so a recording shows it black.
#
#   ./record.sh <android-emulator-serial | ios-simulator-udid>
#
# Writes evidence/<kind>/signin.mp4 and steps.txt: each command, the
# seconds into the recording it was sent at, and what it answered.
# Enrolls a face or a finger if none is, and unenrolls it after.
set -e
DEV="$1"
case "$DEV" in
  emulator-*) KIND=android ;;
  ????????-????-????-????-????????????) KIND=simulator ;;
  *) echo "usage: $0 <android-emulator-serial | ios-simulator-udid>" >&2; exit 2 ;;
esac
command -v mobium >/dev/null 2>&1 || { echo "$0: needs mobium on PATH" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence/$KIND"
mkdir -p "$EV"
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo8-rec
M="mobium --device $DEV"
RECORDING=
here=
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$RECORDING" ] && $M record stop -o /dev/null >/dev/null 2>&1
  $M tap 'label=Cancel' >/dev/null 2>&1
  [ -n "$here" ] && $M biometric unenroll >/dev/null 2>&1
  $M terminate "$APP" >/dev/null 2>&1
  mobium daemon stop >/dev/null 2>&1
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# A new emulator starts on its lock screen, where an app cannot open.
$M lock unlock >/dev/null 2>&1 || true
case "$($M biometric | head -1)" in [Nn]o\ *) here=1; $M biometric enroll >/dev/null ;; esac
$M terminate "$APP" >/dev/null 2>&1 || true
$M launch "$APP" >/dev/null
$M scroll-to 'label=Biometrics Demo' >/dev/null 2>&1 || true
$M tap 'label=Biometrics Demo' >/dev/null
$M wait testid=bioOutcome >/dev/null

$M record start >/dev/null
RECORDING=1
T0=$(python3 -c 'import time; print(time.time())')
STEPS="$EV/steps.txt"
: > "$STEPS"
step() {
  at=$(python3 -c "import time; print(f'{time.time() - $T0:.1f}')")
  said=$($M "$@" 2>&1 | head -1) || true
  printf '%s\t%s\t%s\n' "$at" "$*" "$said" >> "$STEPS"
}
sleep 2
step tap testid=bioSignIn
for _ in 1 2 3 4 5 6 7 8 9 10; do [ "$($M current)" != "$APP" ] && break; sleep 0.5; done
sleep 1.5
step biometric nomatch
if [ "$KIND" = android ]; then sleep 11; else sleep 2.5; fi   # Android: past the cooldown
step biometric match
sleep 2.5
step text testid=bioOutcome
sleep 1
$M record stop -o "$EV/signin.mp4" >/dev/null
RECORDING=
cat "$STEPS"
