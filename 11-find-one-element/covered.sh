#!/bin/sh
# Finding one element is not enough to tap it. On MobiumApp's Obstruction
# Demo, tap a target a sheet covers, one half covered, and one under an
# overlay hidden from accessibility, and show what Mobium answers, beside a
# recording of the screen. Then hit-test the hidden one: on iOS the tree
# does not hold that overlay, so only a hit test finds it.
#
#   ./covered.sh <emulator-serial | simulator-udid>
#
# Writes evidence/<kind>/covered.mp4 and covered.txt.
set -e
DEV="$1"
case "$DEV" in
  emulator-*) KIND=android ;;
  ????????-????-????-????-????????????) KIND=simulator ;;
  *) echo "usage: $0 <emulator-serial | simulator-udid>" >&2; exit 2 ;;
esac
command -v mobium >/dev/null 2>&1 || { echo "$0: needs mobium on PATH" >&2; exit 2; }
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence/$KIND"
mkdir -p "$EV"
APP=dev.mobium.mobiumapp
export MOBIUM_SESSION=demo11-cov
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
$M scroll-to testid=obstructionBtn >/dev/null
$M tap testid=obstructionBtn >/dev/null
$M wait testid=obstructionOutcome >/dev/null

$M record start >/dev/null
RECORDING=1
T0=$(python3 -c 'import time; print(time.time())')
OUT="$EV/covered.txt"
: > "$OUT"
# step <verb> <locator>: send it, then log when, the command, what Mobium said and
# the app's own line.
step() {
  at=$(python3 -c "import time; print(f'{time.time() - $T0:.1f}')")
  said=$($M "$1" "$2" 2>&1 | head -1) || true
  sleep 1.5
  printf '%s\t$ mobium %s %s\n%s\napp: %s\n' "$at" "$1" "$2" "$said" "$($M text testid=obstructionOutcome)" >> "$OUT"
}
sleep 2
step tap testid=fullTarget
step tap testid=halfTarget
step tap testid=hiddenTarget
step hit-test testid=hiddenTarget
sleep 1.5
$M record stop -o "$EV/covered.mp4" >/dev/null
RECORDING=
cat "$OUT"
