#!/bin/sh
# Face ID or a fingerprint on a real phone, answered through Mobium's gray
# box: MobiumApp built as a test build (MOBIUM_GRAYBOX_BIOMETRICS=1) and
# launched with --gray-box asks the test instead of the sensor, and draws no
# prompt. A stranger, then the right one; then strangers until it locks out.
#
#   ./graybox.sh <iphone-udid | pixel-serial>
#
# Writes evidence/<kind>/graybox.txt, the transcript, and graybox.mp4, a
# recording of the app. The raw take goes to capture/, which git ignores,
# and the copy has its status bar blurred. Nothing on the phone changes:
# its own face or finger is never enrolled or presented.
set -e
DEV="$1"
case "$DEV" in
  ????????-????????????????) KIND=iphone ;;
  emulator-*|????????-????-????-????-????????????|'') echo "usage: $0 <iphone-udid | pixel-serial>: a real phone" >&2; exit 2 ;;
  *) KIND=android-phone ;;
esac
for t in mobium ffmpeg; do command -v $t >/dev/null 2>&1 || { echo "$0: needs $t on PATH" >&2; exit 2; }; done
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence/$KIND"; RAW="$HERE/capture/$KIND"
mkdir -p "$EV" "$RAW"
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo8-gb
M="mobium --device $DEV"
OUT="$EV/graybox.txt"
RECORDING=
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$RECORDING" ] && $M record stop -o /dev/null >/dev/null 2>&1
  $M terminate "$APP" >/dev/null 2>&1
  mobium daemon stop >/dev/null 2>&1
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
show() {
  printf '$ mobium' >> "$OUT"; for a in "$@"; do case "$a" in *[!A-Za-z0-9_=@.:/-]*) printf " '%s'" "$a" ;; *) printf ' %s' "$a" ;; esac; done >> "$OUT"; echo >> "$OUT"
  $M "$@" 2>&1 | grep -v -E '^(starting WebDriverAgent|waiting for)' | sed "s/$DEV/<phone>/g" >> "$OUT" || true
}

: > "$OUT"
$M terminate "$APP" >/dev/null 2>&1 || true
echo "# A test build, launched with the gray box" >> "$OUT"
show launch --gray-box "$APP"
$M scroll-to 'label=Biometrics Demo' >/dev/null 2>&1 || true
$M tap 'label=Biometrics Demo' >/dev/null
show text testid=bioAnsweredBy

$M record start >/dev/null
RECORDING=1
sleep 1.5
echo >> "$OUT"; echo "# A stranger, then the right one" >> "$OUT"
show tap testid=bioSignIn
show biometric
show biometric nomatch
sleep 1
show biometric match
sleep 1
show text testid=bioOutcome

echo >> "$OUT"; echo "# Strangers until it locks out" >> "$OUT"
show tap testid=bioSignIn
show biometric nomatch
sleep 0.8
show biometric nomatch
sleep 0.8
show biometric nomatch
sleep 1
show text testid=bioOutcome
sleep 1.5
# Android writes a frame only when the next change comes, so a last change
# (back to the app's list) puts the lockout's frame into the recording.
$M tap label=Back >/dev/null; sleep 1
$M record stop -o "$RAW/graybox.mp4" >/dev/null
RECORDING=
cp "$RAW/graybox.mp4" "$EV/graybox.mp4"
"$HERE/mask-status-bar.sh" "$KIND" "$EV/graybox.mp4"
cat "$OUT"
