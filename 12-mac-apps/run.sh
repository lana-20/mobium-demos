#!/bin/sh
# Drive a native Mac app with Mobium, step by step, and film it.
#
#   ./run.sh                          # inside a macOS virtual machine
#   MOBIUM_DESKTOP_HOST=1 ./run.sh    # on this Mac: it moves the real pointer
#                                     # and types on the real keyboard
#
# On a Mac that is not a virtual machine it first shows Mobium refusing, with
# the variable unset. MOBIUM_APPS holds every call to MobiumDesk: an action
# with another app in front is refused. Needs mobium and swiftc, and
# Accessibility and Screen Recording for the terminal.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
for t in "$MOBIUM" swiftc; do
  command -v "$t" >/dev/null || { echo "$0: needs $t" >&2; exit 2; }
done
MOBIUM="$(command -v "$MOBIUM")"
APP=dev.mobium.desk
unset MOBIUM_REMOTE MOBIUM_GRID
if [ "$(sysctl -n kern.hv_vmm_present)" = 1 ]; then KIND=vm; else KIND=mac; fi
EV="$HERE/evidence/$KIND"
WORK="$(mktemp -d)"
REC=
cleanup() {
  st=$?
  trap - EXIT
  set +e
  [ -n "$REC" ] && kill -INT "$REC" 2>/dev/null && wait "$REC"
  pkill -x MobiumDesk
  for s in demo12 demo12-refusal; do MOBIUM_SESSION=$s "$MOBIUM" daemon stop >/dev/null 2>&1; done
  rm -rf "$WORK"
  exit $st
}
trap cleanup EXIT
trap 'exit 130' INT TERM
mkdir -p "$EV"
OUT="$EV/steps.txt"
: > "$OUT"
fail() { echo "FAIL: $*" | tee -a "$OUT" >&2; exit 1; }
put() { printf '%s\n' "$*" | tee -a "$OUT"; }

# Mobium drives the app in front, and reads it too. Someone at this Mac can
# bring another app forward, so every command first checks, and stops.
front() { lsappinfo info -only bundleid "$(lsappinfo front)" | grep -q "\"$APP\""; }
guard() { front || fail "another app came to the front, so the run stopped: leave the Mac alone while it runs"; }

# ok ARGS: run a command, show it and its answer; it must succeed.
# no ARGS: the same, and it must be refused.
try() {
  shown=
  for a in "$@"; do
    case "$a" in *[\ ,]*) a="'$a'" ;; esac
    shown="$shown $a"
  done
  put "\$ mobium --device macos$shown"
  guard
  set +e
  ans=$("$MOBIUM" --device macos "$@" 2>&1); code=$?
  set -e
  put "$ans"
}
ok() { try "$@"; [ $code = 0 ] || fail "exit $code"; sleep "${PAUSE:-0.6}"; }
no() { try "$@"; [ $code != 0 ] || fail "this should have been refused"; sleep "${PAUSE:-0.6}"; }
quiet() { guard; "$MOBIUM" --device macos "$@" >/dev/null 2>&1; }
count() { quiet wait "text=Count: $1" --timeout 5s || fail "the app does not say Count: $1"; put "# the app says Count: $1"; }

if [ $KIND = mac ]; then
  put "# without the override, on a Mac that is not a virtual machine"
  put '$ mobium --device macos map'
  set +e
  ans=$(env -u MOBIUM_DESKTOP_HOST MOBIUM_SESSION=demo12-refusal "$MOBIUM" --device macos map 2>&1); code=$?
  set -e
  put "$ans"
  echo "$ans" | grep -q "not a virtual machine" && [ $code = 8 ] || fail "Mobium did not refuse (exit $code)"
  [ "$MOBIUM_DESKTOP_HOST" = 1 ] || { echo "Stopping: MOBIUM_DESKTOP_HOST=1 would drive this Mac." >&2; exit 2; }
fi

export MOBIUM_SESSION=demo12 MOBIUM_APPS=$APP
"$HERE/build.sh" >/dev/null
pkill -x MobiumDesk && sleep 1
open "$HERE/build/MobiumDesk.app"
i=0
until front; do i=$((i + 1)); [ $i -lt 50 ] || fail "MobiumDesk did not come to the front"; sleep 0.2; done
quiet wait testid=username --timeout 15s || fail "MobiumDesk did not show its login"
"$HERE/build/recorder" $APP "$WORK/take.mov" > "$WORK/rec.log" 2>&1 &
REC=$!
i=0
until grep -q recording "$WORK/rec.log"; do
  i=$((i + 1)); [ $i -lt 50 ] && kill -0 $REC 2>/dev/null || fail "no recording: $(cat "$WORK/rec.log")"
  sleep 0.2
done
sleep 1

put ""; put "# read the window through Accessibility"
ok map
put ""; put "# type, and sign in"
ok fill testid=username mobium
ok fill testid=password hunter2
ok tap 'label=Sign In,role=button'
ok wait 'text=Signed in as mobium'
put ""; put "# click, then right-click"
ok tap testid=increment
count 1
ok tap testid=increment --button right
ok tap 'label=Add Ten'
count 11
put ""; put "# the menu bar, then its shortcut"
ok tap label=Probe
no tap testid=increment
ok tap 'label=Reset Counter'
count 0
ok tap testid=increment
count 1
ok press cmd+shift+r
count 0
put ""; put "# a click behind a sheet is refused"
ok tap testid=show-sheet
quiet wait testid=dismiss --timeout 5s || fail "the sheet did not open"
no tap testid=increment
ok alert --button Dismiss
count 0
put ""; put "# scroll to a row out of view"
ok scroll-to 'text=Row 35'
sleep 1
ok screenshot -o "$WORK/window.png"
sed -i '' "s#$WORK/##g" "$OUT"

kill -INT $REC; wait $REC || fail "the recorder failed: $(cat "$WORK/rec.log")"
REC=
cp "$WORK/window.png" "$EV/window.png"
mkdir -p "$HERE/capture/$KIND"
cp "$WORK/take.mov" "$HERE/capture/$KIND/run.mov"
put ""; put "PASS"
