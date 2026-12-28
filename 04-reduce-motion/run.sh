#!/bin/sh
# Animations on, then reduced, on one device, timed by the app itself.
#
#   ./run.sh <android-serial | ios-udid> [rounds]     # an emulator, a simulator or a phone
#
# MobiumApp's Motion Demo has two targets that slide in after Replay: one
# honors the system's reduce-motion setting, one is a control that slides
# whatever it says. Each reports how long after Replay the tap reached it.
# For each condition, each round: a fresh launch, the Motion Demo, Replay and
# a tap on each target, and the wall-clock time of the honoring half.
#
# "Reduced" is `mobium accessibility reduce_motion on`: all three animation
# scales at 0 on Android, Reduce Motion on iOS. It is device-wide; the
# device's own value is read first and put back however the script ends.
# Needs mobium on PATH (or MOBIUM=<path>) and MobiumApp on the device.
set -e
DEV="$1"; ROUNDS="${2:-5}"
[ -n "$DEV" ] || { echo "usage: $0 <android-serial | ios-udid> [rounds]" >&2; exit 2; }
# On a phone the setting is its owner's: it is read first and put back
# however the script ends, and Mobium puts it back when the session ends.
case "$DEV" in
  *-*-*-*-*) KIND=ios; DRV="--driver wda" ;;
  ????????-????????????????) KIND=iphone; DRV="--driver wda" ;;
  emulator-*) KIND=android; DRV= ;;
  *) KIND=android-phone; DRV= ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo4
APP=dev.mobium.mobiumapp
m() { "$MOBIUM" --device "$DEV" $DRV "$@"; }
now() { python3 -c 'import time; print(int(time.time() * 1000))'; }
median() { tr ' ' '\n' | grep . | sort -n | awk '{ a[NR] = $1 } END { print a[int((NR + 1) / 2)] }'; }
ms() { m text "testid=$1Result" | sed -n 's/.*tapped \([0-9]*\)ms.*/\1/p'; }

was=$(m accessibility reduce_motion 2>/dev/null | awk '{ print $2 }')
case "$was" in on|off) ;; *) echo "could not read reduce_motion: $was" >&2; exit 1 ;; esac
# The daemon is stopped last: a command after a stop starts another, which
# holds the device's settings changed until its idle timeout.
trap 'm accessibility reduce_motion "$was" >/dev/null 2>&1 || true; m daemon stop >/dev/null 2>&1 || true' EXIT INT TERM

# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
motion() {
  m terminate "$APP" >/dev/null 2>&1 || true
  m launch "$APP" >/dev/null
  m scroll-to "label=Motion Demo" >/dev/null 2>&1 || true
  m tap "label=Motion Demo" >/dev/null
  m wait "testid=reduceMotion" >/dev/null
}

OUT="$HERE/evidence/$KIND.md"
{
  echo "| reduce_motion | Honoring target (ms, median) | Control (ms, median) | Honoring, wall clock (ms, median) | Every honoring value | Every control value |"
  echo "| --- | --- | --- | --- | --- | --- |"
} > "$OUT"
for cond in off on; do
  m accessibility reduce_motion "$cond" >/dev/null
  hs=; is=; fs=
  for _ in $(seq "$ROUNDS"); do
    motion
    t0=$(now)
    m tap "label=Replay Honoring" >/dev/null
    m tap "label=Honoring target" >/dev/null
    h=$(ms honoring)
    fs="$fs $(( $(now) - t0 ))"
    m tap "label=Replay Ignoring" >/dev/null
    m tap "label=Ignoring target" >/dev/null
    hs="$hs $h"; is="$is $(ms ignoring)"
  done
  line="| $cond | $(echo $hs | median) | $(echo $is | median) | $(echo $fs | median) |$hs |$is |"
  echo "$line" >> "$OUT"
  echo "$KIND, reduce_motion $cond: honoring $(echo $hs | median) ms, control $(echo $is | median) ms"
done
m daemon stop >/dev/null 2>&1 || true
