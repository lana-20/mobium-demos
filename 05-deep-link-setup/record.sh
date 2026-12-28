#!/bin/sh
# The cart emptied by tapping, then by a link, recorded and set side by side.
#
#   ./record.sh <android-emulator-serial>
#
# Needs mobium on PATH (or MOBIUM=<path>), ffmpeg, Google Chrome for the
# labels, and Morpho Market. Run run.sh first: the labels are its medians.
set -e
DEV="$1"
case "$DEV" in emulator-*) ;; *) echo "usage: $0 <android-emulator-serial>" >&2; exit 2 ;; esac
EV="$(cd "$(dirname "$0")" && pwd)/evidence"
MOBIUM="${MOBIUM:-mobium}"
m() { MOBIUM_SESSION=demo5 "$MOBIUM" --device "$DEV" "$@"; }
r() { MOBIUM_SESSION=demo5-rec "$MOBIUM" --device "$DEV" --driver uiautomator "$@"; }
two_lines() {
  m open mobiumshop://reset >/dev/null
  m wait testid=catalogList >/dev/null 2>&1 || { m tap 'label=Shop' >/dev/null; m wait testid=catalogList >/dev/null; }
  for t in testid=product_tee testid=size_M testid=addToCart testid=backBtn testid=product_mug testid=addToCart testid=viewCart; do
    m tap "$t" >/dev/null
  done
  m wait 'label="Cart, 2 items"' >/dev/null
}
# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
m terminate dev.mobium.shop >/dev/null 2>&1 || true
m launch dev.mobium.shop >/dev/null
two_lines
r record start >/dev/null; sleep 1
for line in mug tee_M; do m tap "testid=lineMinus_$line" >/dev/null; m alert --button Remove >/dev/null; done
m wait 'label="Cart, 0 items"' >/dev/null; sleep 1
r record stop -o "$EV/tapped.mp4" >/dev/null
two_lines
r record start >/dev/null; sleep 1
m open mobiumshop://reset >/dev/null
m wait 'label="Cart, 0 items"' >/dev/null; sleep 1
r record stop -o "$EV/link.mp4" >/dev/null
r daemon stop >/dev/null 2>&1 || true
# Tapped, left; by link, right; labeled with run.sh's medians for emptying
# the cart on this platform.
secs() { awk -v ms="$1" 'BEGIN { printf (ms >= 1000 ? "%.1f s" : "%.2f s"), ms / 1000 }'; }
row=$(grep '^| The cart emptied' "$EV/android.md")
"$(dirname "$0")/gif.sh" cart "Tapped · $(secs "$(echo "$row" | cut -d'|' -f3)")" \
  "By link · $(secs "$(echo "$row" | cut -d'|' -f4)")"
