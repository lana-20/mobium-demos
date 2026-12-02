#!/bin/sh
# The same rotation mid-checkout, with config-reset on and off, side by side.
#
#   ./record.sh <android-emulator-serial>
#
# Needs mobium on PATH (or MOBIUM=<path>), ffmpeg, and Morpho Market with the
# config-reset bug. Puts the orientation and the bugs back after.
set -e
DEV="$1"
case "$DEV" in emulator-*) ;; *) echo "usage: $0 <android-emulator-serial>" >&2; exit 2 ;; esac
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
MOBIUM="${MOBIUM:-mobium}"
m() { MOBIUM_SESSION=demo7-rec "$MOBIUM" --device "$DEV" "$@"; }
r() { MOBIUM_SESSION=demo7-rec-video "$MOBIUM" --device "$DEV" --driver uiautomator "$@"; }
# The daemon is stopped last: a command after a stop starts another, which
# holds the device's settings changed until its idle timeout.
trap 'm orientation auto >/dev/null 2>&1; m open "mobiumshop://bugs?off=all" >/dev/null 2>&1 || true; m daemon stop >/dev/null 2>&1 || true' EXIT INT TERM
for bug in on off; do
  m open "mobiumshop://bugs?off=all" >/dev/null
  [ "$bug" = on ] && m open "mobiumshop://bugs?on=config-reset" >/dev/null
  m terminate dev.mobium.shop >/dev/null 2>&1 || true
  m launch dev.mobium.shop >/dev/null
  m open mobiumshop://reset >/dev/null
  m tap testid=product_mug >/dev/null
  m tap testid=addToCart >/dev/null
  m tap testid=viewCart >/dev/null 2>&1 || m tap testid=tab_cart >/dev/null
  for t in testid=checkoutBtn testid=ship_standard testid=continueDelivery; do m tap "$t" >/dev/null; done
  m fill testid=field_name "Ada Lovelace" >/dev/null
  m fill testid=field_city "New York" >/dev/null
  m keyboard --hide >/dev/null 2>&1 || true
  r record start >/dev/null; sleep 1
  m orientation landscape >/dev/null; sleep 2
  m orientation portrait >/dev/null; sleep 4
  r record stop -o "$EV/rotate-bug-$bug.mp4" >/dev/null
  # The recorder writes a frame only when the screen changes, so the settled
  # screen is not its last: a screenshot is, held for a second and a half.
  m screenshot -o "$EV/rotate-bug-$bug-end.png" >/dev/null
done
r daemon stop >/dev/null 2>&1 || true
m daemon stop >/dev/null 2>&1 || true
# The bug on, left; fixed, right. Each frame scaled to fit a square, since a
# rotation turns the picture.
fit="fps=10,scale=400:400:force_original_aspect_ratio=decrease,pad=400:400:(ow-iw)/2:(oh-ih)/2:white,setsar=1"
ffmpeg -v error -y -i "$EV/rotate-bug-on.mp4" -loop 1 -t 1.5 -i "$EV/rotate-bug-on-end.png" \
  -i "$EV/rotate-bug-off.mp4" -loop 1 -t 1.5 -i "$EV/rotate-bug-off-end.png" -filter_complex \
  "[0]$fit[a0];[1]$fit[a1];[a0][a1]concat=n=2:v=1[a];[2]$fit[b0];[3]$fit[b1];[b0][b1]concat=n=2:v=1[b];\
[a][b]hstack=shortest=0,split[x][y];[x]palettegen=max_colors=96[p];[y][p]paletteuse=dither=bayer" "$EV/rotate.gif"
rm -f "$EV/rotate-bug-on-end.png" "$EV/rotate-bug-off-end.png"
