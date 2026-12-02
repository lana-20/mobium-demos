#!/bin/sh
# Interrupt a checkout mid-form, and ask the form what it kept.
#
#   ./run.sh <android-emulator-serial | ios-udid>     # a simulator or an iPhone
#
# For each interruption, from a reset store: the address form, three fields
# typed, the interruption, then the three fields read back. Twice: with
# Morpho Market's bugs off, then with its config-reset bug on, which makes a
# configuration change forget the checkout as the app once did by itself.
# Calls and texts exist on an emulator only; a real phone cannot be made to
# ring from outside, and Mobium refuses rather than pretend. Rotation and
# dark mode are put back after. Needs mobium on PATH (or MOBIUM=<path>) and
# Morpho Market on the device.
set -e
DEV="$1"
case "$DEV" in
  *-*-*-*-*) KIND=ios ;;
  emulator-*) KIND=android ;;
  ????????-????????????????) KIND=iphone ;;
  ?*) KIND=android-phone ;;
  *) echo "usage: $0 <android-serial | ios-udid>" >&2; exit 2 ;;
esac
HERE="$(cd "$(dirname "$0")" && pwd)"
MOBIUM="${MOBIUM:-mobium}"
export MOBIUM_SESSION=demo7-run
m() { "$MOBIUM" --device "$DEV" "$@"; }
# The daemon is stopped last: a command after a stop starts another, which
# holds the device's settings changed until its idle timeout.
trap 'm appearance light >/dev/null 2>&1 || true; case "$KIND" in android*) m orientation auto ;; esac >/dev/null 2>&1; m open "mobiumshop://bugs?off=all" >/dev/null 2>&1 || true; m daemon stop >/dev/null 2>&1 || true' EXIT INT TERM

to_form() {
  m terminate dev.mobium.shop >/dev/null 2>&1 || true
  m launch dev.mobium.shop >/dev/null
  m open mobiumshop://reset >/dev/null
  m tap testid=product_mug >/dev/null
  m tap testid=addToCart >/dev/null
  # View cart is a snackbar, gone after a few seconds; the cart tab is not.
  m tap testid=viewCart >/dev/null 2>&1 || m tap testid=tab_cart >/dev/null 2>&1 || m tap 'label="Cart, 1 item"' >/dev/null
  for t in testid=checkoutBtn testid=ship_standard testid=continueDelivery; do
    m tap "$t" >/dev/null
  done
  m fill testid=field_name "Ada Lovelace" >/dev/null
  m fill testid=field_street "1 Main St" >/dev/null
  m fill testid=field_city "New York" >/dev/null
}
kept() {
  for f in name street city; do
    v=$(m text "testid=field_$f" 2>/dev/null) || { echo "lost: the form is gone"; return; }
  done
  [ "$(m text testid=field_name)" = "Ada Lovelace" ] && [ "$(m text testid=field_city)" = "New York" ] && echo "kept" || echo "lost: fields emptied"
}
interrupt() {
  case "$1" in
    call) m call >/dev/null; sleep 2; m call accept >/dev/null; sleep 2; m call hang >/dev/null; sleep 1 ;;
    sms) m sms "Your code is 482913" >/dev/null; sleep 2 ;;
    notification) m notifications --post "Your order shipped" >/dev/null; sleep 2 ;;
    background) m background 5 >/dev/null ;;
    rotation) m orientation landscape >/dev/null; sleep 2; m orientation portrait >/dev/null; sleep 2 ;;
    dark-mode) m appearance dark >/dev/null; sleep 2 ;;
  esac
}
case "$KIND" in
  android) CASES="call sms notification background rotation dark-mode" ;;
  ios) CASES="notification background rotation dark-mode" ;;
  # A phone: every case, so each refusal is on record.
  iphone) CASES="call sms notification background rotation dark-mode" ;;
  # An Android phone: no notification is posted on somebody's phone.
  android-phone) CASES="call sms background rotation dark-mode" ;;
esac

OUT="$HERE/evidence/$KIND.md"
{ echo "| Interruption | Bugs off | config-reset on |"; echo "| --- | --- | --- |"; } > "$OUT"
for c in $CASES; do
  row="| $c |"
  for bug in off on; do
    m open "mobiumshop://bugs?off=all" >/dev/null
    [ "$bug" = on ] && m open "mobiumshop://bugs?on=config-reset" >/dev/null
    to_form
    if out=$(interrupt "$c" 2>&1); then r=$(kept); else r="refused: $(echo "$out" | head -1)"; fi
    row="$row $r |"
    m appearance light >/dev/null 2>&1 || true
  done
  echo "$row" | tee -a "$OUT"
done
m daemon stop >/dev/null 2>&1 || true
