#!/bin/sh
# What Mobium does when somebody moves the mouse during a scroll, filmed. The
# hand is a small program, so it happens every time.
#
#   ./moved.sh
#
# Leave the Mac alone until it ends, about 15 seconds.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
for t in "$MOBIUM" swiftc; do command -v "$t" >/dev/null || { echo "$0: needs $t" >&2; exit 2; }; done
MOBIUM="$(command -v "$MOBIUM")"
unset MOBIUM_REMOTE MOBIUM_GRID
export MOBIUM_SESSION=demo12-moved MOBIUM_APPS=dev.mobium.desk
EV="$HERE/evidence"
mkdir -p "$EV" "$HERE/capture"
WORK="$(mktemp -d)"
REC=
cleanup() {
  st=$?; trap - EXIT; set +e
  [ -n "$REC" ] && kill -INT "$REC" 2>/dev/null && wait "$REC"
  pkill -x MobiumDesk
  "$MOBIUM" daemon stop >/dev/null 2>&1
  rm -rf "$WORK"; exit $st
}
trap cleanup EXIT
trap 'exit 130' INT TERM
fail() { echo "FAIL: $*" >&2; exit 1; }
"$HERE/build.sh" >/dev/null
pkill -x MobiumDesk && sleep 1
open "$HERE/build/MobiumDesk.app"
"$MOBIUM" --device macos wait testid=increment --timeout 15s >/dev/null || fail "MobiumDesk did not open"
"$HERE/build/recorder" $MOBIUM_APPS "$HERE/capture/moved.mov" > "$WORK/rec.log" 2>&1 &
REC=$!
i=0; until grep -q recording "$WORK/rec.log"; do i=$((i + 1)); [ $i -lt 50 ] || fail "no recording: $(cat "$WORK/rec.log")"; sleep 0.2; done
sleep 1
"$HERE/build/hand" 1600000 &
echo "\$ mobium --device macos scroll-to 'text=Row 35'" | tee "$EV/moved.txt"
code=0
"$MOBIUM" --device macos scroll-to 'text=Row 35' > "$WORK/out" 2>&1 || code=$?
tee -a "$EV/moved.txt" < "$WORK/out"
sleep 2
kill -INT $REC; wait $REC || fail "the recorder failed: $(cat "$WORK/rec.log")"
REC=
[ $code != 0 ] || fail "the scroll was not refused"
grep -q "the pointer moved away" "$WORK/out" || fail "it was refused for another reason"
echo PASS
