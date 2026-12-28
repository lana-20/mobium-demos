#!/bin/sh
# One round with motion on and one with it reduced, recorded, side by side.
#
#   ./record.sh <android-emulator-serial>
#
# Needs mobium on PATH (or MOBIUM=<path>), ffmpeg, and MobiumApp. Puts the
# device's reduce_motion back as found.
set -e
DEV="$1"
case "$DEV" in emulator-*) ;; *) echo "usage: $0 <android-emulator-serial>" >&2; exit 2 ;; esac
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
MOBIUM="${MOBIUM:-mobium}"
APP=dev.mobium.mobiumapp
m() { MOBIUM_SESSION=demo4 "$MOBIUM" --device "$DEV" "$@"; }
# The recording on a daemon of its own, through the dump driver.
r() { MOBIUM_SESSION=demo4-rec "$MOBIUM" --device "$DEV" --driver uiautomator "$@"; }
was=$(m accessibility reduce_motion 2>/dev/null | awk '{ print $2 }')
# The daemon is stopped last: a command after a stop starts another, which
# holds the device's settings changed until its idle timeout.
trap 'm accessibility reduce_motion "$was" >/dev/null 2>&1 || true; m daemon stop >/dev/null 2>&1 || true' EXIT INT TERM
# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
for cond in off on; do
  m accessibility reduce_motion "$cond" >/dev/null
  m terminate "$APP" >/dev/null 2>&1 || true
  m launch "$APP" >/dev/null
  m scroll-to "label=Motion Demo" >/dev/null 2>&1 || true
  m tap "label=Motion Demo" >/dev/null
  m wait "testid=reduceMotion" >/dev/null
  r record start >/dev/null
  sleep 1
  m tap "label=Replay Honoring" >/dev/null
  m tap "label=Honoring target" >/dev/null
  sleep 1
  r record stop -o "$EV/motion-$cond.mp4" >/dev/null
  echo "reduce_motion $cond: $(m text testid=honoringResult)"
done
r daemon stop >/dev/null 2>&1 || true
# Motion on, left; reduced, right; real time, the shorter held on its last frame.
ffmpeg -v error -y -i "$EV/motion-off.mp4" -i "$EV/motion-on.mp4" -filter_complex \
  "[0]fps=12,scale=-2:560[a];[1]fps=12,scale=-2:560[b];[a][b]hstack=shortest=0,split[x][y];\
[x]palettegen=max_colors=96[p];[y][p]paletteuse=dither=bayer" "$EV/motion.gif"
