#!/bin/sh
# A click behind a dialog, refused, on either desktop: ./steps.sh mac|windows
# See lib.sh for the hosts it needs. The take goes to capture/, the commands
# and their answers to evidence/<kind>/steps.txt.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib.sh"
setup
start_film
OUT="$EV/steps.txt"; : > "$OUT"
show() { echo "\$ mobium --device $DEVICE $*" | tee -a "$OUT"; m "$@" | tee -a "$OUT"; sleep 1; }
want() { tail -4 "$OUT" | grep -qF "$1" || { echo "FAIL: no \"$1\"" >&2; exit 1; }; }
show map
want "(button"
show tap testid=product_mug
show tap testid=addToCart
show tap testid=viewCart
show tap testid=lineMinus_mug
sleep 1
show tap testid=checkoutBtn
want "a dialog is over the app"
show alert --button Cancel
show text testid=lineQty_mug
want 1
sleep 1
stop_film steps
echo "PASS: the click behind the dialog was refused, and the mug is still in the cart"
