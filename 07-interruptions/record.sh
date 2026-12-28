#!/bin/sh
# The same rotation mid-checkout, with config-reset on and off, side by side.
#
#   ./record.sh <android-serial | iphone-udid>     # an emulator or a phone
#   WHAT=dark-mode ./record.sh <device>             # dark mode instead
#
# Morpho Market on iOS is portrait-only, so an iPhone shows dark mode.
#
# On a phone the takes go to capture/, which git ignores; each has its status
# bar blurred upright and turned, and its turning frames blurred whole, and the GIF and clips go to
# evidence/<android-phone | iphone>/. The orientation is read first and put
# back.
#
# Needs mobium on PATH (or MOBIUM=<path>), ffmpeg, and Morpho Market with the
# config-reset bug. Puts the orientation and the bugs back after.
set -e
DEV="$1"
case "$DEV" in
  emulator-*) KIND=android ;;
  ????????-????????????????) KIND=iphone ;;
  *-*-*-*-*) echo "usage: $0 <android-serial | iphone-udid>: a simulator cannot be turned like this" >&2; exit 2 ;;
  ?*) KIND=android-phone ;;
  *) echo "usage: $0 <android-serial | iphone-udid>" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
EV="$HERE/evidence"; RAW="$EV"
case $KIND in android) ;; *) EV="$HERE/evidence/$KIND"; RAW="$HERE/capture/$KIND"; mkdir -p "$EV" "$RAW" ;; esac
MOBIUM="${MOBIUM:-mobium}"
m() { MOBIUM_SESSION=demo7-rec "$MOBIUM" --device "$DEV" "$@"; }
# Android records from a daemon of its own, through the dump driver. An
# iPhone records from the daemon that drives it: a second session would
# start a second WebDriverAgent.
if [ $KIND = iphone ]; then r() { m "$@"; }
else r() { MOBIUM_SESSION=demo7-rec-video "$MOBIUM" --device "$DEV" --driver uiautomator "$@"; }; fi
WHAT="${WHAT:-rotation}"
case "$WHAT" in rotation) NAME=rotate ;; dark-mode) NAME=dark ;; *) echo "WHAT is rotation or dark-mode" >&2; exit 2 ;; esac
# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
look=$(m appearance 2>/dev/null | tail -1 | awk '{ print $1 }')
case "$look" in light|dark) ;; *) echo "could not read the appearance: $look" >&2; exit 1 ;; esac
turn=$(m orientation 2>/dev/null | tail -1)
case "$turn" in *"following the sensor"*) turn=auto ;; *) turn=$(echo "$turn" | awk '{ print $1 }') ;; esac
# The daemon is stopped last: a command after a stop starts another, which
# holds the device's settings changed until its idle timeout.
trap 'm appearance "$look" >/dev/null 2>&1; m orientation "$turn" >/dev/null 2>&1; m open "mobiumshop://bugs?off=all" >/dev/null 2>&1 || true; r daemon stop >/dev/null 2>&1; m daemon stop >/dev/null 2>&1 || true' EXIT INT TERM
# An app too old for the bug says so in a dialog, and the link still
# "opens": a run that went on would show the bug off in both columns.
bug_on() {
  m open "mobiumshop://bugs?on=config-reset" >/dev/null
  if m alert 2>/dev/null | grep -q "Link refused"; then
    echo "$0: Morpho Market on $DEV has no config-reset bug; install a newer build" >&2; exit 2
  fi
}
for bug in on off; do
  m open "mobiumshop://bugs?off=all" >/dev/null
  [ "$bug" = on ] && bug_on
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
  if [ "$WHAT" = rotation ]; then
    m orientation landscape >/dev/null; sleep 2
    m orientation portrait >/dev/null; sleep 4
  else
    m appearance dark >/dev/null; sleep 4
    m appearance "$look" >/dev/null; sleep 1
  fi
  r record stop -o "$RAW/$NAME-bug-$bug.mp4" >/dev/null
  # The recorder writes a frame only when the screen changes, so the settled
  # screen is not its last: a screenshot is, held for a second and a half.
  m screenshot -o "$RAW/$NAME-bug-$bug-end.png" >/dev/null
  # A take starts and ends on the checkout form, so nothing is cut; every
  # frame is still looked at before it is published.
  if [ $KIND != android ]; then
    cp "$RAW/$NAME-bug-$bug.mp4" "$EV/$NAME-bug-$bug.mp4"
    # Dark mode leaves the status bar at the top; a rotation moves it.
    if [ "$WHAT" = rotation ]; then python3 -I "$HERE/mask-rotation.py" $KIND "$EV/$NAME-bug-$bug.mp4"
    else "$HERE/mask-status-bar.sh" $KIND "$EV/$NAME-bug-$bug.mp4"; fi
    "$HERE/mask-status-bar.sh" $KIND "$RAW/$NAME-bug-$bug-end.png"
  fi
done
r daemon stop >/dev/null 2>&1 || true
m daemon stop >/dev/null 2>&1 || true
# The bug on, left; fixed, right. Each frame scaled to fit a square, since a
# rotation turns the picture.
fit="fps=10,scale=400:400:force_original_aspect_ratio=decrease,pad=400:400:(ow-iw)/2:(oh-ih)/2:white,setsar=1"
ffmpeg -v error -y -i "$EV/$NAME-bug-on.mp4" -loop 1 -t 1.5 -i "$RAW/$NAME-bug-on-end.png" \
  -i "$EV/$NAME-bug-off.mp4" -loop 1 -t 1.5 -i "$RAW/$NAME-bug-off-end.png" -filter_complex \
  "[0]$fit[a0];[1]$fit[a1];[a0][a1]concat=n=2:v=1[a];[2]$fit[b0];[3]$fit[b1];[b0][b1]concat=n=2:v=1[b];\
[a][b]hstack=shortest=0,split[x][y];[x]palettegen=max_colors=96[p];[y][p]paletteuse=dither=bayer" "$EV/$NAME.gif"
rm -f "$RAW/$NAME-bug-on-end.png" "$RAW/$NAME-bug-off-end.png"
