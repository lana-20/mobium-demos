#!/bin/sh
# Two pieces of test setup in Morpho Market, by tapping and by a link, timed.
#
#   ./run.sh <android-serial | ios-udid> [rounds]     # an emulator, a simulator or a phone
#
# - a bug on: the hidden Bugs screen (a long press on the title, a switch,
#   back), or mobiumshop://bugs?on=tax-before-discount;
# - the cart emptied: each line's minus and its "Remove?" alert, or
#   mobiumshop://reset.
# Each is timed until the app shows it took, and checked untimed after. The
# bugs are switched off again at the end. Needs mobium on PATH (or
# MOBIUM=<path>), python3 for the timer, and Morpho Market (dev.mobium.shop)
# on the device.
set -e
DEV="$1"; ROUNDS="${2:-5}"
case "$DEV" in
  *-*-*-*-*) KIND=ios ;;
  ????????-????????????????) KIND=iphone ;;
  emulator-*) KIND=android ;;
  ?*) KIND=android-phone ;;
  *) echo "usage: $0 <android-serial | ios-udid> [rounds]" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo5
m() { "$MOBIUM" --device "$DEV" "$@"; }
now() { python3 -c 'import time; print(int(time.time() * 1000))'; }
median() { tr ' ' '\n' | grep . | sort -n | awk '{ a[NR] = $1 } END { print a[int((NR + 1) / 2)] }'; }
fail() { echo "FAIL: $*" >&2; exit 1; }
# The platform and OS, never the device's name or id.
platform() {
  case $KIND in
    android|android-phone) echo "Android $(adb -s "$DEV" shell getprop ro.build.version.release | tr -d '\r') ($( [ $KIND = android ] && echo emulator || echo phone))" ;;
    ios) echo "iOS $(xcrun simctl getenv "$DEV" SIMULATOR_RUNTIME_VERSION) simulator" ;;
    iphone) echo "a real iPhone" ;;
  esac
}
# The daemon is stopped last: a command after a stop starts another, which
# holds the device's settings changed until its idle timeout.
trap 'm open "mobiumshop://bugs?off=all" >/dev/null 2>&1 || true; m daemon stop >/dev/null 2>&1 || true' EXIT INT TERM

# A new emulator starts on its lock screen, where an app cannot open.
m lock unlock >/dev/null 2>&1 || true
# Morpho Market's own tests answer an "Open in Morpho Market?" prompt; the
# iOS 27 simulator never showed one, even after a fresh install.
m dialogs --when "Morpho Market" --press Open >/dev/null
m terminate dev.mobium.shop >/dev/null 2>&1 || true
m launch dev.mobium.shop >/dev/null
link() { m open "$1" >/dev/null; }
catalog() { m wait testid=catalogList >/dev/null; }
bug_is() {
  m long-press 'text="Morpho Market"' >/dev/null
  m wait testid=bug_tax-before-discount --for "$1" >/dev/null || fail "the bug is not $1"
  m tap testid=backBtn >/dev/null
  catalog
}
two_lines() {
  link mobiumshop://reset; catalog
  for t in testid=product_tee testid=size_M testid=addToCart testid=backBtn testid=product_mug testid=addToCart testid=viewCart; do
    m tap "$t" >/dev/null
  done
  m wait 'label="Cart, 2 items"' >/dev/null
}

bt=; bl=; ct=; cl=
for _ in $(seq "$ROUNDS"); do
  # A bug on, by tapping.
  link "mobiumshop://bugs?off=all"; catalog
  t0=$(now)
  m long-press 'text="Morpho Market"' >/dev/null
  m tap testid=bug_tax-before-discount >/dev/null
  m wait testid=bug_tax-before-discount --for checked >/dev/null
  m tap testid=backBtn >/dev/null
  catalog
  bt="$bt $(( $(now) - t0 ))"
  # The same, by the link.
  link "mobiumshop://bugs?off=all"; catalog
  t0=$(now)
  link "mobiumshop://bugs?on=tax-before-discount"
  catalog
  bl="$bl $(( $(now) - t0 ))"
  bug_is checked

  # The cart emptied, by tapping.
  two_lines
  t0=$(now)
  for line in mug tee_M; do
    m tap "testid=lineMinus_$line" >/dev/null
    m alert --button Remove >/dev/null
  done
  m wait 'label="Cart, 0 items"' >/dev/null
  ct="$ct $(( $(now) - t0 ))"
  # The same, by the link.
  two_lines
  t0=$(now)
  link mobiumshop://reset
  m wait 'label="Cart, 0 items"' >/dev/null
  cl="$cl $(( $(now) - t0 ))"
done

OUT="$HERE/evidence/$KIND.md"
{
  echo "| Setup | By tapping (ms, median) | By a link (ms, median) | Every tapped value | Every link value |"
  echo "| --- | --- | --- | --- | --- |"
  echo "| A bug on | $(echo $bt | median) | $(echo $bl | median) |$bt |$bl |"
  echo "| The cart emptied | $(echo $ct | median) | $(echo $cl | median) |$ct |$cl |"
  echo
  echo "Measured $(date +%F) on $(platform), with $("$MOBIUM" --version | head -1)."
} > "$OUT"
cat "$OUT"
m daemon stop >/dev/null 2>&1 || true
