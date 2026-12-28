#!/bin/sh
# Record the Inbox Demo for the video: the faint line, Ana's P.S., and
# Track order tapped by hand, which the app's state line records.
#
#   ./record.sh <android-serial | iphone-udid | simulator-udid>
#
# Writes evidence/inbox.mp4 from an emulator, evidence/inbox-ios.mp4 from a
# simulator, and evidence/<android-phone | iphone>/inbox.mp4 from a phone.
# A phone's take goes to capture/ first, which git ignores, and its status
# bar is blurred in the copy. The video reads its step times off the frames.
set -e
DEV="$1"
case "$DEV" in
  emulator-*) KIND=android; OUT=inbox.mp4 ;;
  ????????-????-????-????-????????????) KIND=simulator; OUT=inbox-ios.mp4 ;;
  ????????-????????????????) KIND=iphone; OUT=inbox.mp4 ;;
  ?*) KIND=android-phone; OUT=inbox.mp4 ;;
  *) echo "usage: $0 <android-serial | iphone-udid | simulator-udid>" >&2; exit 2 ;;
esac
command -v mobium >/dev/null 2>&1 || { echo "$0: needs mobium on PATH (pip install mobium)" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence"; RAW="$EV"
case $KIND in android-phone|iphone)
  command -v ffmpeg >/dev/null 2>&1 || { echo "$0: needs ffmpeg on PATH" >&2; exit 2; }
  EV="$HERE/evidence/$KIND"; RAW="$HERE/capture/$KIND"; mkdir -p "$EV" "$RAW" ;;
esac
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo2-rec
M="mobium --device $DEV"
RECORDING=
cleanup() {
  status=$?
  trap - EXIT
  set +e
  [ -n "$RECORDING" ] && $M record stop -o /dev/null >/dev/null 2>&1
  mobium daemon stop >/dev/null 2>&1
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# A new emulator starts on its lock screen, where an app cannot open.
$M lock unlock >/dev/null 2>&1 || true
$M terminate "$APP" >/dev/null 2>&1 || true
$M launch "$APP" >/dev/null
$M text | grep -q "^Inbox$" || $M tap testid=inboxBtn >/dev/null

$M record start >/dev/null
RECORDING=1

load() {
  $M fill testid=inboxSeed "$1" >/dev/null
  $M tap testid=inboxLoadBtn >/dev/null
  $M wait "text=seed=$1" --for visible >/dev/null 2>&1 || $M text | grep -q "seed=$1"
}

sleep 1
load 1000003; sleep 4
load 9000003; sleep 4
$M tap testid=trackBtn >/dev/null
$M text | grep -q 'tracked=true' || { echo "$0: the tap was not recorded by the app" >&2; exit 1; }
sleep 3
$M record stop -o "$RAW/$OUT" >/dev/null
RECORDING=
if [ "$RAW" != "$EV" ]; then
  cp "$RAW/$OUT" "$EV/$OUT"
  "$HERE/mask-status-bar.sh" $KIND "$EV/$OUT"
fi
