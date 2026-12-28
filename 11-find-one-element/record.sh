#!/bin/sh
# Record the Table Demo while the locators run, for the GIF and the video:
# a repeated label refused, More within Item 2, none within Item 8, the
# third Delete, and Item 25's More scrolled to and pressed. The app's own
# line at the top says which button each press reached.
#
#   ./record.sh <android-serial | iphone-udid | simulator-udid>
#
# Writes evidence/<kind>/table.mp4 and steps.txt: each locator, the seconds
# into the recording it was sent at, and what the app said after. A
# phone's take goes to capture/ first, which git ignores, and is masked in
# the copy.
set -e
DEV="$1"
case "$DEV" in
  emulator-*) KIND=android ;;
  ????????-????-????-????-????????????) KIND=simulator ;;
  ????????-????????????????) KIND=iphone ;;
  ?*) KIND=android-phone ;;
  *) echo "usage: $0 <android-serial | iphone-udid | simulator-udid>" >&2; exit 2 ;;
esac
need() { command -v "$1" >/dev/null 2>&1 || { echo "$0: needs $1 on PATH" >&2; exit 2; }; }
need mobium
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence/$KIND"; RAW="$EV"
case $KIND in android-phone|iphone) need ffmpeg; RAW="$HERE/capture/$KIND" ;; esac
mkdir -p "$EV" "$RAW"
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo11-rec
M="mobium --device $DEV"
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

# A new emulator starts on its lock screen, where an app cannot open.
$M lock unlock >/dev/null 2>&1 || true
$M terminate "$APP" >/dev/null 2>&1 || true
$M launch "$APP" >/dev/null
$M scroll-to 'text="Table Demo"' >/dev/null
$M tap 'text="Table Demo"' >/dev/null
$M wait testid=tableOutcome >/dev/null

$M record start >/dev/null
RECORDING=1
T0=$(python3 -c 'import time; print(time.time())')
STEPS="$EV/steps.txt"
: > "$STEPS"
# step <verb> <locator>: send it, then log when, what it answered, and the
# app's own line.
step() {
  at=$(python3 -c "import time; print(f'{time.time() - $T0:.1f}')")
  said=$($M "$1" "$2" 2>&1 | head -1) || true
  sleep 1.5
  printf '%s\t%s %s\t%s\t%s\n' "$at" "$1" "$2" "$said" "$($M text testid=tableOutcome)" >> "$STEPS"
}
sleep 2
step tap label=More
step tap 'label=More within "Item 2"'
step find 'label=More within "Item 8"'
step tap 'label="Delete",nth=3'
step scroll-to 'label=More within "Item 25"'
step tap 'label=More within "Item 25"'
sleep 2
$M record stop -o "$RAW/table.mp4" >/dev/null
RECORDING=
if [ "$RAW" != "$EV" ]; then
  cp "$RAW/table.mp4" "$EV/table.mp4"
  "$HERE/mask-status-bar.sh" $KIND "$EV/table.mp4"
fi
cat "$STEPS"
