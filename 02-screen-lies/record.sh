#!/bin/sh
# Record the Inbox Demo for the video: the faint line, Ana's P.S., and
# Track order tapped by hand, which the app's state line records.
#
#   ./record.sh <android-emulator-serial | simulator-udid>
#
# Writes evidence/inbox.mp4 from an emulator, evidence/inbox-ios.mp4 from a
# simulator. The video reads its step times off the frames.
set -e
DEV="$1"
case "$DEV" in
  emulator-*) OUT=inbox.mp4 ;;
  ????????-????-????-????-????????????) OUT=inbox-ios.mp4 ;;
  *) echo "usage: $0 <android-emulator-serial | simulator-udid>" >&2; exit 2 ;;
esac
command -v mobium >/dev/null 2>&1 || { echo "$0: needs mobium on PATH (pip install --pre mobium)" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence"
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
$M record stop -o "$EV/$OUT" >/dev/null
RECORDING=
